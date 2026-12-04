import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/sesion.dart';

class ChatService {
  ChatService._();

  static final ChatService instance = ChatService._();

  final SupabaseClient _supabase = Supabase.instance.client;

  String get _miUsuarioId {
    final id = Sesion.usuarioId;

    if (id == null || id.isEmpty) {
      throw Exception('Debes iniciar sesión para usar el chat.');
    }

    return id;
  }

  // Obtener el nombre de otro usuario.
  Future<String> obtenerNombreUsuario(String usuarioId) async {
    final resultado = await _supabase
        .from('perfiles')
        .select('nombre')
        .eq('id', usuarioId)
        .maybeSingle();

    return resultado?['nombre']?.toString() ?? 'Usuario';
  }

  // Crear una conversación o recuperar una existente.
  Future<int> crearORecuperarConversacion({
    required int publicacionId,
    required String vendedorId,
  }) async {
    final compradorId = _miUsuarioId;

    if (compradorId == vendedorId) {
      throw Exception('No puedes iniciar un chat contigo mismo.');
    }

    final existente = await _supabase
        .from('conversaciones')
        .select('id')
        .eq('publicacion_id', publicacionId)
        .eq('comprador_id', compradorId)
        .eq('vendedor_id', vendedorId)
        .maybeSingle();

    if (existente != null) {
      return (existente['id'] as num).toInt();
    }

    final ahora = DateTime.now().toUtc().toIso8601String();

    final nueva = await _supabase
        .from('conversaciones')
        .insert({
          'publicacion_id': publicacionId,
          'comprador_id': compradorId,
          'vendedor_id': vendedorId,
          'fecha_creacion': ahora,
          'ultima_actividad': ahora,
        })
        .select('id')
        .single();

    return (nueva['id'] as num).toInt();
  }

  // Obtener las conversaciones del usuario actual.
  Future<List<Map<String, dynamic>>> obtenerConversaciones() async {
    final usuarioId = _miUsuarioId;

    final conversaciones = await _supabase
        .from('conversaciones')
        .select()
        .or('comprador_id.eq.$usuarioId,vendedor_id.eq.$usuarioId')
        .order('ultima_actividad', ascending: false);

    final resultado = <Map<String, dynamic>>[];

    for (final conversacion in conversaciones) {
      final compradorId = conversacion['comprador_id'].toString();
      final vendedorId = conversacion['vendedor_id'].toString();

      final esComprador = compradorId == usuarioId;
      final otroUsuarioId = esComprador ? vendedorId : compradorId;

      final publicacion = await _supabase
          .from('publicaciones')
          .select('titulo')
          .eq('id', conversacion['publicacion_id'])
          .maybeSingle();

      final perfil = await _supabase
          .from('perfiles')
          .select('nombre')
          .eq('id', otroUsuarioId)
          .maybeSingle();

      final mensajes = await _supabase
          .from('mensajes')
          .select('texto, autor_id, leido, fecha_envio')
          .eq('conversacion_id', conversacion['id'])
          .order('fecha_envio', ascending: false);

      final noLeidos = mensajes.where((mensaje) {
        return mensaje['autor_id'].toString() != usuarioId &&
            mensaje['leido'] == false;
      }).length;

      resultado.add({
        ...conversacion,
        'publicacion_titulo': publicacion?['titulo'] ?? 'Publicación',
        'otro_nombre': perfil?['nombre'] ?? 'Usuario',
        'otro_usuario_id': otroUsuarioId,
        'ultimo_mensaje': mensajes.isEmpty ? null : mensajes.first['texto'],
        'no_leidos': noLeidos,
      });
    }

    return resultado;
  }

  // Obtener mensajes de una conversación.
  Future<List<Map<String, dynamic>>> obtenerMensajes(int conversacionId) async {
    await _comprobarParticipante(conversacionId);

    final mensajes = await _supabase
        .from('mensajes')
        .select()
        .eq('conversacion_id', conversacionId)
        .order('fecha_envio', ascending: true);

    final resultado = <Map<String, dynamic>>[];

    for (final mensaje in mensajes) {
      final perfil = await _supabase
          .from('perfiles')
          .select('nombre')
          .eq('id', mensaje['autor_id'])
          .maybeSingle();

      resultado.add({
        ...mensaje,
        'autor_nombre': perfil?['nombre'] ?? 'Usuario',
      });
    }

    return resultado;
  }

  // Enviar un mensaje.
  Future<void> enviarMensaje({
    required int conversacionId,
    required String texto,
  }) async {
    final contenido = texto.trim();

    if (contenido.isEmpty) return;

    if (contenido.length > 2000) {
      throw Exception('El mensaje no puede superar 2000 caracteres.');
    }

    await _comprobarParticipante(conversacionId);

    final ahora = DateTime.now().toUtc().toIso8601String();

    await _supabase.from('mensajes').insert({
      'conversacion_id': conversacionId,
      'autor_id': _miUsuarioId,
      'texto': contenido,
      'fecha_envio': ahora,
      'leido': false,
    });

    await _supabase
        .from('conversaciones')
        .update({'ultima_actividad': ahora})
        .eq('id', conversacionId);
  }

  // Marcar como leídos los mensajes recibidos.
  Future<void> marcarComoLeidos(int conversacionId) async {
    await _comprobarParticipante(conversacionId);

    await _supabase
        .from('mensajes')
        .update({'leido': true})
        .eq('conversacion_id', conversacionId)
        .neq('autor_id', _miUsuarioId)
        .eq('leido', false);
  }

  // Comprobar que el usuario pertenece a la conversación.
  Future<void> _comprobarParticipante(int conversacionId) async {
    final usuarioId = _miUsuarioId;

    final resultado = await _supabase
        .from('conversaciones')
        .select('id')
        .eq('id', conversacionId)
        .or('comprador_id.eq.$usuarioId,vendedor_id.eq.$usuarioId')
        .maybeSingle();

    if (resultado == null) {
      throw Exception('No tienes acceso a esta conversación.');
    }
  }
}
