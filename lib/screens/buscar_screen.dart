import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/publicacion_service.dart';
import '../widgets/estado_vacio.dart';
import '../widgets/producto_card.dart';
import '../widgets/estilo_app.dart';
import 'filtros_screen.dart';

class BuscarScreen extends StatefulWidget {
  const BuscarScreen({super.key});

  @override
  State<BuscarScreen> createState() => _BuscarScreenState();
}

class _BuscarScreenState extends State<BuscarScreen> {
  final _supabase = Supabase.instance.client;

  List<String> _categoriasDisponibles = [];
  List<Map<String, dynamic>> _productos = [];

  String _texto = '';
  String _categoria = 'Todo';

  bool _cargando = true;
  bool _cargandoCategorias = true;

  String? _error;
  String? _errorCategorias;

  Map<String, dynamic> _filtrosAplicados = {
    'categorias': <String>[],
    'estados': <String>[],
    'precioMin': 0.0,
    'precioMax': 20000.0,
  };

  @override
  void initState() {
    super.initState();
    _actualizarDatos();
  }

  Future<void> _actualizarDatos() async {
    await Future.wait([_cargarCategorias(), _cargarProductos()]);
  }

  Future<void> _cargarCategorias() async {
    if (mounted) {
      setState(() {
        _cargandoCategorias = true;
        _errorCategorias = null;
      });
    }

    try {
      final resultado = await _supabase
          .from('categorias')
          .select('nombre')
          .eq('activa', true)
          .order('nombre');

      final categorias = resultado
          .map((fila) => fila['nombre'].toString())
          .where((nombre) => nombre.trim().isNotEmpty)
          .toList();

      if (!mounted) return;

      setState(() {
        _categoriasDisponibles = categorias;

        if (_categoria != 'Todo' &&
            !_categoriasDisponibles.contains(_categoria)) {
          _categoria = 'Todo';
        }

        _cargandoCategorias = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _cargandoCategorias = false;
        _errorCategorias = 'No se pudieron cargar las categorías.';
      });

      debugPrint('Error al cargar categorías de Supabase: $e');
    }
  }

  Future<void> _cargarProductos() async {
    if (mounted) {
      setState(() {
        _cargando = true;
        _error = null;
      });
    }

    try {
      final datos = await PublicacionService.instance.obtenerPublicaciones();

      if (!mounted) return;

      setState(() {
        _productos = datos;
        _cargando = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _cargando = false;
        _error = 'No se pudieron cargar las publicaciones.';
      });

      debugPrint('Error al cargar publicaciones: $e');
    }
  }

  Future<void> _abrirFiltros() async {
    final resultado = await Navigator.of(context).push<Map<String, dynamic>>(
      MaterialPageRoute(
        builder: (_) => FiltrosScreen(filtrosActuales: _filtrosAplicados),
      ),
    );

    if (!mounted || resultado == null) return;

    setState(() {
      _filtrosAplicados = resultado;
    });
  }

  bool get _hayFiltrosActivos {
    final categorias = List<String>.from(_filtrosAplicados['categorias'] ?? []);

    final estados = List<String>.from(_filtrosAplicados['estados'] ?? []);

    final precioMin = (_filtrosAplicados['precioMin'] as num?)?.toDouble() ?? 0;

    final precioMax =
        (_filtrosAplicados['precioMax'] as num?)?.toDouble() ?? 20000;

    return categorias.isNotEmpty ||
        estados.isNotEmpty ||
        precioMin > 0 ||
        precioMax < 20000;
  }

  List<Producto> get _resultados {
    final categoriasFiltro = List<String>.from(
      _filtrosAplicados['categorias'] ?? [],
    );

    final estadosFiltro = List<String>.from(_filtrosAplicados['estados'] ?? []);

    final precioMin = (_filtrosAplicados['precioMin'] as num?)?.toDouble() ?? 0;

    final precioMax =
        (_filtrosAplicados['precioMax'] as num?)?.toDouble() ?? 20000;

    final textoBusqueda = _texto.toLowerCase();

    final filtrados = _productos.where((producto) {
      final titulo = (producto['titulo'] ?? '').toString().toLowerCase();
      final descripcion = (producto['descripcion'] ?? '')
          .toString()
          .toLowerCase();

      final categoria = (producto['categoria'] ?? '')
          .toString()
          .trim()
          .toLowerCase();

      final estado = (producto['estado_producto'] ?? '').toString().trim();

      final estadoPublicacion = (producto['estado_publicacion'] ?? '')
          .toString();

      final precio = (producto['precio'] as num?)?.toDouble() ?? 0;

      final coincideTexto =
          textoBusqueda.isEmpty ||
          titulo.contains(textoBusqueda) ||
          descripcion.contains(textoBusqueda);

      final coincideCategoria =
          _categoria == 'Todo' || categoria == _categoria.trim().toLowerCase();

      final coincideCategoriasFiltro =
          categoriasFiltro.isEmpty ||
          categoriasFiltro.any((c) => c.trim().toLowerCase() == categoria);

      final coincideEstado =
          estadosFiltro.isEmpty || estadosFiltro.contains(estado);

      final coincidePrecio = precio >= precioMin && precio <= precioMax;

      return estadoPublicacion == 'activa' &&
          coincideTexto &&
          coincideCategoria &&
          coincideCategoriasFiltro &&
          coincideEstado &&
          coincidePrecio;
    }).toList();

    return filtrados.map(Producto.desdeMapa).toList();
  }

  Widget _construirCategorias() {
    if (_cargandoCategorias) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Center(
          child: CircularProgressIndicator(color: DaleColores.verdeBosque),
        ),
      );
    }

    if (_errorCategorias != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(
          _errorCategorias!,
          style: const TextStyle(
            color: DaleColores.grisMusgo,
            fontFamily: 'Roboto',
          ),
        ),
      );
    }

    final categorias = ['Todo', ..._categoriasDisponibles];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final categoria in categorias)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(categoria),
                selected: _categoria == categoria,
                onSelected: (_) {
                  setState(() {
                    _categoria = categoria;
                  });
                },
                selectedColor: DaleColores.verdeBosque,
                backgroundColor: DaleColores.blanco,
                checkmarkColor: DaleColores.blanco,
                labelStyle: TextStyle(
                  color: _categoria == categoria
                      ? DaleColores.blanco
                      : DaleColores.grisMusgo,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'Roboto',
                ),
                side: BorderSide(
                  color: _categoria == categoria
                      ? DaleColores.verdeBosque
                      : DaleColores.borde,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final resultados = _resultados;

    return Scaffold(
      backgroundColor: DaleColores.crema,
      appBar: AppBar(
        backgroundColor: DaleColores.crema,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Buscar',
          style: TextStyle(
            color: DaleColores.carbon,
            fontWeight: FontWeight.bold,
            fontFamily: 'Roboto',
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: DaleColores.verdeLima.withValues(alpha: 0.35),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.eco_rounded,
                color: DaleColores.verdeBosque,
              ),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _actualizarDatos,
        color: DaleColores.verdeBosque,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [DaleColores.verdeBosque, DaleColores.verdeClaro],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Stack(
                children: [
                  const Positioned.fill(child: DecoracionOrganica()),
                  Row(
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Encuentra algo especial',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 19,
                                fontWeight: FontWeight.bold,
                                fontFamily: 'Roboto',
                              ),
                            ),
                            SizedBox(height: 6),
                            Text(
                              'Dale una nueva vida a los objetos.',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 13,
                                fontFamily: 'Roboto',
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      const LogoDaleVuelta(size: 66),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    onChanged: (valor) {
                      setState(() {
                        _texto = valor.trim();
                      });
                    },
                    style: const TextStyle(
                      color: DaleColores.carbon,
                      fontFamily: 'Roboto',
                    ),
                    decoration: InputDecoration(
                      hintText: '¿Qué estás buscando?',
                      hintStyle: const TextStyle(
                        color: DaleColores.grisMusgo,
                        fontFamily: 'Roboto',
                      ),
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: DaleColores.verdeBosque,
                      ),
                      filled: true,
                      fillColor: DaleColores.blanco,
                      contentPadding: const EdgeInsets.symmetric(vertical: 16),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: const BorderSide(color: DaleColores.borde),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: const BorderSide(color: DaleColores.borde),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: const BorderSide(
                          color: DaleColores.verdeBosque,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      height: 54,
                      width: 54,
                      decoration: BoxDecoration(
                        color: DaleColores.verdeBosque,
                        borderRadius: BorderRadius.circular(15),
                        boxShadow: [
                          BoxShadow(
                            color: DaleColores.verdeBosque.withValues(
                              alpha: 0.20,
                            ),
                            blurRadius: 9,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: IconButton(
                        tooltip: 'Filtros',
                        icon: const Icon(
                          Icons.tune_rounded,
                          color: DaleColores.blanco,
                        ),
                        onPressed: _abrirFiltros,
                      ),
                    ),
                    if (_hayFiltrosActivos)
                      Positioned(
                        top: -4,
                        right: -4,
                        child: Container(
                          width: 13,
                          height: 13,
                          decoration: BoxDecoration(
                            color: DaleColores.verdeLima,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: DaleColores.crema,
                              width: 2,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 22),
            const Text(
              'Explora categorías',
              style: TextStyle(
                color: DaleColores.carbon,
                fontSize: 17,
                fontWeight: FontWeight.bold,
                fontFamily: 'Roboto',
              ),
            ),
            const SizedBox(height: 12),
            _construirCategorias(),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Resultados',
                  style: TextStyle(
                    color: DaleColores.carbon,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Roboto',
                  ),
                ),
                Text(
                  '${resultados.length} encontrados',
                  style: const TextStyle(
                    color: DaleColores.grisMusgo,
                    fontSize: 12,
                    fontFamily: 'Roboto',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (_cargando)
              const Padding(
                padding: EdgeInsets.all(30),
                child: Center(
                  child: CircularProgressIndicator(
                    color: DaleColores.verdeBosque,
                  ),
                ),
              )
            else if (_error != null)
              EstadoVacio(
                mensaje: 'Ocurrió un error',
                detalle: _error!,
                icono: Icons.error_outline,
              )
            else if (resultados.isEmpty)
              const EstadoVacio(
                mensaje: 'No hay elementos',
                detalle: 'Prueba con otra búsqueda o cambia los filtros.',
                icono: Icons.search_off,
              )
            else
              for (final producto in resultados)
                ProductoCard(producto: producto),
          ],
        ),
      ),
    );
  }
}
