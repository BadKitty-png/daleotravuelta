import 'package:sqflite/sqflite.dart';

import '../database/base_datos.dart';
import 'imagen_service.dart';

class PublicacionService {
  static final PublicacionService instance = PublicacionService._init();

  PublicacionService._init();

  Future<int> actualizarPublicacion({
    required int publicacionId,
    required int usuarioId,
    required String categoria,
    required String modalidad,
    required String titulo,
    String? marca,
    String? modelo,
    int? anio,
    String? talla,
    required String estadoProducto,
    required String descripcion,
    String? numeroSerie,
    String? caracteristicas,
    bool aceptaOfertas = false,
    double precio = 0,
    String? colonia,
    required String municipio,
    double? latitud,
    double? longitud,
    String? referencia,
    bool ofreceComprobante = false,
  }) async {
    final Database db = await BaseDatos.instance.database;

    final comprobanteDisponible =
        _categoriaPermiteComprobante(categoria) && ofreceComprobante;

    return db.update(
      'publicaciones',
      <String, Object?>{
        'categoria': categoria.trim(),
        'modalidad': modalidad.trim(),
        'titulo': titulo.trim(),
        'marca': _textoOpcional(marca),
        'modelo': _textoOpcional(modelo),
        'anio': anio,
        'talla': _textoOpcional(talla),
        'estado_producto': estadoProducto.trim(),
        'descripcion': descripcion.trim(),
        'numero_serie': _textoOpcional(numeroSerie),
        'caracteristicas': _textoOpcional(caracteristicas),
        'acepta_ofertas': aceptaOfertas ? 1 : 0,
        'precio': precio,
        'colonia': _textoOpcional(colonia),
        'municipio': municipio.trim(),
        'latitud': latitud,
        'longitud': longitud,
        'referencia': _textoOpcional(referencia),
        'ofrece_comprobante': comprobanteDisponible ? 1 : 0,
      },
      where: 'id = ? AND usuario_id = ?',
      whereArgs: [publicacionId, usuarioId],
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  Future<List<Map<String, dynamic>>> obtenerPublicaciones() async {
    final Database db = await BaseDatos.instance.database;

    return db.rawQuery(
      '''
      SELECT
        p.*,
        u.nombre AS propietario_nombre,
        u.correo AS propietario_correo,
        u.eco_puntos AS propietario_ecopuntos,
        (
          SELECT pi.ruta
          FROM publicacion_imagenes pi
          WHERE pi.publicacion_id = p.id
          ORDER BY
            pi.posicion ASC,
            pi.id ASC
          LIMIT 1
        ) AS imagen_portada,
        (
          SELECT AVG(c.hojitas)
          FROM calificaciones c
          WHERE c.vendedor_id = p.usuario_id
        ) AS propietario_promedio_hojitas,
        (
          SELECT COUNT(c.id)
          FROM calificaciones c
          WHERE c.vendedor_id = p.usuario_id
        ) AS propietario_total_calificaciones
      FROM publicaciones p
      LEFT JOIN usuarios u
        ON u.id = p.usuario_id
      WHERE p.estado_publicacion = ?
      ORDER BY p.fecha_creacion DESC
      ''',
      ['activa'],
    );
  }

  Future<List<Map<String, dynamic>>> obtenerMisPublicaciones({
    required int usuarioId,
  }) async {
    final Database db = await BaseDatos.instance.database;

    return db.rawQuery(
      '''
      SELECT
        p.*,
        comprador.nombre AS comprador_nombre,
        comprador.correo AS comprador_correo,
        (
          SELECT pi.ruta
          FROM publicacion_imagenes pi
          WHERE pi.publicacion_id = p.id
          ORDER BY
            pi.posicion ASC,
            pi.id ASC
          LIMIT 1
        ) AS imagen_portada,
        EXISTS (
          SELECT 1
          FROM calificaciones c
          WHERE c.publicacion_id = p.id
        ) AS tiene_calificacion
      FROM publicaciones p
      LEFT JOIN usuarios comprador
        ON comprador.id = p.comprador_id
      WHERE p.usuario_id = ?
      ORDER BY p.fecha_creacion DESC
      ''',
      [usuarioId],
    );
  }

  Future<Map<String, dynamic>?> obtenerPublicacionPorId({
    required int publicacionId,
  }) async {
    final Database db = await BaseDatos.instance.database;

    final resultado = await db.rawQuery(
      '''
      SELECT
        p.*,
        vendedor.nombre AS propietario_nombre,
        vendedor.correo AS propietario_correo,
        vendedor.municipio
          AS propietario_municipio,
        vendedor.eco_puntos
          AS propietario_ecopuntos,
        comprador.nombre AS comprador_nombre,
        comprador.correo AS comprador_correo,
        (
          SELECT pi.ruta
          FROM publicacion_imagenes pi
          WHERE pi.publicacion_id = p.id
          ORDER BY
            pi.posicion ASC,
            pi.id ASC
          LIMIT 1
        ) AS imagen_portada,
        (
          SELECT AVG(c.hojitas)
          FROM calificaciones c
          WHERE c.vendedor_id = p.usuario_id
        ) AS propietario_promedio_hojitas,
        (
          SELECT COUNT(c.id)
          FROM calificaciones c
          WHERE c.vendedor_id = p.usuario_id
        ) AS propietario_total_calificaciones
      FROM publicaciones p
      LEFT JOIN usuarios vendedor
        ON vendedor.id = p.usuario_id
      LEFT JOIN usuarios comprador
        ON comprador.id = p.comprador_id
      WHERE p.id = ?
      LIMIT 1
      ''',
      [publicacionId],
    );

    if (resultado.isEmpty) {
      return null;
    }

    return resultado.first;
  }

  Future<List<String>> obtenerImagenesPublicacion(int publicacionId) async {
    final Database db = await BaseDatos.instance.database;

    final registros = await db.query(
      'publicacion_imagenes',
      columns: ['ruta'],
      where: 'publicacion_id = ?',
      whereArgs: [publicacionId],
      orderBy: 'posicion ASC, id ASC',
    );

    return registros
        .map((registro) => registro['ruta']?.toString() ?? '')
        .where((ruta) => ruta.isNotEmpty)
        .toList();
  }

  Future<int> guardarPublicacion({
    required int usuarioId,
    required String categoria,
    required String modalidad,
    required String titulo,
    String? marca,
    String? modelo,
    int? anio,
    String? talla,
    required String estadoProducto,
    required String descripcion,
    String? numeroSerie,
    String? caracteristicas,
    bool aceptaOfertas = false,
    double precio = 0,
    String? colonia,
    required String municipio,
    required List<String> rutasImagenesTemporales,
    double? latitud,
    double? longitud,
    String? referencia,
    bool ofreceComprobante = false,
  }) async {
    if (usuarioId <= 0) {
      throw Exception('No se pudo identificar al usuario.');
    }

    if (titulo.trim().isEmpty) {
      throw Exception('El título de la publicación es obligatorio.');
    }

    if (descripcion.trim().isEmpty) {
      throw Exception('La descripción es obligatoria.');
    }

    if (municipio.trim().isEmpty) {
      throw Exception('El municipio es obligatorio.');
    }

    if (rutasImagenesTemporales.isEmpty) {
      throw Exception('Agrega por lo menos una foto del producto.');
    }

    if (rutasImagenesTemporales.length > 5) {
      throw Exception('Solo puedes guardar un máximo de cinco fotos.');
    }

    final rutasPermanentes = await ImagenService.instance
        .guardarImagenesPermanentes(rutasImagenesTemporales);

    if (rutasPermanentes.isEmpty) {
      throw Exception('No se pudo guardar ninguna fotografía.');
    }

    final Database db = await BaseDatos.instance.database;

    final comprobanteDisponible =
        _categoriaPermiteComprobante(categoria) && ofreceComprobante;

    final datos = <String, Object?>{
      'usuario_id': usuarioId,
      'comprador_id': null,
      'categoria': categoria.trim(),
      'modalidad': modalidad.trim(),
      'titulo': titulo.trim(),
      'marca': _textoOpcional(marca),
      'modelo': _textoOpcional(modelo),
      'anio': anio,
      'talla': _textoOpcional(talla),
      'estado_producto': estadoProducto.trim(),
      'descripcion': descripcion.trim(),
      'numero_serie': _textoOpcional(numeroSerie),
      'caracteristicas': _textoOpcional(caracteristicas),
      'acepta_ofertas': aceptaOfertas ? 1 : 0,
      'precio': precio,
      'colonia': _textoOpcional(colonia),
      'municipio': municipio.trim(),
      'latitud': latitud,
      'longitud': longitud,
      'referencia': _textoOpcional(referencia),
      'ofrece_comprobante': comprobanteDisponible ? 1 : 0,
      'estado_publicacion': 'activa',
      'fecha_creacion': DateTime.now().toIso8601String(),

      // Compatibilidad con bases anteriores.
      'nivel_riesgo': 'bajo',
      'estado_verificacion': 'no_solicitada',
      'motivo_revision': null,
      'revisado_por': null,
      'fecha_revision': null,
    };

    try {
      return await db.transaction((transaction) async {
        final publicacionId = await transaction.insert(
          'publicaciones',
          datos,
          conflictAlgorithm: ConflictAlgorithm.abort,
        );

        for (var posicion = 0; posicion < rutasPermanentes.length; posicion++) {
          await transaction.insert('publicacion_imagenes', {
            'publicacion_id': publicacionId,
            'ruta': rutasPermanentes[posicion],
            'posicion': posicion,
          }, conflictAlgorithm: ConflictAlgorithm.abort);
        }

        return publicacionId;
      });
    } catch (_) {
      await ImagenService.instance.eliminarImagenes(rutasPermanentes);

      rethrow;
    }
  }

  // Personas que escribieron al vendedor sobre
  // una publicación y pueden elegirse como comprador.
  Future<List<Map<String, dynamic>>> obtenerPosiblesCompradores({
    required int publicacionId,
    required int vendedorId,
  }) async {
    final Database db = await BaseDatos.instance.database;

    final publicacion = await db.query(
      'publicaciones',
      columns: ['id', 'usuario_id', 'estado_publicacion'],
      where: 'id = ? AND usuario_id = ?',
      whereArgs: [publicacionId, vendedorId],
      limit: 1,
    );

    if (publicacion.isEmpty) {
      throw Exception('La publicación no existe o no te pertenece.');
    }

    return db.rawQuery(
      '''
      SELECT DISTINCT
        u.id,
        u.nombre,
        u.correo,
        u.municipio,
        c.id AS conversacion_id,
        c.ultima_actividad
      FROM conversaciones c
      INNER JOIN usuarios u
        ON u.id = c.comprador_id
      WHERE c.publicacion_id = ?
        AND c.vendedor_id = ?
        AND u.activo = 1
      ORDER BY c.ultima_actividad DESC
      ''',
      [publicacionId, vendedorId],
    );
  }

  // Marcar como vendida seleccionando a una persona
  // que haya conversado con el vendedor.
  Future<int> marcarComoVendida({
    required int publicacionId,
    required int usuarioId,
    required int compradorId,
  }) async {
    if (compradorId <= 0) {
      throw Exception('Selecciona un comprador válido.');
    }

    if (compradorId == usuarioId) {
      throw Exception('No puedes seleccionarte como comprador.');
    }

    final Database db = await BaseDatos.instance.database;

    return db.transaction((transaction) async {
      final publicaciones = await transaction.query(
        'publicaciones',
        columns: ['id', 'usuario_id', 'estado_publicacion'],
        where: 'id = ? AND usuario_id = ?',
        whereArgs: [publicacionId, usuarioId],
        limit: 1,
      );

      if (publicaciones.isEmpty) {
        throw Exception('La publicación no existe o no te pertenece.');
      }

      final calificacion = await transaction.query(
        'calificaciones',
        columns: ['id'],
        where: 'publicacion_id = ?',
        whereArgs: [publicacionId],
        limit: 1,
      );

      if (calificacion.isNotEmpty) {
        throw Exception(
          'Esta publicación ya fue calificada y no puede cambiar de comprador.',
        );
      }

      final conversaciones = await transaction.query(
        'conversaciones',
        columns: ['id'],
        where: '''
            publicacion_id = ?
            AND vendedor_id = ?
            AND comprador_id = ?
          ''',
        whereArgs: [publicacionId, usuarioId, compradorId],
        limit: 1,
      );

      if (conversaciones.isEmpty) {
        throw Exception(
          'El comprador debe haber conversado contigo sobre esta publicación.',
        );
      }

      final comprador = await transaction.query(
        'usuarios',
        columns: ['id'],
        where: 'id = ? AND activo = ?',
        whereArgs: [compradorId, 1],
        limit: 1,
      );

      if (comprador.isEmpty) {
        throw Exception('El comprador seleccionado no está activo.');
      }

      final actualizadas = await transaction.update(
        'publicaciones',
        {'comprador_id': compradorId, 'estado_publicacion': 'vendida'},
        where: 'id = ? AND usuario_id = ?',
        whereArgs: [publicacionId, usuarioId],
      );

      if (actualizadas == 0) {
        throw Exception('No se pudo actualizar la publicación.');
      }

      return actualizadas;
    });
  }

  // Cambiar a activa, pausada o inactiva.
  // Para vender debe utilizarse marcarComoVendida().
  Future<int> cambiarEstadoPublicacion({
    required int publicacionId,
    required int usuarioId,
    required String nuevoEstado,
  }) async {
    const estadosPermitidos = {'activa', 'pausada', 'inactiva'};

    final estado = nuevoEstado.trim().toLowerCase();

    if (estado == 'vendida') {
      throw Exception(
        'Selecciona al comprador antes de marcar la publicación como vendida.',
      );
    }

    if (!estadosPermitidos.contains(estado)) {
      throw Exception('El estado seleccionado no es válido.');
    }

    final Database db = await BaseDatos.instance.database;

    return db.transaction((transaction) async {
      final publicaciones = await transaction.query(
        'publicaciones',
        columns: ['id', 'estado_publicacion'],
        where: 'id = ? AND usuario_id = ?',
        whereArgs: [publicacionId, usuarioId],
        limit: 1,
      );

      if (publicaciones.isEmpty) {
        throw Exception(
          'La publicación no existe o no pertenece al usuario activo.',
        );
      }

      final estadoActual =
          publicaciones.first['estado_publicacion']?.toString() ?? '';

      if (estadoActual == 'vendida') {
        final calificacion = await transaction.query(
          'calificaciones',
          columns: ['id'],
          where: 'publicacion_id = ?',
          whereArgs: [publicacionId],
          limit: 1,
        );

        if (calificacion.isNotEmpty) {
          throw Exception(
            'Una publicación calificada no puede reactivarse ni cambiar de estado.',
          );
        }
      }

      final actualizadas = await transaction.update(
        'publicaciones',
        {'estado_publicacion': estado},
        where: 'id = ? AND usuario_id = ?',
        whereArgs: [publicacionId, usuarioId],
      );

      if (actualizadas == 0) {
        throw Exception('No se pudo actualizar la publicación.');
      }

      return actualizadas;
    });
  }

  Future<int> activarPublicacion({
    required int publicacionId,
    required int usuarioId,
  }) {
    return cambiarEstadoPublicacion(
      publicacionId: publicacionId,
      usuarioId: usuarioId,
      nuevoEstado: 'activa',
    );
  }

  Future<int> pausarPublicacion({
    required int publicacionId,
    required int usuarioId,
  }) {
    return cambiarEstadoPublicacion(
      publicacionId: publicacionId,
      usuarioId: usuarioId,
      nuevoEstado: 'pausada',
    );
  }

  Future<int> desactivarPublicacion({
    required int publicacionId,
    required int usuarioId,
  }) {
    return cambiarEstadoPublicacion(
      publicacionId: publicacionId,
      usuarioId: usuarioId,
      nuevoEstado: 'inactiva',
    );
  }

  bool _categoriaPermiteComprobante(String categoria) {
    final normalizada = _normalizar(categoria);

    return normalizada == 'autos' ||
        normalizada == 'automovil' ||
        normalizada == 'automoviles' ||
        normalizada == 'motocicleta' ||
        normalizada == 'motocicletas' ||
        normalizada == 'moto' ||
        normalizada == 'motos' ||
        normalizada == 'electronica' ||
        normalizada == 'electronicas' ||
        normalizada == 'bicicleta' ||
        normalizada == 'bicicletas';
  }

  String _normalizar(String texto) {
    return texto
        .trim()
        .toLowerCase()
        .replaceAll('á', 'a')
        .replaceAll('é', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ü', 'u');
  }

  String? _textoOpcional(String? texto) {
    final valor = texto?.trim() ?? '';

    return valor.isEmpty ? null : valor;
  }
}
