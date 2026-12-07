import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/sesion.dart';

class UsuarioService {
  static final UsuarioService instance = UsuarioService._init();

  UsuarioService._init();

  final SupabaseClient _supabase = Supabase.instance.client;

  RolUsuario _rolDesdeTexto(Object? valor) {
    switch (valor?.toString().trim().toLowerCase()) {
      case 'administrador':
      case 'admin':
        return RolUsuario.administrador;

      case 'organizacion':
      case 'organización':
        return RolUsuario.organizacion;

      default:
        return RolUsuario.usuario;
    }
  }

  Map<String, dynamic> _prepararUsuario(
    Map<String, dynamic> perfil,
    String correo,
  ) {
    return {...perfil, 'id': perfil['id']?.toString() ?? '', 'correo': correo};
  }

  void _guardarSesionEnMemoria(Map<String, dynamic> usuario) {
    Sesion.usuarioId = usuario['id']?.toString();
    Sesion.nombre = usuario['nombre']?.toString() ?? 'Usuario';
    Sesion.correo = usuario['correo']?.toString() ?? '';
    Sesion.municipio = usuario['municipio']?.toString() ?? 'Dolores Hidalgo';
    Sesion.rol = _rolDesdeTexto(usuario['rol']);
  }

  void _limpiarSesionEnMemoria() {
    Sesion.usuarioId = null;
    Sesion.nombre = 'Nombre de usuario';
    Sesion.correo = '';
    Sesion.municipio = 'Dolores Hidalgo';
    Sesion.rol = RolUsuario.usuario;
  }

  // Recuperar el perfil del usuario autenticado.
  Future<Map<String, dynamic>> _obtenerPerfil(User usuario) async {
    final perfil = await _supabase
        .from('perfiles')
        .select()
        .eq('id', usuario.id)
        .maybeSingle();

    if (perfil == null) {
      throw Exception(
        'Tu cuenta existe, pero todavía no se encuentra su perfil. '
        'Vuelve a intentarlo en unos momentos.',
      );
    }

    if (perfil['activo'] == false) {
      await _supabase.auth.signOut();
      _limpiarSesionEnMemoria();
      throw Exception('Esta cuenta se encuentra desactivada.');
    }

    final datos = _prepararUsuario(perfil, usuario.email ?? '');

    _guardarSesionEnMemoria(datos);
    return datos;
  }

  // Registrar usuario u organización.
  Future<String> registrarUsuario({
    required String nombre,
    required String correo,
    required String password,
    required String municipio,
    required String rol,
  }) async {
    final nombreLimpio = nombre.trim();
    final correoLimpio = correo.trim().toLowerCase();
    final municipioLimpio = municipio.trim();
    final rolLimpio = rol.trim().toLowerCase();

    if (nombreLimpio.isEmpty ||
        correoLimpio.isEmpty ||
        municipioLimpio.isEmpty) {
      throw Exception('Completa todos los campos.');
    }

    if (password.length < 8) {
      throw Exception('La contraseña debe tener al menos 8 caracteres.');
    }

    if (rolLimpio != 'usuario' && rolLimpio != 'organizacion') {
      throw Exception('El rol seleccionado no está permitido.');
    }

    try {
      final respuesta = await _supabase.auth.signUp(
        email: correoLimpio,
        password: password,
        data: {
          'nombre': nombreLimpio,
          'municipio': municipioLimpio,
          'rol': rolLimpio,
        },
      );

      final usuario = respuesta.user;

      if (usuario == null) {
        throw Exception(
          'No fue posible crear la cuenta. Inténtalo nuevamente.',
        );
      }

      // Si Supabase tiene confirmación de correo desactivada,
      // normalmente ya habrá una sesión activa.
      if (respuesta.session != null) {
        await _obtenerPerfil(usuario);
      }

      return usuario.id;
    } on AuthException catch (e) {
      throw Exception(e.message);
    } on PostgrestException catch (e) {
      throw Exception('Error al guardar el perfil: ${e.message}');
    }
  }

  // Iniciar sesión.
  Future<Map<String, dynamic>> iniciarSesion({
    required String correo,
    required String password,
  }) async {
    final correoLimpio = correo.trim().toLowerCase();

    if (correoLimpio.isEmpty || password.isEmpty) {
      throw Exception('Ingresa tu correo y contraseña.');
    }

    try {
      final respuesta = await _supabase.auth.signInWithPassword(
        email: correoLimpio,
        password: password,
      );

      final usuario = respuesta.user;

      if (usuario == null) {
        throw Exception('No fue posible iniciar sesión.');
      }

      return await _obtenerPerfil(usuario);
    } on AuthException catch (e) {
      throw Exception(e.message);
    } on PostgrestException catch (e) {
      throw Exception('Error al consultar tu perfil: ${e.message}');
    }
  }

  // Recuperar la sesión de Supabase al abrir la aplicación.
  Future<Map<String, dynamic>?> obtenerSesion() async {
    try {
      final usuario = _supabase.auth.currentUser;

      if (usuario == null) {
        _limpiarSesionEnMemoria();
        return null;
      }

      return await _obtenerPerfil(usuario);
    } on AuthException {
      _limpiarSesionEnMemoria();
      return null;
    } on PostgrestException catch (e) {
      throw Exception('No se pudo recuperar tu perfil: ${e.message}');
    }
  }

  // Cerrar sesión en Supabase.
  Future<void> cerrarSesion() async {
    try {
      await _supabase.auth.signOut();
    } finally {
      _limpiarSesionEnMemoria();
    }
  }

  // La creación de administradores se realiza de forma controlada
  // desde Supabase, nunca mediante el registro público de la aplicación.
  Future<String> registrarAdministrador({
    required String nombre,
    required String correo,
    required String password,
    required String municipio,
  }) async {
    throw Exception(
      'Por seguridad, los administradores deben crearse '
      'desde el panel de Supabase.',
    );
  }

  // La promoción a administrador también debe realizarse
  // desde el panel de Supabase.
  Future<void> convertirEnAdministrador(String correo) async {
    throw Exception(
      'La asignación del rol administrador debe realizarse '
      'desde Supabase.',
    );
  }
}
