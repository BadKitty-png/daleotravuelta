import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/sesion.dart';
import '../services/usuario_service.dart';
import '../widgets/estilo_app.dart';
import 'login_screen.dart';

import '../services/imagen_service.dart';

class DashboardAdminScreen extends StatefulWidget {
  const DashboardAdminScreen({super.key});

  @override
  State<DashboardAdminScreen> createState() => _DashboardAdminScreenState();
}

class _DashboardAdminScreenState extends State<DashboardAdminScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;

  int _seccion = 0;
  bool _cargando = true;

  int _totalUsuarios = 0;
  int _usuariosActivos = 0;
  int _totalPublicaciones = 0;
  int _publicacionesActivas = 0;
  int _totalCategorias = 0;

  List<Map<String, dynamic>> _usuarios = [];
  List<Map<String, dynamic>> _publicaciones = [];
  List<Map<String, dynamic>> _categorias = [];

  final TextEditingController _busqueda = TextEditingController();
  String _filtro = '';

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  @override
  void dispose() {
    _busqueda.dispose();
    super.dispose();
  }

  // ============================================================
  // CARGA DE INFORMACIÓN DESDE SUPABASE
  // ============================================================

  Future<void> _cargarDatos() async {
    if (mounted) {
      setState(() => _cargando = true);
    }

    try {
      final resultados = await Future.wait([
        _supabase
            .from('perfiles')
            .select('id, nombre, municipio, rol, activo, eco_puntos')
            .order('fecha_creacion', ascending: false),

        _supabase
            .from('publicaciones')
            .select()
            .order('fecha_creacion', ascending: false),

        _supabase.from('categorias').select().order('nombre', ascending: true),
      ]);

      final usuarios = List<Map<String, dynamic>>.from(resultados[0] as List);

      final publicaciones = List<Map<String, dynamic>>.from(
        resultados[1] as List,
      );

      final categorias = List<Map<String, dynamic>>.from(resultados[2] as List);

      // Relacionar publicaciones con sus propietarios.
      final usuariosPorId = <String, Map<String, dynamic>>{};

      for (final usuario in usuarios) {
        usuariosPorId[usuario['id'].toString()] = usuario;
      }

      for (final publicacion in publicaciones) {
        final propietarioId = publicacion['usuario_id']?.toString();
        final propietario = usuariosPorId[propietarioId];

        publicacion['propietario_nombre'] =
            propietario?['nombre'] ?? 'Usuario desconocido';
      }

      if (!mounted) return;

      setState(() {
        _usuarios = usuarios;
        _publicaciones = publicaciones;
        _categorias = categorias;

        _totalUsuarios = usuarios.length;
        _usuariosActivos = usuarios.where((u) => u['activo'] == true).length;

        _totalPublicaciones = publicaciones.length;
        _publicacionesActivas = publicaciones
            .where((p) => p['estado_publicacion'] == 'activa')
            .length;

        _totalCategorias = categorias.length;
        _cargando = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() => _cargando = false);
      _mensaje('Error al cargar los datos: $error');
    }
  }

  // ============================================================
  // SESIÓN
  // ============================================================

  Future<void> _cerrarSesion() async {
    final confirmar = await _confirmar(
      titulo: 'Cerrar sesión',
      mensaje: '¿Deseas salir del panel de administración?',
    );

    if (!confirmar) return;

    try {
      await UsuarioService.instance.cerrarSesion();

      Sesion.usuarioId = null;
      Sesion.nombre = 'Nombre de usuario';
      Sesion.correo = '';
      Sesion.municipio = 'Dolores Hidalgo';
      Sesion.rol = RolUsuario.usuario;

      if (!mounted) return;

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    } catch (error) {
      _mensaje('No se pudo cerrar la sesión: $error');
    }
  }

  // ============================================================
  // UTILIDADES
  // ============================================================

  void _mensaje(String mensaje) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensaje), behavior: SnackBarBehavior.floating),
    );
  }

  Future<bool> _confirmar({
    required String titulo,
    required String mensaje,
    String textoConfirmar = 'Confirmar',
  }) async {
    final resultado = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(titulo),
          content: Text(mensaje),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: DaleColores.verdeBosque,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(textoConfirmar),
            ),
          ],
        );
      },
    );

    return resultado ?? false;
  }

  bool _contiene(Object? valor, String busqueda) {
    if (busqueda.isEmpty) return true;

    return (valor?.toString() ?? '').toLowerCase().contains(busqueda);
  }

  bool _esActivo(Object? valor) => valor == true;

  String _idCorto(Object? id) {
    final texto = id?.toString() ?? '';

    if (texto.length <= 12) return texto;

    return '${texto.substring(0, 8)}...';
  }

  List<Map<String, dynamic>> get _usuariosFiltrados {
    final texto = _filtro.trim().toLowerCase();

    return _usuarios.where((usuario) {
      return _contiene(usuario['nombre'], texto) ||
          _contiene(usuario['municipio'], texto) ||
          _contiene(usuario['rol'], texto) ||
          _contiene(usuario['id'], texto);
    }).toList();
  }

  List<Map<String, dynamic>> get _publicacionesFiltradas {
    final texto = _filtro.trim().toLowerCase();

    return _publicaciones.where((publicacion) {
      return _contiene(publicacion['titulo'], texto) ||
          _contiene(publicacion['categoria'], texto) ||
          _contiene(publicacion['marca'], texto) ||
          _contiene(publicacion['propietario_nombre'], texto) ||
          _contiene(publicacion['estado_publicacion'], texto);
    }).toList();
  }

  List<Map<String, dynamic>> get _categoriasFiltradas {
    final texto = _filtro.trim().toLowerCase();

    return _categorias.where((categoria) {
      return _contiene(categoria['nombre'], texto);
    }).toList();
  }

  // ============================================================
  // INTERFAZ PRINCIPAL
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DaleColores.crema,
      appBar: AppBar(
        title: const Text(
          'Panel de administración',
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: DaleColores.verdeBosque,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Actualizar',
            onPressed: _cargarDatos,
            icon: const Icon(Icons.refresh_rounded),
          ),
          IconButton(
            tooltip: 'Cerrar sesión',
            onPressed: _cerrarSesion,
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: _cargando
          ? const Center(
              child: CircularProgressIndicator(color: DaleColores.verdeBosque),
            )
          : RefreshIndicator(
              color: DaleColores.verdeBosque,
              onRefresh: _cargarDatos,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  _encabezado(),
                  const SizedBox(height: 20),
                  _resumen(),
                  const SizedBox(height: 24),
                  _navegacion(),
                  const SizedBox(height: 16),
                  if (_seccion != 0) _buscador(),
                  _contenidoSeccion(),
                  const SizedBox(height: 30),
                ],
              ),
            ),
    );
  }

  Widget _encabezado() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [DaleColores.verdeBosque, DaleColores.verdeClaro],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Stack(
        children: [
          Positioned.fill(child: DecoracionOrganica()),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.admin_panel_settings, color: Colors.white, size: 36),
              SizedBox(height: 12),
              Text(
                'Bienvenido, administrador',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 5),
              Text(
                'Administra los usuarios, publicaciones y categorías de Dale la Vuelta.',
                style: TextStyle(color: Colors.white70, height: 1.4),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ============================================================
  // RESUMEN
  // ============================================================

  Widget _resumen() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Resumen general',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.bold,
            color: DaleColores.carbon,
          ),
        ),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.18,
          children: [
            _tarjetaResumen(
              titulo: 'Usuarios',
              cantidad: _totalUsuarios,
              icono: Icons.people_rounded,
              color: DaleColores.verdeClaro,
            ),
            _tarjetaResumen(
              titulo: 'Usuarios activos',
              cantidad: _usuariosActivos,
              icono: Icons.person_rounded,
              color: DaleColores.verdeBosque,
            ),
            _tarjetaResumen(
              titulo: 'Publicaciones',
              cantidad: _totalPublicaciones,
              icono: Icons.inventory_2_rounded,
              color: DaleColores.ambar,
            ),
            _tarjetaResumen(
              titulo: 'Publicaciones activas',
              cantidad: _publicacionesActivas,
              icono: Icons.check_circle_rounded,
              color: DaleColores.verdeClaro,
            ),
            _tarjetaResumen(
              titulo: 'Categorías',
              cantidad: _totalCategorias,
              icono: Icons.category_rounded,
              color: DaleColores.verdeLima,
            ),
          ],
        ),
      ],
    );
  }

  Widget _tarjetaResumen({
    required String titulo,
    required int cantidad,
    required IconData icono,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: DaleColores.blanco,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: DaleColores.borde),
        boxShadow: [
          BoxShadow(
            color: DaleColores.carbon.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icono, color: color, size: 25),
          const SizedBox(height: 8),
          Text(
            '$cantidad',
            style: const TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.bold,
              color: DaleColores.carbon,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            titulo,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: DaleColores.grisMusgo),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // NAVEGACIÓN Y BUSCADOR
  // ============================================================

  Widget _navegacion() {
    const opciones = [
      ('Resumen', Icons.dashboard_rounded),
      ('Usuarios', Icons.people_rounded),
      ('Publicaciones', Icons.inventory_2_rounded),
      ('Categorías', Icons.category_rounded),
    ];

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: List.generate(opciones.length, (indice) {
        final seleccionado = _seccion == indice;

        return ChoiceChip(
          selected: seleccionado,
          selectedColor: DaleColores.verdeBosque,
          backgroundColor: DaleColores.blanco,
          side: BorderSide(
            color: seleccionado ? DaleColores.verdeBosque : DaleColores.borde,
          ),
          labelStyle: TextStyle(
            color: seleccionado ? Colors.white : DaleColores.carbon,
            fontWeight: FontWeight.w600,
          ),
          checkmarkColor: Colors.white,
          label: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(opciones[indice].$2, size: 17),
              const SizedBox(width: 5),
              Text(opciones[indice].$1),
            ],
          ),
          onSelected: (_) {
            setState(() {
              _seccion = indice;
              _filtro = '';
              _busqueda.clear();
            });
          },
        );
      }),
    );
  }

  Widget _buscador() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextField(
        controller: _busqueda,
        onChanged: (valor) {
          setState(() => _filtro = valor);
        },
        decoration: InputDecoration(
          hintText: 'Buscar...',
          prefixIcon: const Icon(
            Icons.search_rounded,
            color: DaleColores.verdeBosque,
          ),
          filled: true,
          fillColor: DaleColores.blanco,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: DaleColores.borde),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: DaleColores.borde),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(
              color: DaleColores.verdeBosque,
              width: 1.5,
            ),
          ),
        ),
      ),
    );
  }

  Widget _contenidoSeccion() {
    switch (_seccion) {
      case 1:
        return _listaUsuarios();
      case 2:
        return _listaPublicaciones();
      case 3:
        return _listaCategorias();
      default:
        return _actividadResumen();
    }
  }

  Widget _actividadResumen() {
    return _contenedorSeccion(
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Administración del sistema',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: DaleColores.carbon,
            ),
          ),
          SizedBox(height: 10),
          Text('Selecciona una sección para administrar sus registros.'),
          SizedBox(height: 12),
          Text('• Usuarios: editar, activar y desactivar.'),
          Text('• Publicaciones: consultar y eliminar.'),
          Text('• Categorías: agregar, editar, activar y eliminar.'),
          SizedBox(height: 12),
          Text(
            'La eliminación definitiva de cuentas se gestiona desde un proceso seguro del servidor.',
            style: TextStyle(color: DaleColores.grisMusgo, height: 1.4),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // USUARIOS
  // ============================================================

  Widget _listaUsuarios() {
    final usuarios = _usuariosFiltrados;

    if (usuarios.isEmpty) {
      return _vacio('No se encontraron usuarios.');
    }

    return Column(
      children: usuarios.map((usuario) {
        final activo = _esActivo(usuario['activo']);
        final id = usuario['id']?.toString();
        final esUsuarioActual = id == Sesion.usuarioId;

        final nombre = usuario['nombre']?.toString() ?? 'Sin nombre';
        final municipio = usuario['municipio']?.toString() ?? 'Sin municipio';
        final rol = usuario['rol']?.toString() ?? 'usuario';

        return _tarjetaRegistro(
          icono: rol == 'administrador'
              ? Icons.admin_panel_settings_rounded
              : Icons.person_rounded,
          titulo: nombre,
          subtitulo: '$municipio · ${_nombreRol(rol)}\nID: ${_idCorto(id)}',
          estado: activo ? 'Activo' : 'Inactivo',
          colorEstado: activo ? DaleColores.verdeBosque : DaleColores.grisMusgo,
          acciones: [
            IconButton(
              tooltip: 'Editar usuario',
              onPressed: () => _editarUsuario(usuario),
              icon: const Icon(
                Icons.edit_rounded,
                color: DaleColores.verdeBosque,
              ),
            ),
            if (!esUsuarioActual)
              IconButton(
                tooltip: activo ? 'Desactivar usuario' : 'Activar usuario',
                onPressed: () => _cambiarEstadoUsuario(usuario),
                icon: Icon(
                  activo
                      ? Icons.block_rounded
                      : Icons.check_circle_outline_rounded,
                  color: activo ? DaleColores.ambar : DaleColores.verdeBosque,
                ),
              ),
          ],
        );
      }).toList(),
    );
  }

  Future<void> _editarUsuario(Map<String, dynamic> usuario) async {
    final nombre = TextEditingController(
      text: usuario['nombre']?.toString() ?? '',
    );

    final municipio = TextEditingController(
      text: usuario['municipio']?.toString() ?? '',
    );

    String rol = usuario['rol']?.toString() ?? 'usuario';

    const roles = ['usuario', 'organizacion', 'administrador'];

    if (!roles.contains(rol)) {
      rol = 'usuario';
    }

    final guardar = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Editar usuario'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _campoDialogo(controller: nombre, etiqueta: 'Nombre'),
                    _campoDialogo(controller: municipio, etiqueta: 'Municipio'),
                    DropdownButtonFormField<String>(
                      initialValue: rol,
                      decoration: const InputDecoration(
                        labelText: 'Rol',
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'usuario',
                          child: Text('Usuario'),
                        ),
                        DropdownMenuItem(
                          value: 'organizacion',
                          child: Text('Organización'),
                        ),
                        DropdownMenuItem(
                          value: 'administrador',
                          child: Text('Administrador'),
                        ),
                      ],
                      onChanged: (valor) {
                        if (valor != null) {
                          setDialogState(() => rol = valor);
                        }
                      },
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'El correo electrónico se administra desde Supabase Auth.',
                      style: TextStyle(
                        fontSize: 12,
                        color: DaleColores.grisMusgo,
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: const Text('Cancelar'),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: DaleColores.verdeBosque,
                  ),
                  onPressed: () => Navigator.pop(dialogContext, true),
                  child: const Text('Guardar'),
                ),
              ],
            );
          },
        );
      },
    );

    if (guardar == true) {
      final nombreLimpio = nombre.text.trim();
      final municipioLimpio = municipio.text.trim();

      if (nombreLimpio.isEmpty || municipioLimpio.isEmpty) {
        _mensaje('Completa todos los campos.');
      } else {
        try {
          await _supabase
              .from('perfiles')
              .update({
                'nombre': nombreLimpio,
                'municipio': municipioLimpio,
                'rol': rol,
              })
              .eq('id', usuario['id']);

          if (usuario['id']?.toString() == Sesion.usuarioId) {
            Sesion.nombre = nombreLimpio;
            Sesion.municipio = municipioLimpio;
            Sesion.rol = _rolDesdeTexto(rol);
          }

          _mensaje('Usuario actualizado correctamente.');
        } catch (error) {
          _mensaje('No se pudo actualizar el usuario: $error');
        }

        await _cargarDatos();
      }
    }

    nombre.dispose();
    municipio.dispose();
  }

  RolUsuario _rolDesdeTexto(String rol) {
    switch (rol) {
      case 'administrador':
        return RolUsuario.administrador;
      case 'organizacion':
        return RolUsuario.organizacion;
      default:
        return RolUsuario.usuario;
    }
  }

  Future<void> _cambiarEstadoUsuario(Map<String, dynamic> usuario) async {
    final activo = _esActivo(usuario['activo']);

    final confirmar = await _confirmar(
      titulo: activo ? 'Desactivar usuario' : 'Activar usuario',
      mensaje: activo
          ? '¿Deseas desactivar esta cuenta?'
          : '¿Deseas activar esta cuenta?',
    );

    if (!confirmar) return;

    try {
      await _supabase
          .from('perfiles')
          .update({'activo': !activo})
          .eq('id', usuario['id']);

      _mensaje('Estado del usuario actualizado.');
      await _cargarDatos();
    } catch (error) {
      _mensaje('No se pudo cambiar el estado: $error');
    }
  }

  // ============================================================
  // PUBLICACIONES
  // ============================================================

  Widget _listaPublicaciones() {
    final publicaciones = _publicacionesFiltradas;

    if (publicaciones.isEmpty) {
      return _vacio('No se encontraron publicaciones.');
    }

    return Column(
      children: publicaciones.map((publicacion) {
        final titulo = publicacion['titulo']?.toString() ?? 'Sin título';
        final categoria =
            publicacion['categoria']?.toString() ?? 'Sin categoría';
        final propietario =
            publicacion['propietario_nombre']?.toString() ??
            'Usuario desconocido';
        final municipio =
            publicacion['municipio']?.toString() ?? 'Sin municipio';
        final estado =
            publicacion['estado_publicacion']?.toString() ?? 'inactiva';

        final ofreceComprobante = publicacion['ofrece_comprobante'] == true;

        final descripcion = StringBuffer()
          ..writeln('Categoría: $categoria')
          ..writeln('Propietario: $propietario')
          ..write('Municipio: $municipio');

        if (ofreceComprobante) {
          descripcion.write('\nComprobante disponible por chat');
        }

        return _tarjetaRegistro(
          icono: Icons.inventory_2_rounded,
          titulo: titulo,
          subtitulo: descripcion.toString(),
          estado: _nombreEstadoPublicacion(estado),
          colorEstado: _colorEstadoPublicacion(estado),
          acciones: [
            IconButton(
              tooltip: 'Ver publicación',
              onPressed: () => _verPublicacion(publicacion),
              icon: const Icon(
                Icons.visibility_outlined,
                color: DaleColores.verdeBosque,
              ),
            ),
            IconButton(
              tooltip: 'Eliminar publicación',
              onPressed: () => _eliminarPublicacion(publicacion),
              icon: const Icon(
                Icons.delete_outline_rounded,
                color: Colors.redAccent,
              ),
            ),
          ],
        );
      }).toList(),
    );
  }

  // ============================================================
  // DETALLE DE PUBLICACIÓN PARA ADMINISTRACIÓN
  // ============================================================

  Future<void> _verPublicacion(Map<String, dynamic> publicacion) async {
    try {
      final imagenes = await _supabase
          .from('publicacion_imagenes')
          .select('ruta')
          .eq('publicacion_id', publicacion['id']);

      final rutas = <String>[];

      for (final imagen in imagenes) {
        final ruta = imagen['ruta']?.toString();

        if (ruta != null && ruta.isNotEmpty) {
          rutas.add(ImagenService.instance.obtenerUrlPublica(ruta));
        }
      }

      if (!mounted) return;

      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          return Dialog(
            backgroundColor: DaleColores.crema,
            insetPadding: const EdgeInsets.all(16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: 520,
                maxHeight: MediaQuery.of(dialogContext).size.height * 0.88,
              ),
              child: Column(
                children: [
                  // ENCABEZADO
                  Container(
                    padding: const EdgeInsets.all(17),
                    decoration: const BoxDecoration(
                      color: DaleColores.verdeBosque,
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(20),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Detalle de publicación',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(dialogContext),
                          icon: const Icon(
                            Icons.close_rounded,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // CONTENIDO
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _galeriaAdmin(rutas),

                          const SizedBox(height: 18),

                          Text(
                            publicacion['titulo']?.toString() ?? 'Sin título',
                            style: const TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.bold,
                              color: DaleColores.carbon,
                            ),
                          ),

                          const SizedBox(height: 8),

                          _datoAdmin('Descripción', publicacion['descripcion']),

                          _datoAdmin('Categoría', publicacion['categoria']),

                          _datoAdmin(
                            'Tipo de publicación',
                            publicacion['tipo_publicacion'],
                          ),

                          _datoAdmin(
                            'Precio',
                            publicacion['precio'] == null
                                ? null
                                : (publicacion['precio'] as num).toDouble() <= 0
                                ? 'Gratis'
                                : '\$${(publicacion['precio'] as num).toStringAsFixed(2)}',
                          ),

                          _datoAdmin('Marca', publicacion['marca']),

                          _datoAdmin(
                            'Estado del producto',
                            publicacion['estado_producto'],
                          ),

                          _datoAdmin(
                            'Propietario',
                            publicacion['propietario_nombre'],
                          ),

                          _datoAdmin('Municipio', publicacion['municipio']),

                          _datoAdmin('Colonia', publicacion['colonia']),

                          _datoAdmin(
                            'Estado de publicación',
                            _nombreEstadoPublicacion(
                              publicacion['estado_publicacion']?.toString() ??
                                  'inactiva',
                            ),
                          ),

                          _datoAdmin(
                            'Comprobante disponible',
                            publicacion['ofrece_comprobante'] == true
                                ? 'Sí'
                                : 'No',
                          ),

                          _datoAdmin(
                            'Fecha de publicación',
                            publicacion['fecha_creacion'],
                          ),

                          _datoAdmin('ID de publicación', publicacion['id']),

                          const SizedBox(height: 12),

                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: DaleColores.verdeLima.withValues(
                                alpha: 0.20,
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.info_outline_rounded,
                                  color: DaleColores.verdeBosque,
                                ),
                                SizedBox(width: 9),
                                Expanded(
                                  child: Text(
                                    'Revisa las fotografías y la información antes de tomar una decisión sobre esta publicación.',
                                    style: TextStyle(
                                      color: DaleColores.carbon,
                                      fontSize: 12,
                                      height: 1.4,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // ACCIONES
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(dialogContext),
                            child: const Text('Cerrar'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.redAccent,
                            ),
                            onPressed: () {
                              Navigator.pop(dialogContext);
                              _eliminarPublicacion(publicacion);
                            },
                            icon: const Icon(Icons.delete_outline_rounded),
                            label: const Text('Eliminar'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    } catch (error) {
      _mensaje('No se pudo consultar el detalle: $error');
    }
  }

  Widget _galeriaAdmin(List<String> rutas) {
    if (rutas.isEmpty) {
      return Container(
        height: 190,
        width: double.infinity,
        decoration: BoxDecoration(
          color: DaleColores.verdeLima.withValues(alpha: 0.25),
          borderRadius: BorderRadius.circular(15),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.image_not_supported_outlined,
              size: 45,
              color: DaleColores.verdeBosque,
            ),
            SizedBox(height: 8),
            Text('Esta publicación no tiene fotografías'),
          ],
        ),
      );
    }

    return SizedBox(
      height: 220,
      child: PageView.builder(
        itemCount: rutas.length,
        itemBuilder: (context, index) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(15),
              child: Image.network(
                rutas[index],
                width: double.infinity,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) {
                  return Container(
                    color: DaleColores.verdeLima.withValues(alpha: 0.2),
                    child: const Center(
                      child: Icon(
                        Icons.broken_image_outlined,
                        size: 45,
                        color: DaleColores.verdeBosque,
                      ),
                    ),
                  );
                },
                loadingBuilder: (context, child, progreso) {
                  if (progreso == null) return child;

                  return const Center(
                    child: CircularProgressIndicator(
                      color: DaleColores.verdeBosque,
                    ),
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _datoAdmin(String etiqueta, dynamic valor) {
    if (valor == null || valor.toString().trim().isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            etiqueta,
            style: const TextStyle(
              color: DaleColores.grisMusgo,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            valor.toString(),
            style: const TextStyle(
              color: DaleColores.carbon,
              fontSize: 14,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _eliminarPublicacion(Map<String, dynamic> publicacion) async {
    final confirmar = await _confirmar(
      titulo: 'Eliminar publicación',
      mensaje:
          '¿Deseas eliminar "${publicacion['titulo']}"? También se eliminarán sus registros relacionados.',
      textoConfirmar: 'Eliminar',
    );

    if (!confirmar) return;

    try {
      final publicacionId = publicacion['id'];

      // Recuperar las rutas antes de que la eliminación en cascada
      // borre los registros de publicacion_imagenes.
      final imagenes = await _supabase
          .from('publicacion_imagenes')
          .select('ruta')
          .eq('publicacion_id', publicacionId);

      final rutas = <String>[];

      for (final imagen in imagenes) {
        final ruta = imagen['ruta']?.toString();

        if (ruta != null && ruta.isNotEmpty) {
          final rutaStorage = _obtenerRutaStorage(ruta);

          if (rutaStorage != null) {
            rutas.add(rutaStorage);
          }
        }
      }

      // La base de datos elimina en cascada imágenes, favoritos,
      // conversaciones y otros registros relacionados.
      await _supabase.from('publicaciones').delete().eq('id', publicacionId);

      // El almacenamiento no elimina objetos automáticamente
      // cuando se elimina una fila de la base de datos.
      if (rutas.isNotEmpty) {
        try {
          await _supabase.storage.from('publicaciones').remove(rutas);
        } catch (error) {
          _mensaje(
            'La publicación se eliminó, pero algunas imágenes quedaron en Storage: $error',
          );
          await _cargarDatos();
          return;
        }
      }

      _mensaje('Publicación eliminada correctamente.');
      await _cargarDatos();
    } catch (error) {
      _mensaje('No se pudo eliminar la publicación: $error');
    }
  }

  String? _obtenerRutaStorage(String ruta) {
    // Si ya es una ruta relativa del bucket, se utiliza directamente.
    if (!ruta.startsWith('http://') && !ruta.startsWith('https://')) {
      return ruta;
    }

    // Si se guardó una URL pública, extraer la ruta del bucket.
    final uri = Uri.tryParse(ruta);

    if (uri == null) return null;

    const marcador = '/storage/v1/object/public/publicaciones/';
    final indice = uri.path.indexOf(marcador);

    if (indice == -1) return null;

    return Uri.decodeComponent(uri.path.substring(indice + marcador.length));
  }

  // ============================================================
  // CATEGORÍAS
  // ============================================================

  Widget _listaCategorias() {
    final categorias = _categoriasFiltradas;

    return Column(
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: DaleColores.verdeBosque,
            ),
            onPressed: _agregarCategoria,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Agregar categoría'),
          ),
        ),
        const SizedBox(height: 12),
        if (categorias.isEmpty)
          _vacio('No se encontraron categorías.')
        else
          ...categorias.map((categoria) {
            final activa = _esActivo(categoria['activa']);
            final nombre = categoria['nombre']?.toString() ?? 'Sin nombre';

            return _tarjetaRegistro(
              icono: Icons.category_rounded,
              titulo: nombre,
              subtitulo: 'Categoría de publicaciones',
              estado: activa ? 'Activa' : 'Inactiva',
              colorEstado: activa
                  ? DaleColores.verdeBosque
                  : DaleColores.grisMusgo,
              acciones: [
                IconButton(
                  tooltip: 'Editar categoría',
                  onPressed: () => _editarCategoria(categoria),
                  icon: const Icon(
                    Icons.edit_rounded,
                    color: DaleColores.verdeBosque,
                  ),
                ),
                IconButton(
                  tooltip: activa
                      ? 'Desactivar categoría'
                      : 'Activar categoría',
                  onPressed: () => _cambiarEstadoCategoria(categoria),
                  icon: Icon(
                    activa
                        ? Icons.block_rounded
                        : Icons.check_circle_outline_rounded,
                    color: activa ? DaleColores.ambar : DaleColores.verdeBosque,
                  ),
                ),
                IconButton(
                  tooltip: 'Eliminar categoría',
                  onPressed: () => _eliminarCategoria(categoria),
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: Colors.redAccent,
                  ),
                ),
              ],
            );
          }),
      ],
    );
  }

  Future<void> _agregarCategoria() async {
    final controller = TextEditingController();

    final resultado = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Nueva categoría'),
          content: TextField(
            controller: controller,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Nombre de la categoría',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: DaleColores.verdeBosque,
              ),
              onPressed: () {
                Navigator.pop(dialogContext, controller.text.trim());
              },
              child: const Text('Agregar'),
            ),
          ],
        );
      },
    );

    controller.dispose();

    if (resultado == null || resultado.trim().isEmpty) return;

    try {
      final nombre = resultado.trim();

      final existente = await _supabase
          .from('categorias')
          .select('id')
          .ilike('nombre', nombre)
          .limit(1);

      if (existente.isNotEmpty) {
        _mensaje('Ya existe una categoría con ese nombre.');
        return;
      }

      await _supabase.from('categorias').insert({
        'nombre': nombre,
        'activa': true,
      });

      _mensaje('Categoría agregada.');
      await _cargarDatos();
    } catch (error) {
      _mensaje('No se pudo agregar la categoría: $error');
    }
  }

  Future<void> _editarCategoria(Map<String, dynamic> categoria) async {
    final controller = TextEditingController(
      text: categoria['nombre']?.toString() ?? '',
    );

    final resultado = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Editar categoría'),
          content: TextField(
            controller: controller,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Nombre',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: DaleColores.verdeBosque,
              ),
              onPressed: () {
                Navigator.pop(dialogContext, controller.text.trim());
              },
              child: const Text('Guardar'),
            ),
          ],
        );
      },
    );

    controller.dispose();

    if (resultado == null || resultado.trim().isEmpty) return;

    final nombreAnterior = categoria['nombre']?.toString() ?? '';
    final nuevoNombre = resultado.trim();

    if (nombreAnterior == nuevoNombre) return;

    try {
      final existente = await _supabase
          .from('categorias')
          .select('id')
          .ilike('nombre', nuevoNombre)
          .neq('id', categoria['id'])
          .limit(1);

      if (existente.isNotEmpty) {
        _mensaje('Ya existe otra categoría con ese nombre.');
        return;
      }

      // Actualizar primero las publicaciones que usan el nombre anterior.
      await _supabase
          .from('publicaciones')
          .update({'categoria': nuevoNombre})
          .eq('categoria', nombreAnterior);

      await _supabase
          .from('categorias')
          .update({'nombre': nuevoNombre})
          .eq('id', categoria['id']);

      _mensaje('Categoría actualizada.');
      await _cargarDatos();
    } catch (error) {
      _mensaje('No se pudo actualizar la categoría: $error');
      await _cargarDatos();
    }
  }

  Future<void> _cambiarEstadoCategoria(Map<String, dynamic> categoria) async {
    final activa = _esActivo(categoria['activa']);

    final confirmar = await _confirmar(
      titulo: activa ? 'Desactivar categoría' : 'Activar categoría',
      mensaje: '¿Deseas cambiar el estado de esta categoría?',
    );

    if (!confirmar) return;

    try {
      await _supabase
          .from('categorias')
          .update({'activa': !activa})
          .eq('id', categoria['id']);

      _mensaje('Estado de categoría actualizado.');
      await _cargarDatos();
    } catch (error) {
      _mensaje('No se pudo cambiar el estado: $error');
    }
  }

  Future<void> _eliminarCategoria(Map<String, dynamic> categoria) async {
    try {
      final publicaciones = await _supabase
          .from('publicaciones')
          .select('id')
          .eq('categoria', categoria['nombre'])
          .limit(1);

      if (publicaciones.isNotEmpty) {
        _mensaje(
          'No puedes eliminar esta categoría porque tiene publicaciones asociadas. Puedes desactivarla.',
        );
        return;
      }

      final confirmar = await _confirmar(
        titulo: 'Eliminar categoría',
        mensaje: '¿Deseas eliminar "${categoria['nombre']}"?',
        textoConfirmar: 'Eliminar',
      );

      if (!confirmar) return;

      await _supabase.from('categorias').delete().eq('id', categoria['id']);

      _mensaje('Categoría eliminada.');
      await _cargarDatos();
    } catch (error) {
      _mensaje('No se pudo eliminar la categoría: $error');
    }
  }

  // ============================================================
  // COMPONENTES REUTILIZABLES
  // ============================================================

  Widget _tarjetaRegistro({
    required IconData icono,
    required String titulo,
    required String subtitulo,
    required String estado,
    required Color colorEstado,
    required List<Widget> acciones,
  }) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: DaleColores.blanco,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: DaleColores.borde),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            backgroundColor: DaleColores.verdeLima.withValues(alpha: 0.35),
            child: Icon(icono, color: DaleColores.verdeBosque),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: DaleColores.carbon,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitulo,
                  style: const TextStyle(
                    fontSize: 12,
                    color: DaleColores.grisMusgo,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  estado,
                  style: TextStyle(
                    fontSize: 12,
                    color: colorEstado,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          Wrap(spacing: 0, children: acciones),
        ],
      ),
    );
  }

  Widget _contenedorSeccion({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: DaleColores.blanco,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: DaleColores.borde),
      ),
      child: child,
    );
  }

  Widget _vacio(String mensaje) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: DaleColores.blanco,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: DaleColores.borde),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.search_off_rounded,
            size: 38,
            color: DaleColores.grisMusgo,
          ),
          const SizedBox(height: 10),
          Text(mensaje, textAlign: TextAlign.center),
        ],
      ),
    );
  }

  Widget _campoDialogo({
    required TextEditingController controller,
    required String etiqueta,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        decoration: InputDecoration(
          labelText: etiqueta,
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }

  // ============================================================
  // ETIQUETAS Y ESTADOS
  // ============================================================

  String _nombreRol(String rol) {
    switch (rol) {
      case 'administrador':
        return 'Administrador';
      case 'organizacion':
        return 'Organización';
      default:
        return 'Usuario';
    }
  }

  String _nombreEstadoPublicacion(String estado) {
    switch (estado) {
      case 'activa':
        return 'Activa';
      case 'pausada':
        return 'Pausada';
      case 'vendida':
        return 'Vendida';
      case 'inactiva':
        return 'Inactiva';
      default:
        return estado;
    }
  }

  Color _colorEstadoPublicacion(String estado) {
    switch (estado) {
      case 'activa':
        return DaleColores.verdeBosque;
      case 'pausada':
        return DaleColores.ambar;
      case 'vendida':
        return DaleColores.verdeClaro;
      default:
        return DaleColores.grisMusgo;
    }
  }
}
