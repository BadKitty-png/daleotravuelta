import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';

import '../database/base_datos.dart';
import '../models/sesion.dart';
import '../services/usuario_service.dart';
import '../widgets/estilo_app.dart';
import 'login_screen.dart';

class DashboardAdminScreen extends StatefulWidget {
  const DashboardAdminScreen({super.key});

  @override
  State<DashboardAdminScreen> createState() => _DashboardAdminScreenState();
}

class _DashboardAdminScreenState extends State<DashboardAdminScreen> {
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

  Future<Database> get _db async {
    return BaseDatos.instance.database;
  }

  Future<void> _cargarDatos() async {
    if (mounted) {
      setState(() => _cargando = true);
    }

    try {
      final db = await _db;

      final usuarios = await db.query('usuarios', orderBy: 'id DESC');

      final publicaciones = await db.rawQuery('''
        SELECT
          p.*,
          u.nombre AS propietario_nombre,
          u.correo AS propietario_correo
        FROM publicaciones p
        LEFT JOIN usuarios u ON u.id = p.usuario_id
        ORDER BY p.id DESC
      ''');

      final categorias = await db.query('categorias', orderBy: 'nombre ASC');

      final totalUsuarios = await db.rawQuery(
        'SELECT COUNT(*) AS total FROM usuarios',
      );

      final usuariosActivos = await db.rawQuery('''
        SELECT COUNT(*) AS total
        FROM usuarios
        WHERE activo = 1
        ''');

      final totalPublicaciones = await db.rawQuery(
        'SELECT COUNT(*) AS total FROM publicaciones',
      );

      final publicacionesActivas = await db.rawQuery('''
        SELECT COUNT(*) AS total
        FROM publicaciones
        WHERE estado_publicacion = 'activa'
        ''');

      if (!mounted) return;

      setState(() {
        _usuarios = usuarios;
        _publicaciones = publicaciones;
        _categorias = categorias;

        _totalUsuarios = _obtenerTotal(totalUsuarios);
        _usuariosActivos = _obtenerTotal(usuariosActivos);
        _totalPublicaciones = _obtenerTotal(totalPublicaciones);
        _publicacionesActivas = _obtenerTotal(publicacionesActivas);
        _totalCategorias = categorias.length;

        _cargando = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() => _cargando = false);

      _mensaje('Error al cargar los datos: $error');
    }
  }

  int _obtenerTotal(List<Map<String, Object?>> resultado) {
    if (resultado.isEmpty) return 0;

    final valor = resultado.first['total'];

    return valor is num ? valor.toInt() : 0;
  }

  Future<void> _cerrarSesion() async {
    final confirmar = await _confirmar(
      titulo: 'Cerrar sesión',
      mensaje: '¿Deseas salir del panel de administración?',
    );

    if (!confirmar) return;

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
  }

  Future<void> _registrarAdministrador() async {
    final nombre = TextEditingController();
    final correo = TextEditingController();
    final municipio = TextEditingController();
    final password = TextEditingController();
    final confirmarPassword = TextEditingController();

    final formKey = GlobalKey<FormState>();

    bool ocultarPassword = true;

    final guardar = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Registrar administrador'),
              content: SizedBox(
                width: 430,
                child: Form(
                  key: formKey,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _campoAdministrador(
                          controller: nombre,
                          etiqueta: 'Nombre completo',
                        ),
                        _campoAdministrador(
                          controller: correo,
                          etiqueta: 'Correo electrónico',
                          tipo: TextInputType.emailAddress,
                        ),
                        _campoAdministrador(
                          controller: municipio,
                          etiqueta: 'Municipio',
                        ),
                        _campoAdministrador(
                          controller: password,
                          etiqueta: 'Contraseña',
                          ocultar: ocultarPassword,
                          sufijo: IconButton(
                            onPressed: () {
                              setDialogState(() {
                                ocultarPassword = !ocultarPassword;
                              });
                            },
                            icon: Icon(
                              ocultarPassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                          ),
                        ),
                        _campoAdministrador(
                          controller: confirmarPassword,
                          etiqueta: 'Confirmar contraseña',
                          ocultar: ocultarPassword,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext, false);
                  },
                  child: const Text('Cancelar'),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: DaleColores.verdeBosque,
                  ),
                  onPressed: () {
                    if (!(formKey.currentState?.validate() ?? false)) {
                      return;
                    }

                    if (password.text != confirmarPassword.text) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Las contraseñas no coinciden.'),
                        ),
                      );
                      return;
                    }

                    Navigator.pop(dialogContext, true);
                  },
                  child: const Text('Registrar'),
                ),
              ],
            );
          },
        );
      },
    );

    if (guardar == true) {
      try {
        await UsuarioService.instance.registrarAdministrador(
          nombre: nombre.text.trim(),
          correo: correo.text.trim(),
          password: password.text,
          municipio: municipio.text.trim(),
        );

        if (mounted) {
          _mensaje('Administrador registrado correctamente.');
        }

        await _cargarDatos();
      } catch (error) {
        if (mounted) {
          _mensaje(error.toString().replaceFirst('Exception: ', ''));
        }
      }
    }

    nombre.dispose();
    correo.dispose();
    municipio.dispose();
    password.dispose();
    confirmarPassword.dispose();
  }

  Widget _campoAdministrador({
    required TextEditingController controller,
    required String etiqueta,
    TextInputType tipo = TextInputType.text,
    bool ocultar = false,
    Widget? sufijo,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        keyboardType: tipo,
        obscureText: ocultar,
        validator: (valor) {
          final texto = valor?.trim() ?? '';

          if (texto.isEmpty) {
            return 'Este campo es obligatorio.';
          }

          if (etiqueta == 'Correo electrónico' &&
              (!texto.contains('@') || !texto.contains('.'))) {
            return 'Ingresa un correo válido.';
          }

          if (etiqueta.contains('Contraseña') && texto.length < 8) {
            return 'Usa por lo menos 8 caracteres.';
          }

          return null;
        },
        decoration: InputDecoration(
          labelText: etiqueta,
          suffixIcon: sufijo,
          filled: true,
          fillColor: DaleColores.crema,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }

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
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancelar'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: DaleColores.verdeBosque,
              ),
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: Text(textoConfirmar),
            ),
          ],
        );
      },
    );

    return resultado ?? false;
  }

  List<Map<String, dynamic>> get _usuariosFiltrados {
    final texto = _filtro.trim().toLowerCase();

    return _usuarios.where((usuario) {
      return _contiene(usuario['nombre'], texto) ||
          _contiene(usuario['correo'], texto) ||
          _contiene(usuario['municipio'], texto) ||
          _contiene(usuario['rol'], texto);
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

  bool _contiene(Object? valor, String busqueda) {
    if (busqueda.isEmpty) return true;

    return (valor?.toString() ?? '').toLowerCase().contains(busqueda);
  }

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
            tooltip: 'Registrar administrador',
            onPressed: _registrarAdministrador,
            icon: const Icon(Icons.person_add_alt_1_rounded),
          ),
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
          Text('• Usuarios: editar, activar, desactivar y eliminar.'),
          Text('• Publicaciones: consultar y eliminar cuando sea necesario.'),
          Text('• Categorías: agregar, editar, activar y eliminar.'),
          SizedBox(height: 12),
          Text(
            'Los propietarios administran el estado de sus publicaciones y los acuerdos se realizan mediante el chat.',
            style: TextStyle(color: DaleColores.grisMusgo, height: 1.4),
          ),
        ],
      ),
    );
  }

  Widget _listaUsuarios() {
    final usuarios = _usuariosFiltrados;

    if (usuarios.isEmpty) {
      return _vacio('No se encontraron usuarios.');
    }

    return Column(
      children: usuarios.map((usuario) {
        final activo = usuario['activo'] == 1;
        final esUsuarioActual = usuario['id'] == Sesion.usuarioId;

        final nombre = usuario['nombre']?.toString() ?? 'Sin nombre';
        final correo = usuario['correo']?.toString() ?? 'Sin correo';
        final municipio = usuario['municipio']?.toString() ?? 'Sin municipio';
        final rol = usuario['rol']?.toString() ?? 'usuario';

        return _tarjetaRegistro(
          icono: rol == 'administrador'
              ? Icons.admin_panel_settings_rounded
              : Icons.person_rounded,
          titulo: nombre,
          subtitulo: '$correo\n$municipio · ${_nombreRol(rol)}',
          estado: activo ? 'Activo' : 'Inactivo',
          colorEstado: activo ? DaleColores.verdeBosque : DaleColores.grisMusgo,
          acciones: [
            IconButton(
              tooltip: 'Editar usuario',
              onPressed: () {
                _editarUsuario(usuario);
              },
              icon: const Icon(
                Icons.edit_rounded,
                color: DaleColores.verdeBosque,
              ),
            ),
            if (!esUsuarioActual)
              IconButton(
                tooltip: activo ? 'Desactivar usuario' : 'Activar usuario',
                onPressed: () {
                  _cambiarEstadoUsuario(usuario);
                },
                icon: Icon(
                  activo
                      ? Icons.block_rounded
                      : Icons.check_circle_outline_rounded,
                  color: activo ? DaleColores.ambar : DaleColores.verdeBosque,
                ),
              ),
            if (!esUsuarioActual)
              IconButton(
                tooltip: 'Eliminar usuario',
                onPressed: () {
                  _eliminarUsuario(usuario);
                },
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

        final ofreceComprobante =
            publicacion['ofrece_comprobante'] == 1 ||
            publicacion['ofrece_comprobante'] == true;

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
              tooltip: 'Eliminar publicación',
              onPressed: () {
                _eliminarPublicacion(publicacion);
              },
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
            final activa = categoria['activa'] == 1;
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
                  onPressed: () {
                    _editarCategoria(categoria);
                  },
                  icon: const Icon(
                    Icons.edit_rounded,
                    color: DaleColores.verdeBosque,
                  ),
                ),
                IconButton(
                  tooltip: activa
                      ? 'Desactivar categoría'
                      : 'Activar categoría',
                  onPressed: () {
                    _cambiarEstadoCategoria(categoria);
                  },
                  icon: Icon(
                    activa
                        ? Icons.block_rounded
                        : Icons.check_circle_outline_rounded,
                    color: activa ? DaleColores.ambar : DaleColores.verdeBosque,
                  ),
                ),
                IconButton(
                  tooltip: 'Eliminar categoría',
                  onPressed: () {
                    _eliminarCategoria(categoria);
                  },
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

  Future<void> _editarUsuario(Map<String, dynamic> usuario) async {
    final nombre = TextEditingController(
      text: usuario['nombre']?.toString() ?? '',
    );
    final correo = TextEditingController(
      text: usuario['correo']?.toString() ?? '',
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
                    _campoDialogo(
                      controller: correo,
                      etiqueta: 'Correo electrónico',
                    ),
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
                          setDialogState(() {
                            rol = valor;
                          });
                        }
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext, false);
                  },
                  child: const Text('Cancelar'),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: DaleColores.verdeBosque,
                  ),
                  onPressed: () {
                    Navigator.pop(dialogContext, true);
                  },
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
      final correoLimpio = correo.text.trim().toLowerCase();
      final municipioLimpio = municipio.text.trim();

      if (nombreLimpio.isEmpty ||
          correoLimpio.isEmpty ||
          municipioLimpio.isEmpty) {
        _mensaje('Completa todos los campos.');
      } else {
        try {
          final db = await _db;

          final duplicado = await db.query(
            'usuarios',
            where: 'correo = ? AND id != ?',
            whereArgs: [correoLimpio, usuario['id']],
            limit: 1,
          );

          if (duplicado.isNotEmpty) {
            _mensaje('Ese correo ya pertenece a otro usuario.');
          } else {
            await db.update(
              'usuarios',
              {
                'nombre': nombreLimpio,
                'correo': correoLimpio,
                'municipio': municipioLimpio,
                'rol': rol,
              },
              where: 'id = ?',
              whereArgs: [usuario['id']],
            );

            if (usuario['id'] == Sesion.usuarioId) {
              Sesion.nombre = nombreLimpio;
              Sesion.correo = correoLimpio;
              Sesion.municipio = municipioLimpio;
              Sesion.rol = _rolDesdeTexto(rol);
            }

            _mensaje('Usuario actualizado correctamente.');
          }
        } catch (error) {
          _mensaje('No se pudo actualizar el usuario: $error');
        }

        await _cargarDatos();
      }
    }

    nombre.dispose();
    correo.dispose();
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
    final activo = usuario['activo'] == 1;

    final confirmar = await _confirmar(
      titulo: activo ? 'Desactivar usuario' : 'Activar usuario',
      mensaje: activo
          ? '¿Deseas desactivar esta cuenta?'
          : '¿Deseas activar esta cuenta?',
    );

    if (!confirmar) return;

    try {
      final db = await _db;

      await db.update(
        'usuarios',
        {'activo': activo ? 0 : 1},
        where: 'id = ?',
        whereArgs: [usuario['id']],
      );

      if (activo) {
        await db.delete(
          'sesion',
          where: 'usuario_id = ?',
          whereArgs: [usuario['id']],
        );
      }

      _mensaje('Estado del usuario actualizado.');

      await _cargarDatos();
    } catch (error) {
      _mensaje('No se pudo cambiar el estado: $error');
    }
  }

  Future<void> _eliminarUsuario(Map<String, dynamic> usuario) async {
    final confirmar = await _confirmar(
      titulo: 'Eliminar usuario',
      mensaje:
          'Se eliminará la cuenta de ${usuario['nombre']} y todos sus datos relacionados. ¿Deseas continuar?',
      textoConfirmar: 'Eliminar',
    );

    if (!confirmar) return;

    try {
      final db = await _db;

      await db.delete('usuarios', where: 'id = ?', whereArgs: [usuario['id']]);

      _mensaje('Usuario eliminado correctamente.');

      await _cargarDatos();
    } catch (error) {
      _mensaje('No se pudo eliminar el usuario: $error');
    }
  }

  Future<void> _eliminarPublicacion(Map<String, dynamic> publicacion) async {
    final confirmar = await _confirmar(
      titulo: 'Eliminar publicación',
      mensaje:
          '¿Deseas eliminar "${publicacion['titulo']}"? También se eliminarán sus imágenes, favoritos, conversaciones y demás datos relacionados.',
      textoConfirmar: 'Eliminar',
    );

    if (!confirmar) return;

    try {
      final db = await _db;

      await db.delete(
        'publicaciones',
        where: 'id = ?',
        whereArgs: [publicacion['id']],
      );

      _mensaje('Publicación eliminada.');

      await _cargarDatos();
    } catch (error) {
      _mensaje('No se pudo eliminar la publicación: $error');
    }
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
              onPressed: () {
                Navigator.pop(dialogContext);
              },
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

    if (resultado == null || resultado.trim().isEmpty) {
      return;
    }

    try {
      final db = await _db;

      await db.insert('categorias', {
        'nombre': resultado.trim(),
        'activa': 1,
      }, conflictAlgorithm: ConflictAlgorithm.abort);

      _mensaje('Categoría agregada.');

      await _cargarDatos();
    } catch (_) {
      _mensaje(
        'No se pudo agregar. Comprueba que no exista otra categoría con el mismo nombre.',
      );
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
              onPressed: () {
                Navigator.pop(dialogContext);
              },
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

    if (resultado == null || resultado.trim().isEmpty) {
      return;
    }

    try {
      final db = await _db;
      final nuevoNombre = resultado.trim();

      await db.transaction((transaction) async {
        await transaction.update(
          'categorias',
          {'nombre': nuevoNombre},
          where: 'id = ?',
          whereArgs: [categoria['id']],
        );

        await transaction.update(
          'publicaciones',
          {'categoria': nuevoNombre},
          where: 'categoria = ?',
          whereArgs: [categoria['nombre']],
        );
      });

      _mensaje('Categoría actualizada.');

      await _cargarDatos();
    } catch (error) {
      _mensaje('No se pudo actualizar la categoría: $error');
    }
  }

  Future<void> _cambiarEstadoCategoria(Map<String, dynamic> categoria) async {
    final activa = categoria['activa'] == 1;

    final confirmar = await _confirmar(
      titulo: activa ? 'Desactivar categoría' : 'Activar categoría',
      mensaje: '¿Deseas cambiar el estado de esta categoría?',
    );

    if (!confirmar) return;

    try {
      final db = await _db;

      await db.update(
        'categorias',
        {'activa': activa ? 0 : 1},
        where: 'id = ?',
        whereArgs: [categoria['id']],
      );

      _mensaje('Estado de categoría actualizado.');

      await _cargarDatos();
    } catch (error) {
      _mensaje('No se pudo cambiar el estado: $error');
    }
  }

  Future<void> _eliminarCategoria(Map<String, dynamic> categoria) async {
    try {
      final db = await _db;

      final publicaciones = await db.query(
        'publicaciones',
        columns: ['id'],
        where: 'categoria = ?',
        whereArgs: [categoria['nombre']],
        limit: 1,
      );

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

      await db.delete(
        'categorias',
        where: 'id = ?',
        whereArgs: [categoria['id']],
      );

      _mensaje('Categoría eliminada.');

      await _cargarDatos();
    } catch (error) {
      _mensaje('No se pudo eliminar la categoría: $error');
    }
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
}
