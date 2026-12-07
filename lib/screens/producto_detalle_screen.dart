import 'package:flutter/material.dart';

import '../models/sesion.dart';
import '../services/chat_service.dart';
import '../services/calificacion_service.dart';
import '../services/publicacion_service.dart';
import '../services/imagen_service.dart';
import 'chat_detalle_screen.dart';
import '../widgets/producto_card.dart';
import '../widgets/estilo_app.dart';
import '../widgets/boton_favorito.dart';

class ProductoDetalleScreen extends StatelessWidget {
  final Producto producto;

  const ProductoDetalleScreen({super.key, required this.producto});

  Color _colorModalidad() {
    switch (producto.modalidad.toLowerCase()) {
      case 'donar':
        return DaleColores.verdeBosque;
      case 'subastar':
        return DaleColores.ambar;
      case 'intercambiar':
        return const Color(0xFF668A9A);
      default:
        return DaleColores.verdeClaro;
    }
  }

  IconData _iconoProducto() {
    final titulo = producto.titulo.toLowerCase();

    if (titulo.contains('bicicleta')) {
      return Icons.directions_bike_rounded;
    }
    if (titulo.contains('silla') || titulo.contains('mueble')) {
      return Icons.chair_alt_rounded;
    }
    if (titulo.contains('audífonos')) {
      return Icons.headphones_rounded;
    }
    if (titulo.contains('uniforme') || titulo.contains('ropa')) {
      return Icons.checkroom_rounded;
    }

    return Icons.recycling_rounded;
  }

  Future<void> _contactarPorChat(BuildContext context) async {
    if (Sesion.usuarioId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Debes iniciar sesión para contactar al propietario.'),
        ),
      );
      return;
    }

    if (producto.id == null || producto.usuarioId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Esta publicación todavía no está vinculada a un usuario.',
          ),
        ),
      );
      return;
    }

    if (Sesion.usuarioId == producto.usuarioId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Esta es tu publicación. No puedes contactarte contigo mismo.',
          ),
        ),
      );
      return;
    }

    try {
      final chatService = ChatService.instance;

      final conversacionId = await chatService.crearORecuperarConversacion(
        publicacionId: producto.id!,
        vendedorId: producto.usuarioId!,
      );

      final nombre = await chatService.obtenerNombreUsuario(
        producto.usuarioId!,
      );

      if (!context.mounted) return;

      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ChatDetalleScreen(
            conversacionId: conversacionId,
            nombre: nombre,
            inicial: nombre.trim().isNotEmpty
                ? nombre.trim().substring(0, 1).toUpperCase()
                : '?',
            color: DaleColores.verdeLima,
          ),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorModalidad = _colorModalidad();

    return Scaffold(
      backgroundColor: DaleColores.crema,
      appBar: AppBar(
        backgroundColor: DaleColores.crema,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Detalle del producto',
          style: TextStyle(
            color: DaleColores.carbon,
            fontWeight: FontWeight.bold,
            fontFamily: 'Roboto',
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: BotonFavorito(publicacionId: producto.id, size: 42),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          _GaleriaProducto(
            producto: producto,
            iconoProvisional: _iconoProducto(),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: colorModalidad.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Text(
                    producto.modalidad,
                    style: TextStyle(
                      color: colorModalidad,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      fontFamily: 'Roboto',
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  producto.titulo,
                  style: const TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                    color: DaleColores.carbon,
                    fontFamily: 'Roboto',
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  producto.precio,
                  style: const TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                    color: DaleColores.verdeBosque,
                    fontFamily: 'Roboto',
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Descripción',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: DaleColores.carbon,
                    fontFamily: 'Roboto',
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  producto.descripcion,
                  style: const TextStyle(
                    color: DaleColores.grisMusgo,
                    fontSize: 14,
                    height: 1.5,
                    fontFamily: 'Roboto',
                  ),
                ),
                const SizedBox(height: 22),
                const Text(
                  'Información del producto',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: DaleColores.carbon,
                    fontFamily: 'Roboto',
                  ),
                ),
                const SizedBox(height: 10),
                if (producto.ofreceComprobante) ...[
                  _panelComprobante(context),
                  const SizedBox(height: 10),
                ],
                _informacionCard(
                  icono: Icons.person_outline_rounded,
                  titulo: 'Vendedor',
                  detalle: 'Acuerda la operación directamente por chat.',
                  color: DaleColores.ambar,
                ),
                const SizedBox(height: 24),
                _DatosProductoDesplegables(producto: producto),
                const SizedBox(height: 18),
                _PanelCalificacionProducto(publicacionId: producto.id),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: () => _contactarPorChat(context),
                    icon: const Icon(Icons.chat_bubble_outline_rounded),
                    label: const Text(
                      'Contactar por chat',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        fontFamily: 'Roboto',
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: DaleColores.verdeBosque,
                      foregroundColor: Colors.white,
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _panelComprobante(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: DaleColores.verdeLima.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: DaleColores.verdeClaro),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.description_outlined, color: DaleColores.verdeBosque),
              SizedBox(width: 9),
              Expanded(
                child: Text(
                  'Comprobante disponible',
                  style: TextStyle(
                    color: DaleColores.carbon,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'El vendedor indicó que cuenta con factura, recibo o evidencia de propiedad. Solicítala de forma privada antes de acordar la operación.',
            style: TextStyle(
              color: DaleColores.grisMusgo,
              fontSize: 12,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 8),
          const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.info_outline_rounded,
                size: 17,
                color: DaleColores.ambar,
              ),
              SizedBox(width: 7),
              Expanded(
                child: Text(
                  'Dale la Vuelta no ha revisado ni validado este documento.',
                  style: TextStyle(
                    color: DaleColores.grisMusgo,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => _contactarPorChat(context),
            icon: const Icon(Icons.chat_bubble_outline_rounded),
            label: const Text('Solicitar comprobante por chat'),
            style: OutlinedButton.styleFrom(
              foregroundColor: DaleColores.verdeBosque,
              side: const BorderSide(color: DaleColores.verdeBosque),
            ),
          ),
        ],
      ),
    );
  }

  Widget _informacionCard({
    required IconData icono,
    required String titulo,
    required String detalle,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: DaleColores.borde),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icono, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: const TextStyle(
                    color: DaleColores.carbon,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    fontFamily: 'Roboto',
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  detalle,
                  style: const TextStyle(
                    color: DaleColores.grisMusgo,
                    fontSize: 12,
                    fontFamily: 'Roboto',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DatosProductoDesplegables extends StatefulWidget {
  final Producto producto;

  const _DatosProductoDesplegables({required this.producto});

  @override
  State<_DatosProductoDesplegables> createState() =>
      _DatosProductoDesplegablesState();
}

class _DatosProductoDesplegablesState
    extends State<_DatosProductoDesplegables> {
  bool _mostrarDatos = false;

  @override
  Widget build(BuildContext context) {
    final producto = widget.producto;
    final ubicacion = [
      producto.colonia,
      producto.municipio,
    ].whereType<String>().where((v) => v.trim().isNotEmpty).join(', ');

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: DaleColores.borde),
      ),
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => setState(() => _mostrarDatos = !_mostrarDatos),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    color: DaleColores.verdeBosque,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _mostrarDatos
                          ? 'Ocultar todos los datos'
                          : 'Ver todos los datos',
                      style: const TextStyle(
                        color: DaleColores.verdeBosque,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Icon(
                    _mostrarDatos
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: DaleColores.verdeBosque,
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            child: _mostrarDatos
                ? Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(15, 0, 15, 16),
                    decoration: const BoxDecoration(
                      border: Border(top: BorderSide(color: DaleColores.borde)),
                    ),
                    child: Column(
                      children: [
                        _dato('Categoría', producto.categoria),
                        _dato('Modalidad', producto.modalidad),
                        _dato('Marca', producto.marca),
                        _dato('Modelo', producto.modelo),
                        _dato('Año', producto.anio?.toString()),
                        _dato('Talla', producto.talla),
                        _dato('Estado', producto.estadoProducto),
                        _dato('Número de serie', producto.numeroSerie),
                        _dato('Características', producto.caracteristicas),
                        _dato('Ubicación', ubicacion),
                        _dato(
                          'Acepta ofertas',
                          producto.aceptaOfertas ? 'Sí' : 'No',
                        ),
                        _dato('Precio', producto.precio),
                      ],
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  Widget _dato(String etiqueta, String? valor) {
    if (valor == null || valor.trim().isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 118,
            child: Text(
              etiqueta,
              style: const TextStyle(
                color: DaleColores.grisMusgo,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              valor,
              style: const TextStyle(
                color: DaleColores.carbon,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------
// GALERÍA DEL PRODUCTO: IMÁGENES DESDE SUPABASE STORAGE
// ---------------------------------------------------------

class _GaleriaProducto extends StatefulWidget {
  final Producto producto;
  final IconData iconoProvisional;

  const _GaleriaProducto({
    required this.producto,
    required this.iconoProvisional,
  });

  @override
  State<_GaleriaProducto> createState() => _GaleriaProductoState();
}

class _GaleriaProductoState extends State<_GaleriaProducto> {
  late final Future<List<String>> _imagenesFuture;
  int _paginaActual = 0;

  @override
  void initState() {
    super.initState();
    _imagenesFuture = _obtenerImagenes();
  }

  Future<List<String>> _obtenerImagenes() async {
    final rutas = <String>[];

    if (widget.producto.id != null) {
      final imagenes = await PublicacionService.instance
          .obtenerImagenesPublicacion(widget.producto.id!);

      rutas.addAll(imagenes);
    }

    if (rutas.isEmpty) {
      final portada = widget.producto.imagenPortada?.trim();

      if (portada != null && portada.isNotEmpty) {
        rutas.add(portada);
      }
    }

    return rutas.toSet().toList();
  }

  String _obtenerUrl(String ruta) {
    return ImagenService.instance.obtenerUrlPublica(ruta);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<String>>(
      future: _imagenesFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Container(
            height: 250,
            margin: const EdgeInsets.fromLTRB(16, 4, 16, 18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: DaleColores.borde),
            ),
            child: const Center(
              child: CircularProgressIndicator(color: DaleColores.verdeBosque),
            ),
          );
        }

        if (snapshot.hasError) {
          return _construirImagenProvisional();
        }

        final imagenes = snapshot.data ?? [];

        if (imagenes.isEmpty) {
          return _construirImagenProvisional();
        }

        return Container(
          height: 250,
          margin: const EdgeInsets.fromLTRB(16, 4, 16, 18),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: DaleColores.borde),
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: PageView.builder(
                  itemCount: imagenes.length,
                  onPageChanged: (pagina) {
                    setState(() => _paginaActual = pagina);
                  },
                  itemBuilder: (context, index) {
                    final url = _obtenerUrl(imagenes[index]);

                    return Image.network(
                      url,
                      fit: BoxFit.cover,
                      width: double.infinity,
                      loadingBuilder: (context, child, progress) {
                        if (progress == null) return child;

                        return const Center(
                          child: CircularProgressIndicator(
                            color: DaleColores.verdeBosque,
                          ),
                        );
                      },
                      errorBuilder: (_, _, _) => _contenidoProvisional(),
                    );
                  },
                ),
              ),
              if (imagenes.length > 1)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 12,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(imagenes.length, (index) {
                      final seleccionada = index == _paginaActual;

                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: seleccionada ? 18 : 8,
                        height: 8,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        decoration: BoxDecoration(
                          color: seleccionada
                              ? DaleColores.verdeBosque
                              : Colors.white.withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: const [
                            BoxShadow(color: Colors.black26, blurRadius: 3),
                          ],
                        ),
                      );
                    }),
                  ),
                ),
              if (imagenes.length > 1)
                Positioned(
                  top: 12,
                  right: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      '${_paginaActual + 1}/${imagenes.length}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _construirImagenProvisional() {
    return Container(
      height: 250,
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 18),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: DaleColores.borde),
      ),
      child: _contenidoProvisional(),
    );
  }

  Widget _contenidoProvisional() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            DaleColores.verdeLima.withValues(alpha: 0.35),
            DaleColores.verdeLima.withValues(alpha: 0.12),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          const Positioned(
            top: 18,
            right: 20,
            child: Icon(Icons.eco_outlined, size: 65, color: Color(0x553D7050)),
          ),
          const Positioned(
            bottom: 18,
            left: 20,
            child: Icon(
              Icons.autorenew_rounded,
              size: 48,
              color: Color(0x443D7050),
            ),
          ),
          Center(
            child: Icon(
              widget.iconoProvisional,
              size: 100,
              color: DaleColores.verdeBosque,
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------
// CALIFICACIONES Y REPUTACIÓN DEL VENDEDOR
// ---------------------------------------------------------

class _PanelCalificacionProducto extends StatefulWidget {
  final int? publicacionId;

  const _PanelCalificacionProducto({required this.publicacionId});

  @override
  State<_PanelCalificacionProducto> createState() =>
      _PanelCalificacionProductoState();
}

class _PanelCalificacionProductoState
    extends State<_PanelCalificacionProducto> {
  bool _cargando = true;
  bool _puedeCalificar = false;
  Map<String, dynamic>? _publicacion;
  Map<String, dynamic>? _calificacion;
  int _ecoPuntos = 0;
  int _total = 0;
  double _promedio = 0;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    final id = widget.publicacionId;

    if (id == null) {
      if (mounted) setState(() => _cargando = false);
      return;
    }

    try {
      final publicacion = await PublicacionService.instance
          .obtenerPublicacionPorId(publicacionId: id);

      if (publicacion == null) {
        throw Exception('No se encontró la publicación.');
      }

      final vendedorId = publicacion['usuario_id']?.toString();

      final calificacion = await CalificacionService.instance
          .obtenerCalificacionPublicacion(publicacionId: id);

      var resumen = <String, dynamic>{
        'eco_puntos': 0,
        'total_calificaciones': 0,
        'promedio_hojitas': 0.0,
      };

      if (vendedorId != null && vendedorId.isNotEmpty) {
        resumen = await CalificacionService.instance.obtenerResumenVendedor(
          vendedorId: vendedorId,
        );
      }

      var puede = false;
      final usuarioId = Sesion.usuarioId;

      if (usuarioId != null) {
        puede = await CalificacionService.instance.puedeCalificar(
          publicacionId: id,
          usuarioId: usuarioId,
        );
      }

      if (!mounted) return;

      setState(() {
        _publicacion = publicacion;
        _calificacion = calificacion;
        _puedeCalificar = puede;
        _ecoPuntos = (resumen['eco_puntos'] as num?)?.toInt() ?? 0;
        _total = (resumen['total_calificaciones'] as num?)?.toInt() ?? 0;
        _promedio = (resumen['promedio_hojitas'] as num?)?.toDouble() ?? 0;
        _cargando = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => _cargando = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  Future<void> _calificar() async {
    final id = widget.publicacionId;
    final compradorId = Sesion.usuarioId;

    if (id == null || compradorId == null) return;

    final comentario = TextEditingController();
    var hojitas = 0;
    var guardando = false;

    final enviada = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, actualizar) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text(
            'Califica tu experiencia',
            textAlign: TextAlign.center,
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Cada hojita dará un eco-punto al vendedor.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: DaleColores.grisMusgo),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (index) {
                    final valor = index + 1;

                    return IconButton(
                      onPressed: guardando
                          ? null
                          : () => actualizar(() => hojitas = valor),
                      icon: Icon(
                        valor <= hojitas
                            ? Icons.eco_rounded
                            : Icons.eco_outlined,
                        color: valor <= hojitas
                            ? DaleColores.ambar
                            : DaleColores.grisMusgo,
                        size: 32,
                      ),
                    );
                  }),
                ),
                Text(
                  hojitas == 0
                      ? 'Selecciona de 1 a 5 hojitas'
                      : '$hojitas de 5 hojitas',
                  style: const TextStyle(
                    color: DaleColores.grisMusgo,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: comentario,
                  enabled: !guardando,
                  maxLength: 500,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Comentario opcional',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: guardando
                  ? null
                  : () => Navigator.pop(dialogContext, false),
              child: const Text('Cancelar'),
            ),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: DaleColores.verdeBosque,
              ),
              onPressed: guardando
                  ? null
                  : () async {
                      if (hojitas == 0) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Selecciona al menos una hojita.'),
                          ),
                        );
                        return;
                      }

                      actualizar(() => guardando = true);

                      try {
                        await CalificacionService.instance.calificarPublicacion(
                          publicacionId: id,
                          compradorId: compradorId,
                          hojitas: hojitas,
                          comentario: comentario.text,
                        );

                        if (dialogContext.mounted) {
                          Navigator.pop(dialogContext, true);
                        }
                      } catch (e) {
                        if (!dialogContext.mounted) return;

                        actualizar(() => guardando = false);

                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              e.toString().replaceFirst('Exception: ', ''),
                            ),
                          ),
                        );
                      }
                    },
              icon: guardando
                  ? const SizedBox(
                      width: 17,
                      height: 17,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.eco_rounded),
              label: Text(guardando ? 'Guardando...' : 'Enviar'),
            ),
          ],
        ),
      ),
    );

    comentario.dispose();

    if (enviada == true) {
      await _cargar();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Calificación enviada y eco-puntos agregados.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.publicacionId == null || _publicacion == null && !_cargando) {
      return const SizedBox.shrink();
    }

    if (_cargando) {
      return const Center(
        child: CircularProgressIndicator(color: DaleColores.verdeBosque),
      );
    }

    final hojas = (_calificacion?['hojitas'] as num?)?.toInt() ?? 0;
    final comentario = _calificacion?['comentario']?.toString() ?? '';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: DaleColores.borde),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Reputación del vendedor',
            style: TextStyle(
              color: DaleColores.carbon,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.eco_rounded, color: DaleColores.ambar),
              const SizedBox(width: 7),
              Text(
                '$_ecoPuntos eco-puntos',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const Spacer(),
              Text(
                _total == 0
                    ? 'Sin calificaciones'
                    : '${_promedio.toStringAsFixed(1)}/5 ($_total)',
                style: const TextStyle(color: DaleColores.grisMusgo),
              ),
            ],
          ),
          if (_calificacion != null) ...[
            const Divider(height: 26),
            Row(
              children: List.generate(
                5,
                (i) => Icon(
                  i < hojas ? Icons.eco_rounded : Icons.eco_outlined,
                  color: i < hojas ? DaleColores.ambar : DaleColores.borde,
                  size: 24,
                ),
              ),
            ),
            if (comentario.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                comentario,
                style: const TextStyle(color: DaleColores.grisMusgo),
              ),
            ],
          ],
          if (_puedeCalificar) ...[
            const Divider(height: 26),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: DaleColores.verdeBosque,
                ),
                onPressed: _calificar,
                icon: const Icon(Icons.eco_outlined),
                label: const Text('Calificar con hojitas'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
