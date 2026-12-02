import 'package:flutter/material.dart';

import '../database/base_datos.dart';
import '../models/sesion.dart';
import '../services/publicacion_service.dart';
import '../widgets/dashboard_widgets.dart';
import 'buscar_screen.dart';
import 'chats_screen.dart';
import 'main_shell.dart';
import 'publicar_tipo_screen.dart';

/// Panel del usuario conectado a SQLite.
class DashboardUsuarioScreen extends StatefulWidget {
  const DashboardUsuarioScreen({super.key});

  @override
  State<DashboardUsuarioScreen> createState() => _DashboardUsuarioScreenState();
}

class _DashboardUsuarioScreenState extends State<DashboardUsuarioScreen> {
  late Future<List<Map<String, dynamic>>> _publicacionesFuture;

  int _ecoPuntos = 0;
  bool _cargandoEcoPuntos = true;

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  void _cargarDatos() {
    _cargarPublicaciones();
    _cargarEcoPuntos();
  }

  void _cargarPublicaciones() {
    final usuarioId = Sesion.usuarioId;

    if (usuarioId == null) {
      _publicacionesFuture = Future.value([]);
      return;
    }

    _publicacionesFuture = PublicacionService.instance.obtenerMisPublicaciones(
      usuarioId: usuarioId,
    );
  }

  Future<void> _cargarEcoPuntos() async {
    final usuarioId = Sesion.usuarioId;

    if (usuarioId == null) {
      if (!mounted) return;

      setState(() {
        _ecoPuntos = 0;
        _cargandoEcoPuntos = false;
      });

      return;
    }

    try {
      final db = await BaseDatos.instance.database;

      final resultado = await db.query(
        'usuarios',
        columns: ['eco_puntos'],
        where: 'id = ? AND activo = ?',
        whereArgs: [usuarioId, 1],
        limit: 1,
      );

      if (!mounted) return;

      setState(() {
        if (resultado.isEmpty) {
          _ecoPuntos = 0;
        } else {
          _ecoPuntos = (resultado.first['eco_puntos'] as num?)?.toInt() ?? 0;
        }

        _cargandoEcoPuntos = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _ecoPuntos = 0;
        _cargandoEcoPuntos = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No se pudieron cargar los eco-puntos: $error'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _actualizarPanel() async {
    setState(() {
      _cargandoEcoPuntos = true;
      _cargarPublicaciones();
    });

    await Future.wait([_publicacionesFuture, _cargarEcoPuntos()]);

    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _abrirChats() async {
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const ChatsScreen()));

    if (mounted) {
      await _actualizarPanel();
    }
  }

  Future<void> _abrirIntercambios() async {
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const BuscarScreen()));

    if (mounted) {
      await _actualizarPanel();
    }
  }

  Future<void> _mostrarEcoPuntos() async {
    await _cargarEcoPuntos();

    if (!mounted) return;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          icon: const Icon(
            Icons.eco_rounded,
            size: 45,
            color: Color(0xFFD2A91E),
          ),
          title: const Text('Mis eco-puntos', textAlign: TextAlign.center),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$_ecoPuntos',
                style: const TextStyle(
                  color: Color(0xFF3D7050),
                  fontSize: 40,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Cada hojita recibida en una calificación equivale '
                'a un eco-punto.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Entendido'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return DashboardScaffold(
      titulo: 'Mi panel',
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            IconButton(
              tooltip: 'Actualizar panel',
              onPressed: _actualizarPanel,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
        FutureBuilder<List<Map<String, dynamic>>>(
          future: _publicacionesFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              );
            }

            if (snapshot.hasError) {
              return Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text(
                      'No se pudieron cargar tus publicaciones: '
                      '${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: _actualizarPanel,
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Intentar nuevamente'),
                    ),
                  ],
                ),
              );
            }

            final publicaciones = snapshot.data ?? [];
            final totalPublicaciones = publicaciones.length;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                filaStats([
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _mostrarEcoPuntos,
                    child: StatCard(
                      icono: Icons.eco_rounded,
                      valor: _cargandoEcoPuntos ? '...' : '$_ecoPuntos',
                      etiqueta: 'Eco-puntos',
                    ),
                  ),
                  StatCard(
                    icono: Icons.inventory_2_outlined,
                    valor: '$totalPublicaciones',
                    etiqueta: 'Publicaciones',
                  ),
                ]),
                const SizedBox(height: 8),
                filaStats([
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _abrirIntercambios,
                    child: const StatCard(
                      icono: Icons.swap_horiz,
                      valor: '0',
                      etiqueta: 'Intercambios',
                    ),
                  ),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _abrirChats,
                    child: const StatCard(
                      icono: Icons.chat_bubble_outline,
                      valor: 'Ver',
                      etiqueta: 'Chats activos',
                    ),
                  ),
                ]),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const MainShell()),
                    );

                    if (mounted) {
                      await _actualizarPanel();
                    }
                  },
                  icon: const Icon(Icons.explore_outlined),
                  label: const Text('Explorar productos'),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const PublicarTipoScreen(),
                      ),
                    );

                    if (mounted) {
                      await _actualizarPanel();
                    }
                  },
                  icon: const Icon(Icons.add_circle_outline),
                  label: const Text('Publicar un producto'),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Mis publicaciones recientes',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Actualizar',
                      onPressed: _actualizarPanel,
                      icon: const Icon(Icons.refresh_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (publicaciones.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(18),
                      child: Column(
                        children: [
                          Icon(
                            Icons.inventory_2_outlined,
                            size: 40,
                            color: Colors.grey,
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Todavía no tienes publicaciones.',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Cuando publiques un objeto, aparecerá aquí.',
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  for (final publicacion in publicaciones.take(2))
                    _tarjetaPublicacion(publicacion),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _tarjetaPublicacion(Map<String, dynamic> publicacion) {
    final titulo = publicacion['titulo']?.toString() ?? 'Sin título';

    final categoria = publicacion['categoria']?.toString() ?? 'Sin categoría';

    final modalidad = publicacion['modalidad']?.toString() ?? 'Sin modalidad';

    final municipio = publicacion['municipio']?.toString() ?? '';

    final precio = (publicacion['precio'] as num?)?.toDouble() ?? 0;

    final estado = publicacion['estado_publicacion']?.toString() ?? 'activa';

    final precioTexto = modalidad.toLowerCase() == 'vender'
        ? '\$${precio.toStringAsFixed(2)}'
        : modalidad;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: const CircleAvatar(child: Icon(Icons.inventory_2_outlined)),
        title: Text(
          titulo,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text('$categoria • $municipio\n${_textoEstado(estado)}'),
        isThreeLine: true,
        trailing: Text(
          precioTexto,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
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
}
