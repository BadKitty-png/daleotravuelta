import 'package:supabase_flutter/supabase_flutter.dart';

import 'imagen_service.dart';

class PublicacionService {
  static final PublicacionService instance = PublicacionService._init();

  PublicacionService._init();

  final SupabaseClient _supabase = Supabase.instance.client;

  // ---------------------------------------------------------
  // ACTUALIZAR PUBLICACIÓN
  // ---------------------------------------------------------

  Future<int> actualizarPublicacion({
    required int publicacionId,
    required String usuarioId,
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

    // Fotografías que se conservarán.
    List<String>? rutasImagenesExistentes,

    // Fotografías nuevas seleccionadas desde el dispositivo.
    List<String> rutasImagenesTemporales = const [],
  }) async {
    _validarUsuario(usuarioId);

    if (titulo.trim().isEmpty) {
      throw Exception('El título de la publicación es obligatorio.');
    }

    if (descripcion.trim().isEmpty) {
      throw Exception('La descripción es obligatoria.');
    }

    if (municipio.trim().isEmpty) {
      throw Exception('El municipio es obligatorio.');
    }

    final comprobanteDisponible =
        _categoriaPermiteComprobante(categoria) && ofreceComprobante;

    // Comprobar que la publicación pertenece al usuario.
    final publicacion = await _supabase
        .from('publicaciones')
        .select('id')
        .eq('id', publicacionId)
        .eq('usuario_id', usuarioId)
        .maybeSingle();

    if (publicacion == null) {
      throw Exception('La publicación no existe o no te pertenece.');
    }

    // Recuperar las fotografías actuales.

    // Recuperar las fotografías actuales.
    final imagenesActualesBd = await _supabase
        .from('publicacion_imagenes')
        .select('ruta')
        .eq('publicacion_id', publicacionId)
        .order('posicion', ascending: true);

    final rutasActuales = imagenesActualesBd
        .map((imagen) => imagen['ruta']?.toString() ?? '')
        .where((ruta) => ruta.isNotEmpty)
        .toList();

    // Si no se envía una lista, se conservan todas las fotografías actuales.
    final rutasConservar = rutasImagenesExistentes ?? rutasActuales;

    // Verificar que las rutas pertenezcan a esta publicación.
    if (rutasConservar.any((ruta) => !rutasActuales.contains(ruta))) {
      throw Exception(
        'Se recibió una fotografía que no pertenece a la publicación.',
      );
    }

    final totalImagenes =
        rutasConservar.length + rutasImagenesTemporales.length;

    if (totalImagenes > 5) {
      throw Exception('Solo puedes conservar un máximo de cinco fotografías.');
    }

    if (totalImagenes == 0) {
      throw Exception(
        'La publicación debe conservar por lo menos una fotografía.',
      );
    }

    // Subir primero las fotografías nuevas.
    final nuevasRutas = await ImagenService.instance.guardarImagenesPermanentes(
      rutasImagenesTemporales,
    );

    final todasLasRutas = [...rutasConservar, ...nuevasRutas];

    try {
      // Actualizar los datos de la publicación.
      final resultado = await _supabase
          .from('publicaciones')
          .update({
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
            'acepta_ofertas': aceptaOfertas,
            'precio': precio,
            'colonia': _textoOpcional(colonia),
            'municipio': municipio.trim(),
            'latitud': latitud,
            'longitud': longitud,
            'referencia': _textoOpcional(referencia),
            'ofrece_comprobante': comprobanteDisponible,
          })
          .eq('id', publicacionId)
          .eq('usuario_id', usuarioId)
          .select('id');

      if (resultado.isEmpty) {
        throw Exception('No se pudo actualizar la publicación.');
      }

      // Sincronizar los registros de fotografías.
      if (rutasImagenesExistentes != null) {
        await _supabase
            .from('publicacion_imagenes')
            .delete()
            .eq('publicacion_id', publicacionId);

        final registros = <Map<String, dynamic>>[];

        for (var i = 0; i < todasLasRutas.length; i++) {
          registros.add({
            'publicacion_id': publicacionId,
            'ruta': todasLasRutas[i],
            'posicion': i,
          });
        }

        await _supabase.from('publicacion_imagenes').insert(registros);

        // Eliminar del Storage solamente las imágenes que se quitaron.
        final rutasEliminadas = rutasActuales
            .where((ruta) => !rutasConservar.contains(ruta))
            .toList();

        if (rutasEliminadas.isNotEmpty) {
          try {
            await ImagenService.instance.eliminarImagenes(rutasEliminadas);
          } catch (_) {
            // La actualización ya se realizó. Un error de limpieza
            // no debe hacer creer al usuario que no se guardó.
          }
        }
      }

      return resultado.length;
    } catch (error) {
      // Si falla la actualización de las imágenes, quitamos las nuevas
      // del Storage para evitar archivos huérfanos.
      try {
        await ImagenService.instance.eliminarImagenes(nuevasRutas);
      } catch (_) {}

      rethrow;
    }
  }

  //---------------------------------------------------------
  // OBTENER PUBLICACIONES ACTIVAS
  // ---------------------------------------------------------

  Future<List<Map<String, dynamic>>> obtenerPublicaciones() async {
    final resultado = await _supabase
        .from('publicaciones')
        .select()
        .eq('estado_publicacion', 'activa')
        .order('fecha_creacion', ascending: false);

    return _enriquecerPublicaciones(List<Map<String, dynamic>>.from(resultado));
  }

  // ---------------------------------------------------------
  // OBTENER PUBLICACIONES DEL USUARIO
  // ---------------------------------------------------------

  Future<List<Map<String, dynamic>>> obtenerMisPublicaciones({
    required String usuarioId,
  }) async {
    _validarUsuario(usuarioId);

    final resultado = await _supabase
        .from('publicaciones')
        .select()
        .eq('usuario_id', usuarioId)
        .order('fecha_creacion', ascending: false);

    return _enriquecerPublicaciones(List<Map<String, dynamic>>.from(resultado));
  }

  // ---------------------------------------------------------
  // OBTENER DETALLE DE UNA PUBLICACIÓN
  // ---------------------------------------------------------

  Future<Map<String, dynamic>?> obtenerPublicacionPorId({
    required int publicacionId,
  }) async {
    final resultado = await _supabase
        .from('publicaciones')
        .select()
        .eq('id', publicacionId)
        .maybeSingle();

    if (resultado == null) return null;

    final publicaciones = await _enriquecerPublicaciones([
      Map<String, dynamic>.from(resultado),
    ]);

    if (publicaciones.isEmpty) return null;

    return publicaciones.first;
  }

  // ---------------------------------------------------------
  // OBTENER IMÁGENES DE UNA PUBLICACIÓN
  // ---------------------------------------------------------

  Future<List<String>> obtenerImagenesPublicacion(int publicacionId) async {
    final resultado = await _supabase
        .from('publicacion_imagenes')
        .select('ruta')
        .eq('publicacion_id', publicacionId)
        .order('posicion', ascending: true);

    return resultado
        .map((registro) => registro['ruta']?.toString() ?? '')
        .where((ruta) => ruta.isNotEmpty)
        .toList();
  }

  // ---------------------------------------------------------
  // GUARDAR PUBLICACIÓN
  // ---------------------------------------------------------

  Future<int> guardarPublicacion({
    required String usuarioId,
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
    _validarUsuario(usuarioId);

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

    int? publicacionId;

    try {
      final comprobanteDisponible =
          _categoriaPermiteComprobante(categoria) && ofreceComprobante;

      final datos = <String, dynamic>{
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
        'acepta_ofertas': aceptaOfertas,
        'precio': precio,
        'colonia': _textoOpcional(colonia),
        'municipio': municipio.trim(),
        'latitud': latitud,
        'longitud': longitud,
        'referencia': _textoOpcional(referencia),
        'ofrece_comprobante': comprobanteDisponible,
        'estado_publicacion': 'activa',
      };

      final nuevaPublicacion = await _supabase
          .from('publicaciones')
          .insert(datos)
          .select('id')
          .single();

      publicacionId = (nuevaPublicacion['id'] as num).toInt();

      final imagenes = <Map<String, dynamic>>[];

      for (var posicion = 0; posicion < rutasPermanentes.length; posicion++) {
        imagenes.add({
          'publicacion_id': publicacionId,
          'ruta': rutasPermanentes[posicion],
          'posicion': posicion,
        });
      }

      await _supabase.from('publicacion_imagenes').insert(imagenes);

      return publicacionId;
    } catch (error) {
      // Si falla el registro de imágenes, intentamos eliminar
      // la publicación y los archivos que ya se subieron.
      if (publicacionId != null) {
        try {
          await _supabase
              .from('publicaciones')
              .delete()
              .eq('id', publicacionId)
              .eq('usuario_id', usuarioId);
        } catch (_) {
          // La limpieza no debe ocultar el error original.
        }
      }

      try {
        await ImagenService.instance.eliminarImagenes(rutasPermanentes);
      } catch (_) {
        // La limpieza no debe ocultar el error original.
      }

      rethrow;
    }
  }

  // ---------------------------------------------------------
  // OBTENER POSIBLES COMPRADORES
  // ---------------------------------------------------------

  Future<List<Map<String, dynamic>>> obtenerPosiblesCompradores({
    required int publicacionId,
    required String vendedorId,
  }) async {
    _validarUsuario(vendedorId);

    final publicacion = await _supabase
        .from('publicaciones')
        .select('id, usuario_id, estado_publicacion')
        .eq('id', publicacionId)
        .eq('usuario_id', vendedorId)
        .maybeSingle();

    if (publicacion == null) {
      throw Exception('La publicación no existe o no te pertenece.');
    }

    final conversaciones = await _supabase
        .from('conversaciones')
        .select('id, comprador_id, ultima_actividad')
        .eq('publicacion_id', publicacionId)
        .eq('vendedor_id', vendedorId)
        .order('ultima_actividad', ascending: false);

    final idsCompradores = conversaciones
        .map((c) => c['comprador_id']?.toString() ?? '')
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();

    if (idsCompradores.isEmpty) return [];

    final perfiles = await _supabase
        .from('perfiles')
        .select('id, nombre, municipio, activo')
        .inFilter('id', idsCompradores);

    final perfilesPorId = {
      for (final perfil in perfiles) perfil['id'].toString(): perfil,
    };

    final compradores = <Map<String, dynamic>>[];

    for (final conversacion in conversaciones) {
      final compradorId = conversacion['comprador_id']?.toString() ?? '';

      final perfil = perfilesPorId[compradorId];

      if (perfil == null || perfil['activo'] == false) {
        continue;
      }

      compradores.add({
        'id': compradorId,
        'nombre': perfil['nombre'],
        'correo': null,
        'municipio': perfil['municipio'],
        'conversacion_id': conversacion['id'],
        'ultima_actividad': conversacion['ultima_actividad'],
      });
    }

    return compradores;
  }

  // ---------------------------------------------------------
  // MARCAR COMO VENDIDA
  // ---------------------------------------------------------

  Future<int> marcarComoVendida({
    required int publicacionId,
    required String usuarioId,
    required String compradorId,
  }) async {
    _validarUsuario(usuarioId);
    _validarUsuario(compradorId);

    if (compradorId == usuarioId) {
      throw Exception('No puedes seleccionarte como comprador.');
    }

    final publicaciones = await _supabase
        .from('publicaciones')
        .select('id, usuario_id, estado_publicacion')
        .eq('id', publicacionId)
        .eq('usuario_id', usuarioId);

    if (publicaciones.isEmpty) {
      throw Exception('La publicación no existe o no te pertenece.');
    }

    final calificaciones = await _supabase
        .from('calificaciones')
        .select('id')
        .eq('publicacion_id', publicacionId)
        .limit(1);

    if (calificaciones.isNotEmpty) {
      throw Exception(
        'Esta publicación ya fue calificada y no puede cambiar de comprador.',
      );
    }

    final conversaciones = await _supabase
        .from('conversaciones')
        .select('id')
        .eq('publicacion_id', publicacionId)
        .eq('vendedor_id', usuarioId)
        .eq('comprador_id', compradorId)
        .limit(1);

    if (conversaciones.isEmpty) {
      throw Exception(
        'El comprador debe haber conversado contigo sobre esta publicación.',
      );
    }

    final comprador = await _supabase
        .from('perfiles')
        .select('id, activo')
        .eq('id', compradorId)
        .maybeSingle();

    if (comprador == null || comprador['activo'] == false) {
      throw Exception('El comprador seleccionado no está activo.');
    }

    final actualizadas = await _supabase
        .from('publicaciones')
        .update({'comprador_id': compradorId, 'estado_publicacion': 'vendida'})
        .eq('id', publicacionId)
        .eq('usuario_id', usuarioId)
        .select('id');

    if (actualizadas.isEmpty) {
      throw Exception('No se pudo actualizar la publicación.');
    }

    return actualizadas.length;
  }

  // ---------------------------------------------------------
  // CAMBIAR ESTADO DE PUBLICACIÓN
  // ---------------------------------------------------------

  Future<int> cambiarEstadoPublicacion({
    required int publicacionId,
    required String usuarioId,
    required String nuevoEstado,
  }) async {
    _validarUsuario(usuarioId);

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

    final publicaciones = await _supabase
        .from('publicaciones')
        .select('id, estado_publicacion')
        .eq('id', publicacionId)
        .eq('usuario_id', usuarioId);

    if (publicaciones.isEmpty) {
      throw Exception(
        'La publicación no existe o no pertenece al usuario activo.',
      );
    }

    final estadoActual =
        publicaciones.first['estado_publicacion']?.toString() ?? '';

    if (estadoActual == 'vendida') {
      final calificaciones = await _supabase
          .from('calificaciones')
          .select('id')
          .eq('publicacion_id', publicacionId)
          .limit(1);

      if (calificaciones.isNotEmpty) {
        throw Exception(
          'Una publicación calificada no puede reactivarse ni cambiar de estado.',
        );
      }
    }

    final actualizadas = await _supabase
        .from('publicaciones')
        .update({'estado_publicacion': estado})
        .eq('id', publicacionId)
        .eq('usuario_id', usuarioId)
        .select('id');

    if (actualizadas.isEmpty) {
      throw Exception('No se pudo actualizar la publicación.');
    }

    return actualizadas.length;
  }

  Future<int> activarPublicacion({
    required int publicacionId,
    required String usuarioId,
  }) {
    return cambiarEstadoPublicacion(
      publicacionId: publicacionId,
      usuarioId: usuarioId,
      nuevoEstado: 'activa',
    );
  }

  Future<int> pausarPublicacion({
    required int publicacionId,
    required String usuarioId,
  }) {
    return cambiarEstadoPublicacion(
      publicacionId: publicacionId,
      usuarioId: usuarioId,
      nuevoEstado: 'pausada',
    );
  }

  Future<int> desactivarPublicacion({
    required int publicacionId,
    required String usuarioId,
  }) {
    return cambiarEstadoPublicacion(
      publicacionId: publicacionId,
      usuarioId: usuarioId,
      nuevoEstado: 'inactiva',
    );
  }

  // ---------------------------------------------------------
  // COMPLETAR DATOS DE PUBLICACIONES
  // ---------------------------------------------------------

  Future<List<Map<String, dynamic>>> _enriquecerPublicaciones(
    List<Map<String, dynamic>> publicaciones,
  ) async {
    if (publicaciones.isEmpty) return publicaciones;

    final idsUsuarios = <String>{};

    for (final publicacion in publicaciones) {
      final vendedorId = publicacion['usuario_id']?.toString();
      final compradorId = publicacion['comprador_id']?.toString();

      if (vendedorId != null && vendedorId.isNotEmpty) {
        idsUsuarios.add(vendedorId);
      }

      if (compradorId != null && compradorId.isNotEmpty) {
        idsUsuarios.add(compradorId);
      }
    }

    final perfilesPorId = <String, Map<String, dynamic>>{};

    if (idsUsuarios.isNotEmpty) {
      final perfiles = await _supabase
          .from('perfiles')
          .select('id, nombre, municipio, eco_puntos')
          .inFilter('id', idsUsuarios.toList());

      for (final perfil in perfiles) {
        perfilesPorId[perfil['id'].toString()] = Map<String, dynamic>.from(
          perfil,
        );
      }
    }

    final idsPublicaciones = publicaciones
        .map((p) => (p['id'] as num).toInt())
        .toList();

    final imagenes = await _supabase
        .from('publicacion_imagenes')
        .select('publicacion_id, ruta, posicion')
        .inFilter('publicacion_id', idsPublicaciones)
        .order('posicion', ascending: true);

    final imagenesPorPublicacion = <int, List<String>>{};

    for (final imagen in imagenes) {
      final id = (imagen['publicacion_id'] as num).toInt();
      final ruta = imagen['ruta']?.toString() ?? '';

      if (ruta.isNotEmpty) {
        imagenesPorPublicacion.putIfAbsent(id, () => []).add(ruta);
      }
    }

    final idsVendedores = publicaciones
        .map((p) => p['usuario_id']?.toString() ?? '')
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();

    final calificacionesPorVendedor = <String, List<int>>{};

    if (idsVendedores.isNotEmpty) {
      final calificaciones = await _supabase
          .from('calificaciones')
          .select('vendedor_id, hojitas')
          .inFilter('vendedor_id', idsVendedores);

      for (final calificacion in calificaciones) {
        final vendedorId = calificacion['vendedor_id']?.toString() ?? '';

        final hojitas = (calificacion['hojitas'] as num?)?.toInt() ?? 0;

        calificacionesPorVendedor
            .putIfAbsent(vendedorId, () => [])
            .add(hojitas);
      }
    }

    for (final publicacion in publicaciones) {
      final id = (publicacion['id'] as num).toInt();

      final vendedorId = publicacion['usuario_id']?.toString() ?? '';

      final compradorId = publicacion['comprador_id']?.toString() ?? '';

      final vendedor = perfilesPorId[vendedorId];
      final comprador = perfilesPorId[compradorId];

      final rutas = imagenesPorPublicacion[id] ?? [];

      final calificaciones = calificacionesPorVendedor[vendedorId] ?? [];

      final promedio = calificaciones.isEmpty
          ? null
          : calificaciones.reduce((a, b) => a + b) / calificaciones.length;

      publicacion['propietario_nombre'] = vendedor?['nombre'];
      publicacion['propietario_correo'] = null;
      publicacion['propietario_municipio'] = vendedor?['municipio'];
      publicacion['propietario_ecopuntos'] = vendedor?['eco_puntos'];

      publicacion['comprador_nombre'] = comprador?['nombre'];
      publicacion['comprador_correo'] = null;

      publicacion['imagen_portada'] = rutas.isEmpty ? null : rutas.first;

      publicacion['imagenes'] = rutas;

      publicacion['propietario_promedio_hojitas'] = promedio;
      publicacion['propietario_total_calificaciones'] = calificaciones.length;

      publicacion['tiene_calificacion'] =
          calificaciones.isNotEmpty && await _tieneCalificacionPublicacion(id);
    }

    return publicaciones;
  }

  Future<bool> _tieneCalificacionPublicacion(int publicacionId) async {
    final resultado = await _supabase
        .from('calificaciones')
        .select('id')
        .eq('publicacion_id', publicacionId)
        .limit(1);

    return resultado.isNotEmpty;
  }

  // ---------------------------------------------------------
  // VALIDACIONES Y UTILIDADES
  // ---------------------------------------------------------

  void _validarUsuario(String usuarioId) {
    if (usuarioId.trim().isEmpty) {
      throw Exception('No se pudo identificar al usuario.');
    }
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
