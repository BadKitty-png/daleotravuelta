import 'dart:io';

import 'package:flutter/material.dart';

import '../database/base_datos.dart';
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

    if (usuarioId == null) {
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
      final db = await BaseDatos.instance.database;

      final compras = await db.rawQuery(
        '''
        SELECT
          p.*,
          vendedor.nombre AS vendedor_nombre,
          vendedor.correo AS vendedor_correo,
          vendedor.eco_puntos
            AS vendedor_ecopuntos,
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
            SELECT c.hojitas
            FROM calificaciones c
            WHERE c.publicacion_id = p.id
            LIMIT 1
          ) AS calificacion_hojitas,
          (
            SELECT c.comentario
            FROM calificaciones c
            WHERE c.publicacion_id = p.id
            LIMIT 1
          ) AS calificacion_comentario,
          EXISTS (
            SELECT 1
            FROM calificaciones c
            WHERE c.publicacion_id = p.id
          ) AS tiene_calificacion
        FROM publicaciones p
        INNER JOIN usuarios vendedor
          ON vendedor.id = p.usuario_id
        WHERE p.comprador_id = ?
          AND p.estado_publicacion = 'vendida'
        ORDER BY p.fecha_creacion DESC
        ''',
        [usuarioId],
      );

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
    }
  }

  Future<void> _abrirDetalle(Map<String, dynamic> compra) async {
    final producto = Producto.desdeMapa(compra);

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ProductoDetalleScreen(producto: producto),
      ),
    );

    // Actualizar para saber si ya se calificó.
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
    final ruta = compra['imagen_portada']?.toString().trim();

    if (ruta != null && ruta.isNotEmpty) {
      final archivo = File(ruta);

      if (archivo.existsSync()) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(15),
          child: Image.file(
            archivo,
            width: 88,
            height: 98,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => _imagenProvisional(),
          ),
        );
      }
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
        compra['tiene_calificacion'] == 1 ||
        compra['tiene_calificacion'] == true;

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
