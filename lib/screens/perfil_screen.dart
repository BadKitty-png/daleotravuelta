import 'package:flutter/material.dart';

import '../models/sesion.dart';
import '../services/publicacion_service.dart';
import '../services/usuario_service.dart';
import '../services/calificacion_service.dart';
import '../widgets/estilo_app.dart';
import 'editar_publicacion_screen.dart';
import 'favoritos_screen.dart';
import 'login_screen.dart';
import 'mis_compras_screen.dart';

import '../services/imagen_service.dart';

class PerfilScreen extends StatefulWidget {
  const PerfilScreen({super.key});

  @override
  State<PerfilScreen> createState() => _PerfilScreenState();
}

class _PerfilScreenState extends State<PerfilScreen> {
  List<Map<String, dynamic>> _publicaciones = [];

  int _totalPublicaciones = 0;
  int _ecoPuntos = 0;
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _cargarPerfil();
  }

  Future<void> _cargarPerfil() async {
    if (mounted) {
      setState(() => _cargando = true);
    }

    try {
      final usuarioId = Sesion.usuarioId;

      if (usuarioId == null || usuarioId.isEmpty) {
        throw Exception('No hay un usuario activo.');
      }

      final usuario = await UsuarioService.instance.obtenerSesion();

      if (usuario == null) {
        throw Exception('No se encontró el usuario activo.');
      }

      final publicaciones = await PublicacionService.instance
          .obtenerMisPublicaciones(usuarioId: usuarioId);

      final ecoPuntos = await CalificacionService.instance.obtenerEcoPuntos(
        usuarioId: usuarioId,
      );

      if (!mounted) return;

      setState(() {
        Sesion.usuarioId = usuario['id']?.toString();
        Sesion.nombre = usuario['nombre']?.toString() ?? '';
        Sesion.correo = usuario['correo']?.toString() ?? '';
        Sesion.municipio = usuario['municipio']?.toString() ?? '';

        final rol = usuario['rol']?.toString() ?? 'usuario';

        Sesion.rol = RolUsuario.values.firstWhere(
          (valor) => valor.name == rol,
          orElse: () => RolUsuario.usuario,
        );

        _publicaciones = publicaciones;
        _totalPublicaciones = publicaciones.length;
        _ecoPuntos = ecoPuntos;
        _cargando = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() => _cargando = false);

      _mostrarMensaje(error.toString().replaceFirst('Exception: ', ''));
    }
  }

  String get _iniciales {
    final partes = Sesion.nombre
        .trim()
        .split(RegExp(r'\s+'))
        .where((parte) => parte.isNotEmpty)
        .toList();

    if (partes.isEmpty) return 'U';

    if (partes.length == 1) {
      return partes.first.substring(0, 1).toUpperCase();
    }

    return '${partes.first[0]}${partes.last[0]}'.toUpperCase();
  }

  Future<void> _mostrarPublicaciones() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (bottomSheetContext) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.76,
          decoration: const BoxDecoration(
            color: DaleColores.crema,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 12),
                Container(
                  width: 42,
                  height: 5,
                  decoration: BoxDecoration(
                    color: DaleColores.borde,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 22, 22, 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Mis publicaciones',
                              style: TextStyle(
                                color: DaleColores.carbon,
                                fontSize: 21,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '$_totalPublicaciones objetos compartidos',
                              style: const TextStyle(
                                color: DaleColores.grisMusgo,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      CircleAvatar(
                        backgroundColor: DaleColores.verdeLima.withValues(
                          alpha: 0.35,
                        ),
                        child: const Icon(
                          Icons.inventory_2_outlined,
                          color: DaleColores.verdeBosque,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: _publicaciones.isEmpty
                      ? _sinPublicaciones()
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
                          itemCount: _publicaciones.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            return _tarjetaPublicacion(_publicaciones[index]);
                          },
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _sinPublicaciones() {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.inventory_2_outlined,
            size: 55,
            color: DaleColores.verdeClaro,
          ),
          SizedBox(height: 12),
          Text(
            'Todavía no tienes publicaciones',
            style: TextStyle(
              color: DaleColores.carbon,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 5),
          Text(
            'Cuando compartas un objeto aparecerá aquí.',
            style: TextStyle(color: DaleColores.grisMusgo, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _tarjetaPublicacion(Map<String, dynamic> publicacion) {
    final precio = (publicacion['precio'] as num?)?.toDouble() ?? 0;

    final estado = publicacion['estado_publicacion']?.toString() ?? 'activa';

    final titulo = publicacion['titulo']?.toString() ?? 'Sin título';

    final categoria = publicacion['categoria']?.toString() ?? 'Sin categoría';

    final municipio = publicacion['municipio']?.toString() ?? '';

    final comprador = publicacion['comprador_nombre']?.toString();

    final tieneCalificacion =
        publicacion['tiene_calificacion'] == 1 ||
        publicacion['tiene_calificacion'] == true;

    final ofreceComprobante =
        publicacion['ofrece_comprobante'] == 1 ||
        publicacion['ofrece_comprobante'] == true;

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: DaleColores.borde),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _imagenPublicacion(publicacion),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: DaleColores.carbon,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '$categoria · $municipio',
                  style: const TextStyle(
                    color: DaleColores.grisMusgo,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  precio <= 0 ? 'Gratis' : '\$${precio.toStringAsFixed(2)}',
                  style: const TextStyle(
                    color: DaleColores.verdeBosque,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 7),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _colorEstado(estado).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _textoEstado(estado),
                    style: TextStyle(
                      color: _colorEstado(estado),
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (estado == 'vendida' &&
                    comprador != null &&
                    comprador.isNotEmpty) ...[
                  const SizedBox(height: 7),
                  Row(
                    children: [
                      const Icon(
                        Icons.person_outline,
                        size: 14,
                        color: DaleColores.verdeBosque,
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          'Comprador: $comprador',
                          style: const TextStyle(
                            color: DaleColores.grisMusgo,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                if (tieneCalificacion) ...[
                  const SizedBox(height: 7),
                  const Row(
                    children: [
                      Icon(
                        Icons.eco_rounded,
                        size: 15,
                        color: DaleColores.ambar,
                      ),
                      SizedBox(width: 5),
                      Text(
                        'Producto calificado',
                        style: TextStyle(
                          color: DaleColores.ambar,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
                if (ofreceComprobante) ...[
                  const SizedBox(height: 7),
                  const Row(
                    children: [
                      Icon(
                        Icons.description_outlined,
                        size: 14,
                        color: DaleColores.verdeBosque,
                      ),
                      SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          'Comprobante disponible por chat',
                          style: TextStyle(
                            color: DaleColores.verdeBosque,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            tooltip: 'Editar publicación',
            onPressed: () {
              _editarPublicacion(publicacion);
            },
            icon: const Icon(
              Icons.edit_outlined,
              color: DaleColores.verdeBosque,
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'Cambiar estado',
            icon: const Icon(
              Icons.more_vert_rounded,
              color: DaleColores.carbon,
            ),
            onSelected: (nuevoEstado) {
              _cambiarEstadoPublicacion(publicacion, nuevoEstado);
            },
            itemBuilder: (_) {
              return _opcionesEstado(
                estado,
                tieneCalificacion: tieneCalificacion,
              );
            },
          ),
        ],
      ),
    );
  }

  String _textoEstado(String estado) {
    switch (estado) {
      case 'pausada':
        return 'Pausada';
      case 'inactiva':
        return 'Inactiva';
      case 'vendida':
        return 'Vendida';
      case 'activa':
      default:
        return 'Activa';
    }
  }

  Color _colorEstado(String estado) {
    switch (estado) {
      case 'activa':
        return DaleColores.verdeBosque;
      case 'pausada':
        return DaleColores.ambar;
      case 'vendida':
        return DaleColores.verdeClaro;
      case 'inactiva':
      default:
        return DaleColores.grisMusgo;
    }
  }

  List<PopupMenuEntry<String>> _opcionesEstado(
    String estadoActual, {
    required bool tieneCalificacion,
  }) {
    final opciones = <PopupMenuEntry<String>>[];

    if (estadoActual != 'activa' && !tieneCalificacion) {
      opciones.add(
        const PopupMenuItem<String>(
          value: 'activa',
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              Icons.play_circle_outline,
              color: DaleColores.verdeBosque,
            ),
            title: Text('Activar'),
          ),
        ),
      );
    }

    if (estadoActual != 'pausada' && estadoActual != 'vendida') {
      opciones.add(
        const PopupMenuItem<String>(
          value: 'pausada',
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.pause_circle_outline, color: DaleColores.ambar),
            title: Text('Pausar'),
          ),
        ),
      );
    }

    if (estadoActual != 'inactiva' && estadoActual != 'vendida') {
      opciones.add(
        const PopupMenuItem<String>(
          value: 'inactiva',
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              Icons.visibility_off_outlined,
              color: DaleColores.grisMusgo,
            ),
            title: Text('Desactivar'),
          ),
        ),
      );
    }

    if (estadoActual != 'vendida') {
      opciones.add(
        const PopupMenuItem<String>(
          value: 'vendida',
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.sell_outlined, color: DaleColores.verdeClaro),
            title: Text('Marcar como vendida'),
          ),
        ),
      );
    }

    return opciones;
  }

  Future<void> _cambiarEstadoPublicacion(
    Map<String, dynamic> publicacion,
    String nuevoEstado,
  ) async {
    final usuarioId = Sesion.usuarioId;

    if (usuarioId == null || usuarioId.isEmpty) {
      _mostrarMensaje('No hay una sesión activa.');
      return;
    }

    final publicacionId = (publicacion['id'] as num?)?.toInt();

    if (publicacionId == null) {
      _mostrarMensaje('No se pudo identificar la publicación.');
      return;
    }

    if (mounted && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }

    if (nuevoEstado == 'vendida') {
      await _seleccionarComprador(
        publicacionId: publicacionId,
        vendedorId: usuarioId,
        titulo: publicacion['titulo']?.toString() ?? 'Publicación',
      );
      return;
    }

    if (nuevoEstado == 'inactiva') {
      final confirmar = await _confirmarCambio(
        titulo: 'Desactivar publicación',
        mensaje: '¿Quieres desactivar esta publicación?',
      );

      if (!confirmar) return;
    }

    try {
      await PublicacionService.instance.cambiarEstadoPublicacion(
        publicacionId: publicacionId,
        usuarioId: usuarioId,
        nuevoEstado: nuevoEstado,
      );

      await _cargarPerfil();

      if (!mounted) return;

      _mostrarMensaje('Publicación actualizada: ${_textoEstado(nuevoEstado)}.');
    } catch (error) {
      _mostrarMensaje(error.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> _seleccionarComprador({
    required int publicacionId,
    required String vendedorId,
    required String titulo,
  }) async {
    try {
      final compradores = await PublicacionService.instance
          .obtenerPosiblesCompradores(
            publicacionId: publicacionId,
            vendedorId: vendedorId,
          );

      if (!mounted) return;

      if (compradores.isEmpty) {
        _mostrarMensaje(
          'Ninguna persona ha iniciado una conversación sobre esta publicación. No puedes marcarla como vendida todavía.',
        );
        return;
      }

      final compradorId = await showModalBottomSheet<String>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (bottomSheetContext) {
          return Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.72,
            ),
            decoration: const BoxDecoration(
              color: DaleColores.crema,
              borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
            ),
            child: SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 12),
                  Container(
                    width: 42,
                    height: 5,
                    decoration: BoxDecoration(
                      color: DaleColores.borde,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.person_search_rounded,
                          color: DaleColores.verdeBosque,
                          size: 38,
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Selecciona al comprador',
                          style: TextStyle(
                            color: DaleColores.carbon,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          titulo,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: DaleColores.grisMusgo,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Solamente esta persona podrá calificar la transacción.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: DaleColores.grisMusgo,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                      itemCount: compradores.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final comprador = compradores[index];

                        final id = comprador['id']?.toString();

                        final nombre =
                            comprador['nombre']?.toString() ?? 'Usuario';

                        final correo = comprador['correo']?.toString() ?? '';

                        final municipio =
                            comprador['municipio']?.toString() ?? '';

                        return Material(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: id == null
                                ? null
                                : () {
                                    Navigator.pop(bottomSheetContext, id);
                                  },
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    backgroundColor: DaleColores.verdeLima
                                        .withValues(alpha: 0.35),
                                    child: const Icon(
                                      Icons.person_rounded,
                                      color: DaleColores.verdeBosque,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          nombre,
                                          style: const TextStyle(
                                            color: DaleColores.carbon,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        if (correo.isNotEmpty)
                                          Text(
                                            correo,
                                            style: const TextStyle(
                                              color: DaleColores.grisMusgo,
                                              fontSize: 11,
                                            ),
                                          ),
                                        if (municipio.isNotEmpty)
                                          Text(
                                            municipio,
                                            style: const TextStyle(
                                              color: DaleColores.grisMusgo,
                                              fontSize: 11,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  const Icon(
                                    Icons.chevron_right_rounded,
                                    color: DaleColores.verdeBosque,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );

      if (compradorId == null || !mounted) {
        return;
      }

      final comprador = compradores.firstWhere(
        (elemento) => elemento['id']?.toString() == compradorId,
      );

      final nombreComprador = comprador['nombre']?.toString() ?? 'el comprador';

      final confirmar = await _confirmarCambio(
        titulo: 'Confirmar venta',
        mensaje:
            '¿Confirmas que "$titulo" fue vendido o entregado a $nombreComprador?\n\nDespués, esta persona podrá calificarte con 1 a 5 hojitas.',
      );

      if (!confirmar) return;

      await PublicacionService.instance.marcarComoVendida(
        publicacionId: publicacionId,
        usuarioId: vendedorId,
        compradorId: compradorId,
      );

      await _cargarPerfil();

      if (!mounted) return;

      _mostrarMensaje(
        'Publicación marcada como vendida. $nombreComprador ya puede calificar la transacción.',
      );
    } catch (error) {
      if (!mounted) return;

      _mostrarMensaje(error.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<bool> _confirmarCambio({
    required String titulo,
    required String mensaje,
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
              child: const Text('Confirmar'),
            ),
          ],
        );
      },
    );

    return resultado ?? false;
  }

  Future<void> _editarPublicacion(Map<String, dynamic> publicacion) async {
    Navigator.of(context).pop();

    final actualizada = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => EditarPublicacionScreen(publicacion: publicacion),
      ),
    );

    if (actualizada == true) {
      await _cargarPerfil();

      if (!mounted) return;

      _mostrarMensaje('Publicación actualizada correctamente.');
    }
  }

  Future<void> _cerrarSesion() async {
    final confirmar = await _confirmarCambio(
      titulo: 'Cerrar sesión',
      mensaje: '¿Estás seguro de que deseas salir de tu cuenta?',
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
      _mostrarMensaje('Error al cerrar sesión: $error');
    }
  }

  void _mostrarMensaje(String mensaje) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensaje), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DaleColores.crema,
      body: _cargando
          ? const Center(
              child: CircularProgressIndicator(color: DaleColores.verdeBosque),
            )
          : RefreshIndicator(
              onRefresh: _cargarPerfil,
              color: DaleColores.verdeBosque,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(child: _construirCabecera()),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(18, 22, 18, 30),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        const Text(
                          'Mi actividad',
                          style: TextStyle(
                            color: DaleColores.carbon,
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 13),
                        _construirEstadisticas(),
                        const SizedBox(height: 25),
                        const Text(
                          'Mi cuenta',
                          style: TextStyle(
                            color: DaleColores.carbon,
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 13),
                        _opcion(
                          icono: Icons.inventory_2_outlined,
                          titulo: 'Mis publicaciones',
                          subtitulo:
                              'Consulta y administra los objetos que compartes',
                          onTap: _mostrarPublicaciones,
                        ),
                        const SizedBox(height: 10),
                        _opcion(
                          icono: Icons.shopping_bag_outlined,
                          titulo: 'Mis compras',
                          subtitulo:
                              'Consulta y califica los productos que compraste',
                          onTap: () async {
                            await Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const MisComprasScreen(),
                              ),
                            );

                            if (mounted) {
                              await _cargarPerfil();
                            }
                          },
                        ),
                        const SizedBox(height: 10),
                        _opcion(
                          icono: Icons.eco_outlined,
                          titulo: 'Mis favoritos',
                          subtitulo: 'Objetos que te interesan',
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const FavoritosScreen(),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 25),
                        _construirCerrarSesion(),
                        const SizedBox(height: 15),
                        const Center(
                          child: Text(
                            'Dale la Vuelta · Todo merece otra oportunidad',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: DaleColores.grisMusgo,
                              fontSize: 10,
                            ),
                          ),
                        ),
                      ]),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _construirCabecera() {
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 55, 22, 30),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [DaleColores.verdeBosque, DaleColores.verdeClaro],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
      ),
      child: Stack(
        children: [
          const Positioned.fill(child: DecoracionOrganica()),
          Column(
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Mi perfil',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 23,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _cargarPerfil,
                    icon: const Icon(
                      Icons.refresh_rounded,
                      color: Colors.white,
                    ),
                    tooltip: 'Actualizar perfil',
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: DaleColores.verdeLima, width: 2),
                ),
                child: CircleAvatar(
                  radius: 43,
                  backgroundColor: Colors.white,
                  child: Text(
                    _iniciales,
                    style: const TextStyle(
                      color: DaleColores.verdeBosque,
                      fontSize: 27,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 13),
              Text(
                Sesion.nombre,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                Sesion.correo,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    color: DaleColores.verdeLima,
                    size: 16,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    Sesion.municipio,
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: Colors.white30),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.verified_user_outlined,
                      size: 15,
                      color: DaleColores.verdeLima,
                    ),
                    const SizedBox(width: 7),
                    Text(
                      Sesion.rol.nombre,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _construirEstadisticas() {
    return Row(
      children: [
        Expanded(
          child: _tarjetaEstadistica(
            icono: Icons.recycling_rounded,
            titulo: 'Publicaciones',
            cantidad: '$_totalPublicaciones',
            color: DaleColores.verdeBosque,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _tarjetaEstadistica(
            icono: Icons.eco_rounded,
            titulo: 'Eco-puntos',
            cantidad: '$_ecoPuntos',
            color: DaleColores.ambar,
          ),
        ),
      ],
    );
  }

  Widget _tarjetaEstadistica({
    required IconData icono,
    required String titulo,
    required String cantidad,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: DaleColores.borde),
      ),
      child: Column(
        children: [
          Icon(icono, color: color, size: 27),
          const SizedBox(height: 8),
          Text(
            cantidad,
            style: TextStyle(
              color: color,
              fontSize: 25,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            titulo,
            textAlign: TextAlign.center,
            style: const TextStyle(color: DaleColores.grisMusgo, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _construirCerrarSesion() {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: _cerrarSesion,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.red.shade100),
          ),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: Colors.red.shade50,
                child: Icon(
                  Icons.logout_rounded,
                  color: Colors.red.shade600,
                  size: 20,
                ),
              ),
              const SizedBox(width: 13),
              const Expanded(
                child: Text(
                  'Cerrar sesión',
                  style: TextStyle(
                    color: DaleColores.carbon,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: Colors.red.shade400),
            ],
          ),
        ),
      ),
    );
  }

  Widget _opcion({
    required IconData icono,
    required String titulo,
    required String subtitulo,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: DaleColores.borde),
          ),
          child: Row(
            children: [
              Container(
                width: 45,
                height: 45,
                decoration: BoxDecoration(
                  color: DaleColores.verdeLima.withValues(alpha: 0.32),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icono, color: DaleColores.verdeBosque, size: 22),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titulo,
                      style: const TextStyle(
                        color: DaleColores.carbon,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitulo,
                      style: const TextStyle(
                        color: DaleColores.grisMusgo,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: DaleColores.grisMusgo,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _imagenPublicacion(Map<String, dynamic> publicacion) {
    final imagenes = publicacion['imagenes'];

    String? ruta;

    if (imagenes is List && imagenes.isNotEmpty) {
      ruta = imagenes.first?.toString();
    }

    ruta ??= publicacion['imagen_portada']?.toString();

    if (ruta == null || ruta.isEmpty) {
      return _iconoImagenVacio();
    }

    final url = ImagenService.instance.obtenerUrlPublica(ruta);

    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Image.network(
        url,
        width: 68,
        height: 68,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _iconoImagenVacio(),
        loadingBuilder: (context, child, progreso) {
          if (progreso == null) return child;

          return Container(
            width: 68,
            height: 68,
            color: DaleColores.verdeLima.withValues(alpha: 0.25),
            child: const Center(
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: DaleColores.verdeBosque,
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _iconoImagenVacio() {
    return Container(
      width: 68,
      height: 68,
      decoration: BoxDecoration(
        color: DaleColores.verdeLima.withValues(alpha: 0.30),
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Icon(
        Icons.recycling_rounded,
        color: DaleColores.verdeBosque,
        size: 27,
      ),
    );
  }
}
