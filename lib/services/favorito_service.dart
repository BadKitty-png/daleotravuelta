import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/sesion.dart';

class FavoritoService {
  FavoritoService._();

  static final FavoritoService instance = FavoritoService._();

  final SupabaseClient _supabase = Supabase.instance.client;

  String get _usuarioId {
    final usuarioId = Sesion.usuarioId;

    if (usuarioId == null || usuarioId.isEmpty) {
      throw Exception('Debes iniciar sesión para utilizar favoritos.');
    }

    return usuarioId;
  }

  // Comprobar si una publicación está en favoritos.
  Future<bool> esFavorito(int publicacionId) async {
    final resultado = await _supabase
        .from('favoritos')
        .select('publicacion_id')
        .eq('usuario_id', _usuarioId)
        .eq('publicacion_id', publicacionId)
        .maybeSingle();

    return resultado != null;
  }

  // Agregar una publicación a favoritos.
  Future<void> agregarFavorito(int publicacionId) async {
    final publicacion = await _supabase
        .from('publicaciones')
        .select('id, estado_publicacion')
        .eq('id', publicacionId)
        .maybeSingle();

    if (publicacion == null) {
      throw Exception('La publicación ya no existe.');
    }

    if (publicacion['estado_publicacion'] != 'activa') {
      throw Exception('La publicación ya no está disponible.');
    }

    await _supabase
        .from('favoritos')
        .upsert(
          {'usuario_id': _usuarioId, 'publicacion_id': publicacionId},
          onConflict: 'usuario_id,publicacion_id',
          ignoreDuplicates: true,
        );
  }

  // Eliminar una publicación de favoritos.
  Future<void> eliminarFavorito(int publicacionId) async {
    await _supabase
        .from('favoritos')
        .delete()
        .eq('usuario_id', _usuarioId)
        .eq('publicacion_id', publicacionId);
  }

  // Agregar o eliminar un favorito.
  // true = agregado; false = eliminado.
  Future<bool> alternarFavorito(int publicacionId) async {
    final usuarioId = _usuarioId;

    final existente = await _supabase
        .from('favoritos')
        .select('publicacion_id')
        .eq('usuario_id', usuarioId)
        .eq('publicacion_id', publicacionId)
        .maybeSingle();

    if (existente != null) {
      await _supabase
          .from('favoritos')
          .delete()
          .eq('usuario_id', usuarioId)
          .eq('publicacion_id', publicacionId);

      return false;
    }

    await agregarFavorito(publicacionId);
    return true;
  }

  // Obtener publicaciones favoritas y sus fotografías.
  Future<List<Map<String, dynamic>>> obtenerFavoritos() async {
    final favoritos = await _supabase
        .from('favoritos')
        .select()
        .eq('usuario_id', _usuarioId)
        .order('fecha_creacion', ascending: false);

    final resultado = <Map<String, dynamic>>[];

    for (final favorito in favoritos) {
      final publicacion = await _supabase
          .from('publicaciones')
          .select()
          .eq('id', favorito['publicacion_id'])
          .eq('estado_publicacion', 'activa')
          .maybeSingle();

      if (publicacion == null) continue;

      final imagenes = await _supabase
          .from('publicacion_imagenes')
          .select('ruta')
          .eq('publicacion_id', favorito['publicacion_id'])
          .order('posicion', ascending: true);

      resultado.add({
        ...publicacion,
        'fecha_favorito': favorito['fecha_creacion'],
        'imagen_portada': imagenes.isEmpty ? null : imagenes.first['ruta'],
      });
    }

    return resultado;
  }

  // Contar favoritos activos.
  Future<int> contarFavoritos() async {
    final favoritos = await _supabase
        .from('favoritos')
        .select('publicacion_id')
        .eq('usuario_id', _usuarioId);

    int total = 0;

    for (final favorito in favoritos) {
      final publicacion = await _supabase
          .from('publicaciones')
          .select('id')
          .eq('id', favorito['publicacion_id'])
          .eq('estado_publicacion', 'activa')
          .maybeSingle();

      if (publicacion != null) {
        total++;
      }
    }

    return total;
  }

  // Eliminar todos los favoritos del usuario.
  Future<void> eliminarTodos() async {
    await _supabase.from('favoritos').delete().eq('usuario_id', _usuarioId);
  }
}
