import 'dart:io';

import 'package:path/path.dart' as path;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/sesion.dart';

class ImagenService {
  ImagenService._();

  static final ImagenService instance = ImagenService._();

  final SupabaseClient _supabase = Supabase.instance.client;

  static const String _bucket = 'publicaciones';
  static const int _maximoBytes = 5 * 1024 * 1024;

  /// Sube las imágenes al bucket de Supabase Storage.
  ///
  /// Devuelve las rutas de los archivos dentro del bucket,
  /// no las rutas locales del dispositivo.
  Future<List<String>> guardarImagenesPermanentes(
    List<String> rutasTemporales,
  ) async {
    if (rutasTemporales.isEmpty) return [];

    final usuarioId = Sesion.usuarioId;

    if (usuarioId == null || usuarioId.isEmpty) {
      throw Exception('No hay una sesión de usuario activa.');
    }

    if (rutasTemporales.length > 5) {
      throw Exception('Solo puedes subir un máximo de cinco fotografías.');
    }

    final rutasGuardadas = <String>[];

    try {
      for (var i = 0; i < rutasTemporales.length; i++) {
        final archivo = File(rutasTemporales[i]);

        if (!await archivo.exists()) {
          throw Exception('No se encontró una de las fotografías.');
        }

        final extension = path.extension(archivo.path).toLowerCase();

        final contentType = _obtenerContentType(extension);

        if (contentType == null) {
          throw Exception('Formato de imagen no permitido: $extension');
        }

        final tamano = await archivo.length();

        if (tamano > _maximoBytes) {
          throw Exception('Cada fotografía debe pesar máximo 5 MB.');
        }

        if (tamano == 0) {
          throw Exception('Una de las fotografías está vacía.');
        }

        final nombreArchivo =
            'producto_${DateTime.now().microsecondsSinceEpoch}_$i$extension';

        final rutaStorage = '$usuarioId/$nombreArchivo';

        await _supabase.storage
            .from(_bucket)
            .upload(
              rutaStorage,
              archivo,
              fileOptions: FileOptions(contentType: contentType, upsert: false),
            );

        rutasGuardadas.add(rutaStorage);
      }

      return rutasGuardadas;
    } catch (_) {
      await eliminarImagenes(rutasGuardadas);
      rethrow;
    }
  }

  /// Convierte una ruta de Storage en una URL pública.
  String obtenerUrlPublica(String ruta) {
    if (ruta.startsWith('http://') || ruta.startsWith('https://')) {
      return ruta;
    }

    return _supabase.storage.from(_bucket).getPublicUrl(ruta);
  }

  /// Elimina archivos del bucket de Supabase Storage.
  Future<void> eliminarImagenes(List<String> rutas) async {
    if (rutas.isEmpty) return;

    final rutasValidas = rutas.where((ruta) {
      return ruta.isNotEmpty &&
          !ruta.startsWith('http://') &&
          !ruta.startsWith('https://');
    }).toList();

    if (rutasValidas.isEmpty) return;

    try {
      await _supabase.storage.from(_bucket).remove(rutasValidas);
    } catch (error) {
      throw Exception('No se pudieron eliminar las fotografías: $error');
    }
  }

  String? _obtenerContentType(String extension) {
    switch (extension) {
      case '.jpg':
      case '.jpeg':
        return 'image/jpeg';
      case '.png':
        return 'image/png';
      case '.webp':
        return 'image/webp';
      default:
        return null;
    }
  }
}
