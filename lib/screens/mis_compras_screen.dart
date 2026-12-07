import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/sesion.dart';
import '../widgets/estilo_app.dart';
import '../widgets/producto_card.dart';
import 'producto_detalle_screen.dart';

class MisComprasScreen extends StatefulWidget {
  const MisComprasScreen({super.key});

  @override
  State<MisComprasScreen> createState() => _MisComprasScreenState();
}

class _MisComprasScreenState extends State<MisComprasScreen> {
  final _supabase = Supabase.instance.client;

  bool _cargando = true;
  String? _error;

  List<Map<String, dynamic>> _compras = [];

  @override
  void initState() {
    super.initState();
    _cargarCompras();
  }

  Future<void> _cargarCompras() async {
    final usuarioId = Sesion.usuarioId;

    if (usuarioId == null || usuarioId.isEmpty) {
      if (!mounted) return;

      setState(() {
        _cargando = false;
        _error = 'Debes iniciar sesión para consultar tus compras.';
      });
      return;
    }

    if (mounted) {
      setState(() {
        _cargando = true;
        _error = null;
      });
    }

    try {
      final resultado = await _supabase
          .from('publicaciones')
          .select()
          .eq('comprador_id', usuarioId)
          .eq('estado_publicacion', 'vendida')
          .order('fecha_creacion', ascending: false);

      final compras = <Map<String, dynamic>>[];

      for (final fila in resultado) {
        final compra = Map<String, dynamic>.from(fila);

        final vendedorId = compra['usuario_id']?.toString();

        // Obtener datos del vendedor.
        if (vendedorId != null && vendedorId.isNotEmpty) {
          final perfil = await _supabase
              .from('perfiles')
              .select('nombre, municipio, eco_puntos')
              .eq('id', vendedorId)
              .maybeSingle();

          if (perfil != null) {
            compra['vendedor_nombre'] = perfil['nombre'];
            compra['vendedor_municipio'] = perfil['municipio'];
            compra['vendedor_ecopuntos'] = perfil['eco_puntos'];
          }
        }

        // Obtener imágenes de la publicación.
        final imagenes = await _supabase
            .from('publicacion_imagenes')
            .select('ruta, posicion')
            .eq('publicacion_id', compra['id'])
            .order('posicion');

        if (imagenes.isNotEmpty) {
          final ruta = imagenes.first['ruta']?.toString();

          if (ruta != null && ruta.isNotEmpty) {
            compra['imagen_portada'] = _obtenerUrlImagen(ruta);
          }
        }

        // Obtener calificación de la compra.
        final calificacion = await _supabase
            .from('calificaciones')
            .select('hojitas, comentario')
            .eq('publicacion_id', compra['id'])
            .maybeSingle();

        compra['tiene_calificacion'] = calificacion != null;
        compra['calificacion_hojitas'] = calificacion?['hojitas'];
        compra['calificacion_comentario'] = calificacion?['comentario'];

        compras.add(compra);
      }

      if (!mounted) return;

      setState(() {
        _compras = compras;
        _cargando = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _cargando = false;
        _error = error.toString().replaceFirst('Exception: ', '');
      });

      debugPrint('Error al cargar compras de Supabase: $error');
    }
  }

  String _obtenerUrlImagen(String ruta) {
    if (ruta.startsWith('http://') || ruta.startsWith('https://')) {
      return ruta;
    }

    return _supabase.storage.from('publicaciones').getPublicUrl(ruta);
  }

  Future<void> _abrirDetalle(Map<String, dynamic> compra) async {
    final producto = Producto.desdeMapa(compra);

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ProductoDetalleScreen(producto: producto),
      ),
    );

    await _cargarCompras();
  }

  String _textoPrecio(Map<String, dynamic> compra) {
    final modalidad = compra['modalidad']?.toString() ?? '';

    if (modalidad.toLowerCase() == 'donar') {
      return 'Gratis';
    }

    final precio = (compra['precio'] as num?)?.toDouble() ?? 0;

    if (precio <= 0) {
      return 'Sin costo';
    }

    return '\$${precio.toStringAsFixed(2)}';
  }

  Widget _imagenCompra(Map<String, dynamic> compra) {
    final ruta = compra['imagen_portada']?.toString();

    if (ruta != null && ruta.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(15),
        child: Image.network(
          ruta,
          width: 88,
          height: 98,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _imagenProvisional(),
        ),
      );
    }

    return _imagenProvisional();
  }

  Widget _imagenProvisional() {
    return Container(
      width: 88,
      height: 98,
      decoration: BoxDecoration(
        color: DaleColores.verdeLima.withValues(alpha: 0.28),
        borderRadius: BorderRadius.circular(15),
      ),
      child: const Icon(
        Icons.recycling_rounded,
        color: DaleColores.verdeBosque,
        size: 37,
      ),
    );
  }

  Widget _tarjetaCompra(Map<String, dynamic> compra) {
    final titulo = compra['titulo']?.toString() ?? 'Sin título';

    final vendedor = compra['vendedor_nombre']?.toString() ?? 'Vendedor';

    final categoria = compra['categoria']?.toString() ?? 'Sin categoría';

    final municipio = compra['municipio']?.toString() ?? '';

    final tieneCalificacion =
        compra['tiene_calificacion'] == true ||
        compra['tiene_calificacion'] == 1;

    final hojitas = (compra['calificacion_hojitas'] as num?)?.toInt() ?? 0;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _abrirDetalle(compra),
        child: Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: DaleColores.borde),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _imagenCompra(compra),
              const SizedBox(width: 13),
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
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '$categoria · $municipio',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: DaleColores.grisMusgo,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      _textoPrecio(compra),
                      style: const TextStyle(
                        color: DaleColores.verdeBosque,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Row(
                      children: [
                        const Icon(
                          Icons.person_outline,
                          size: 15,
                          color: DaleColores.grisMusgo,
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            'Vendedor: $vendedor',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: DaleColores.grisMusgo,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 9),
                    if (tieneCalificacion)
                      Row(
                        children: [
                          ...List.generate(
                            5,
                            (index) => Padding(
                              padding: const EdgeInsets.only(right: 2),
                              child: Icon(
                                index < hojitas
                                    ? Icons.eco_rounded
                                    : Icons.eco_outlined,
                                color: index < hojitas
                                    ? DaleColores.ambar
                                    : DaleColores.borde,
                                size: 18,
                              ),
                            ),
                          ),
                          const SizedBox(width: 5),
                          const Flexible(
                            child: Text(
                              'Calificado',
                              style: TextStyle(
                                color: DaleColores.ambar,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      )
                    else
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: DaleColores.verdeLima.withValues(alpha: 0.25),
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.eco_outlined,
                              color: DaleColores.verdeBosque,
                              size: 15,
                            ),
                            SizedBox(width: 5),
                            Text(
                              'Pendiente de calificar',
                              style: TextStyle(
                                color: DaleColores.verdeBosque,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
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

  Widget _contenido() {
    if (_cargando) {
      return const Center(
        child: CircularProgressIndicator(color: DaleColores.verdeBosque),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                color: DaleColores.ambar,
                size: 50,
              ),
              const SizedBox(height: 12),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: DaleColores.grisMusgo),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: DaleColores.verdeBosque,
                ),
                onPressed: _cargarCompras,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Intentar de nuevo'),
              ),
            ],
          ),
        ),
      );
    }

    if (_compras.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.shopping_bag_outlined,
                size: 60,
                color: DaleColores.verdeClaro,
              ),
              SizedBox(height: 14),
              Text(
                'Todavía no tienes compras',
                style: TextStyle(
                  color: DaleColores.carbon,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 7),
              Text(
                'Cuando un vendedor te seleccione como comprador, el producto aparecerá aquí.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: DaleColores.grisMusgo,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      color: DaleColores.verdeBosque,
      onRefresh: _cargarCompras,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 30),
        itemCount: _compras.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          return _tarjetaCompra(_compras[index]);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DaleColores.crema,
      appBar: AppBar(
        backgroundColor: DaleColores.crema,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        foregroundColor: DaleColores.carbon,
        title: const Text(
          'Mis compras',
          style: TextStyle(
            color: DaleColores.carbon,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Actualizar',
            onPressed: _cargarCompras,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: _contenido(),
    );
  }
}
