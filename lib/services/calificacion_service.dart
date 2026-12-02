import 'package:sqflite/sqflite.dart';

import '../database/base_datos.dart';

class CalificacionService {
  static final CalificacionService instance = CalificacionService._init();

  CalificacionService._init();

  Future<void> calificarPublicacion({
    required int publicacionId,
    required int compradorId,
    required int hojitas,
    String? comentario,
  }) async {
    if (hojitas < 1 || hojitas > 5) {
      throw Exception('La calificación debe tener entre 1 y 5 hojitas.');
    }

    final Database db = await BaseDatos.instance.database;

    await db.transaction((transaction) async {
      final publicaciones = await transaction.rawQuery(
        '''
        SELECT
          p.id,
          p.usuario_id AS vendedor_id,
          p.comprador_id,
          p.estado_publicacion,
          p.titulo
        FROM publicaciones p
        WHERE p.id = ?
        LIMIT 1
        ''',
        [publicacionId],
      );

      if (publicaciones.isEmpty) {
        throw Exception('La publicación no existe.');
      }

      final publicacion = publicaciones.first;

      final vendedorId = (publicacion['vendedor_id'] as num?)?.toInt();

      final compradorAsignado = (publicacion['comprador_id'] as num?)?.toInt();

      final estado = publicacion['estado_publicacion']?.toString() ?? '';

      if (vendedorId == null) {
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

      final calificacionExistente = await transaction.query(
        'calificaciones',
        columns: ['id'],
        where: 'publicacion_id = ?',
        whereArgs: [publicacionId],
        limit: 1,
      );

      if (calificacionExistente.isNotEmpty) {
        throw Exception('Esta publicación ya fue calificada.');
      }

      final comentarioLimpio = comentario?.trim() ?? '';

      if (comentarioLimpio.length > 500) {
        throw Exception('El comentario no puede superar los 500 caracteres.');
      }

      // El disparador de SQLite sumará automáticamente
      // las hojitas como eco-puntos al vendedor.
      await transaction.insert('calificaciones', {
        'publicacion_id': publicacionId,
        'comprador_id': compradorId,
        'vendedor_id': vendedorId,
        'hojitas': hojitas,
        'comentario': comentarioLimpio.isEmpty ? null : comentarioLimpio,
        'fecha_creacion': DateTime.now().toIso8601String(),
      }, conflictAlgorithm: ConflictAlgorithm.abort);
    });
  }

  Future<bool> puedeCalificar({
    required int publicacionId,
    required int usuarioId,
  }) async {
    final Database db = await BaseDatos.instance.database;

    final resultado = await db.rawQuery(
      '''
      SELECT p.id
      FROM publicaciones p
      WHERE p.id = ?
        AND p.comprador_id = ?
        AND p.usuario_id != ?
        AND p.estado_publicacion = 'vendida'
        AND NOT EXISTS (
          SELECT 1
          FROM calificaciones c
          WHERE c.publicacion_id = p.id
        )
      LIMIT 1
      ''',
      [publicacionId, usuarioId, usuarioId],
    );

    return resultado.isNotEmpty;
  }

  Future<Map<String, dynamic>?> obtenerCalificacionPublicacion({
    required int publicacionId,
  }) async {
    final Database db = await BaseDatos.instance.database;

    final resultado = await db.rawQuery(
      '''
      SELECT
        c.*,
        comprador.nombre AS comprador_nombre,
        vendedor.nombre AS vendedor_nombre
      FROM calificaciones c
      INNER JOIN usuarios comprador
        ON comprador.id = c.comprador_id
      INNER JOIN usuarios vendedor
        ON vendedor.id = c.vendedor_id
      WHERE c.publicacion_id = ?
      LIMIT 1
      ''',
      [publicacionId],
    );

    if (resultado.isEmpty) {
      return null;
    }

    return resultado.first;
  }

  Future<List<Map<String, dynamic>>> obtenerCalificacionesVendedor({
    required int vendedorId,
  }) async {
    final Database db = await BaseDatos.instance.database;

    return db.rawQuery(
      '''
      SELECT
        c.*,
        p.titulo AS publicacion_titulo,
        comprador.nombre AS comprador_nombre
      FROM calificaciones c
      INNER JOIN publicaciones p
        ON p.id = c.publicacion_id
      INNER JOIN usuarios comprador
        ON comprador.id = c.comprador_id
      WHERE c.vendedor_id = ?
      ORDER BY c.fecha_creacion DESC
      ''',
      [vendedorId],
    );
  }

  Future<int> obtenerEcoPuntos({required int usuarioId}) async {
    final Database db = await BaseDatos.instance.database;

    final resultado = await db.query(
      'usuarios',
      columns: ['eco_puntos'],
      where: 'id = ?',
      whereArgs: [usuarioId],
      limit: 1,
    );

    if (resultado.isEmpty) {
      return 0;
    }

    return (resultado.first['eco_puntos'] as num?)?.toInt() ?? 0;
  }

  Future<Map<String, dynamic>> obtenerResumenVendedor({
    required int vendedorId,
  }) async {
    final Database db = await BaseDatos.instance.database;

    final resultado = await db.rawQuery(
      '''
      SELECT
        u.eco_puntos,
        COUNT(c.id) AS total_calificaciones,
        COALESCE(
          AVG(c.hojitas),
          0
        ) AS promedio_hojitas
      FROM usuarios u
      LEFT JOIN calificaciones c
        ON c.vendedor_id = u.id
      WHERE u.id = ?
      GROUP BY u.id
      ''',
      [vendedorId],
    );

    if (resultado.isEmpty) {
      return {
        'eco_puntos': 0,
        'total_calificaciones': 0,
        'promedio_hojitas': 0.0,
      };
    }

    final fila = resultado.first;

    return {
      'eco_puntos': (fila['eco_puntos'] as num?)?.toInt() ?? 0,
      'total_calificaciones':
          (fila['total_calificaciones'] as num?)?.toInt() ?? 0,
      'promedio_hojitas': (fila['promedio_hojitas'] as num?)?.toDouble() ?? 0.0,
    };
  }
}
