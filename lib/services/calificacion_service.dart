import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/sesion.dart';

class CalificacionService {
  static final CalificacionService instance = CalificacionService._init();

  CalificacionService._init();

  SupabaseClient get _supabase => Supabase.instance.client;

  String get _usuarioId {
    final id = Sesion.usuarioId;
    if (id == null || id.isEmpty) {
      throw Exception('Debes iniciar sesión para realizar esta acción.');
    }
    return id;
  }

  Future<void> calificarPublicacion({
    required int publicacionId,
    required String compradorId,
    required int hojitas,
    String? comentario,
  }) async {
    if (hojitas < 1 || hojitas > 5) {
      throw Exception('La calificación debe tener entre 1 y 5 hojitas.');
    }

    if (_usuarioId != compradorId) {
      throw Exception('No puedes calificar en nombre de otro usuario.');
    }

    final comentarioLimpio = comentario?.trim() ?? '';

    if (comentarioLimpio.length > 500) {
      throw Exception('El comentario no puede superar los 500 caracteres.');
    }

    final publicacion = await _supabase
        .from('publicaciones')
        .select('id, usuario_id, comprador_id, estado_publicacion')
        .eq('id', publicacionId)
        .maybeSingle();

    if (publicacion == null) {
      throw Exception('La publicación no existe.');
    }

    final vendedorId = publicacion['usuario_id']?.toString();
    final compradorAsignado = publicacion['comprador_id']?.toString();
    final estado = publicacion['estado_publicacion']?.toString() ?? '';

    if (vendedorId == null || vendedorId.isEmpty) {
      throw Exception('No se pudo identificar al vendedor.');
    }

    if (vendedorId == compradorId) {
      throw Exception('No puedes calificar tu propia publicación.');
    }

    if (estado != 'vendida') {
      throw Exception(
        'Solo puedes calificar una publicación marcada como vendida.',
      );
    }

    if (compradorAsignado != compradorId) {
      throw Exception('Solamente el comprador seleccionado puede calificar.');
    }

    final existente = await _supabase
        .from('calificaciones')
        .select('id')
        .eq('publicacion_id', publicacionId)
        .maybeSingle();

    if (existente != null) {
      throw Exception('Esta publicación ya fue calificada.');
    }

    await _supabase.from('calificaciones').insert({
      'publicacion_id': publicacionId,
      'comprador_id': compradorId,
      'vendedor_id': vendedorId,
      'hojitas': hojitas,
      'comentario': comentarioLimpio.isEmpty ? null : comentarioLimpio,
      'fecha_creacion': DateTime.now().toIso8601String(),
    });
  }

  Future<bool> puedeCalificar({
    required int publicacionId,
    required String usuarioId,
  }) async {
    if (Sesion.usuarioId != usuarioId) return false;

    final publicacion = await _supabase
        .from('publicaciones')
        .select('id, usuario_id, comprador_id, estado_publicacion')
        .eq('id', publicacionId)
        .maybeSingle();

    if (publicacion == null) return false;

    final vendedorId = publicacion['usuario_id']?.toString();
    final compradorId = publicacion['comprador_id']?.toString();
    final estado = publicacion['estado_publicacion']?.toString();

    if (compradorId != usuarioId ||
        vendedorId == usuarioId ||
        estado != 'vendida') {
      return false;
    }

    final existente = await _supabase
        .from('calificaciones')
        .select('id')
        .eq('publicacion_id', publicacionId)
        .maybeSingle();

    return existente == null;
  }

  Future<Map<String, dynamic>?> obtenerCalificacionPublicacion({
    required int publicacionId,
  }) async {
    final resultado = await _supabase
        .from('calificaciones')
        .select()
        .eq('publicacion_id', publicacionId)
        .maybeSingle();

    if (resultado == null) return null;

    final compradorId = resultado['comprador_id']?.toString();
    final vendedorId = resultado['vendedor_id']?.toString();

    final ids = [
      if (compradorId != null) compradorId,
      if (vendedorId != null) vendedorId,
    ];

    if (ids.isNotEmpty) {
      final perfiles = await _supabase
          .from('perfiles')
          .select('id, nombre')
          .inFilter('id', ids);

      for (final perfil in perfiles) {
        if (perfil['id'] == compradorId) {
          resultado['comprador_nombre'] = perfil['nombre'];
        }
        if (perfil['id'] == vendedorId) {
          resultado['vendedor_nombre'] = perfil['nombre'];
        }
      }
    }

    return resultado;
  }

  Future<List<Map<String, dynamic>>> obtenerCalificacionesVendedor({
    required String vendedorId,
  }) async {
    final calificaciones = await _supabase
        .from('calificaciones')
        .select()
        .eq('vendedor_id', vendedorId)
        .order('fecha_creacion', ascending: false);

    if (calificaciones.isEmpty) return [];

    final publicacionIds = calificaciones
        .map((c) => c['publicacion_id'] as int)
        .toSet()
        .toList();

    final compradorIds = calificaciones
        .map((c) => c['comprador_id']?.toString())
        .whereType<String>()
        .toSet()
        .toList();

    final publicaciones = await _supabase
        .from('publicaciones')
        .select('id, titulo')
        .inFilter('id', publicacionIds);

    final perfiles = compradorIds.isEmpty
        ? <Map<String, dynamic>>[]
        : await _supabase
              .from('perfiles')
              .select('id, nombre')
              .inFilter('id', compradorIds);

    for (final calificacion in calificaciones) {
      final publicacion = publicaciones.firstWhere(
        (p) => p['id'] == calificacion['publicacion_id'],
        orElse: () => {},
      );

      final perfil = perfiles.firstWhere(
        (p) => p['id'] == calificacion['comprador_id'],
        orElse: () => {},
      );

      calificacion['publicacion_titulo'] = publicacion['titulo'];
      calificacion['comprador_nombre'] = perfil['nombre'];
    }

    return List<Map<String, dynamic>>.from(calificaciones);
  }

  Future<int> obtenerEcoPuntos({required String usuarioId}) async {
    final perfil = await _supabase
        .from('perfiles')
        .select('eco_puntos')
        .eq('id', usuarioId)
        .maybeSingle();

    return (perfil?['eco_puntos'] as num?)?.toInt() ?? 0;
  }

  Future<Map<String, dynamic>> obtenerResumenVendedor({
    required String vendedorId,
  }) async {
    final perfil = await _supabase
        .from('perfiles')
        .select('eco_puntos')
        .eq('id', vendedorId)
        .maybeSingle();

    final calificaciones = await _supabase
        .from('calificaciones')
        .select('hojitas')
        .eq('vendedor_id', vendedorId);

    final total = calificaciones.length;

    final suma = calificaciones.fold<int>(
      0,
      (acumulado, calificacion) =>
          acumulado + ((calificacion['hojitas'] as num?)?.toInt() ?? 0),
    );

    return {
      'eco_puntos': (perfil?['eco_puntos'] as num?)?.toInt() ?? 0,
      'total_calificaciones': total,
      'promedio_hojitas': total == 0 ? 0.0 : suma / total,
    };
  }
}
