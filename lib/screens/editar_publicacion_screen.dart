import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/sesion.dart';
import '../services/imagen_service.dart';
import '../services/publicacion_service.dart';
import '../widgets/estilo_app.dart';
import 'seleccionar_ubicacion_screen.dart';

class EditarPublicacionScreen extends StatefulWidget {
  final Map<String, dynamic> publicacion;

  const EditarPublicacionScreen({super.key, required this.publicacion});

  @override
  State<EditarPublicacionScreen> createState() =>
      _EditarPublicacionScreenState();
}

class _EditarPublicacionScreenState extends State<EditarPublicacionScreen> {
  final _formKey = GlobalKey<FormState>();
  final ImagePicker _selectorImagenes = ImagePicker();

  late final TextEditingController _titulo;
  late final TextEditingController _marca;
  late final TextEditingController _modelo;
  late final TextEditingController _anio;
  late final TextEditingController _talla;
  late final TextEditingController _descripcion;
  late final TextEditingController _numeroSerie;
  late final TextEditingController _caracteristicas;
  late final TextEditingController _precio;
  late final TextEditingController _colonia;
  late final TextEditingController _municipio;

  late String _categoria;
  late String _modalidad;
  late String _estadoProducto;

  late bool _aceptaOfertas;
  late bool _ofreceComprobante;

  bool _guardando = false;
  bool _zonaActualizada = false;
  bool _cargandoImagenes = true;

  // Rutas de las imágenes que ya están guardadas en Storage.
  List<String> _imagenesExistentes = [];

  // Rutas locales de las imágenes nuevas.
  final List<String> _imagenesNuevas = [];

  static const int _maximoImagenes = 5;

  static const List<String> _categorias = [
    'Autos',
    'Motocicletas',
    'Bicicletas',
    'Electrónica',
    'Muebles',
    'Ropa',
    'Otros productos',
  ];

  static const List<String> _modalidades = [
    'Vender',
    'Donar',
    'Intercambiar',
    'Subastar',
  ];

  static const List<String> _estadosProducto = [
    'Buen estado',
    'Como nueva',
    'Para reparar',
  ];

  int get _totalImagenes => _imagenesExistentes.length + _imagenesNuevas.length;

  @override
  void initState() {
    super.initState();

    final publicacion = widget.publicacion;

    _titulo = TextEditingController(text: _texto(publicacion['titulo']));

    _marca = TextEditingController(text: _texto(publicacion['marca']));

    _modelo = TextEditingController(text: _texto(publicacion['modelo']));

    _anio = TextEditingController(text: _texto(publicacion['anio']));

    _talla = TextEditingController(text: _texto(publicacion['talla']));

    _descripcion = TextEditingController(
      text: _texto(publicacion['descripcion']),
    );

    _numeroSerie = TextEditingController(
      text: _texto(publicacion['numero_serie']),
    );

    _caracteristicas = TextEditingController(
      text: _texto(publicacion['caracteristicas']),
    );

    _precio = TextEditingController(text: _texto(publicacion['precio']));

    _colonia = TextEditingController(text: _texto(publicacion['colonia']));

    _municipio = TextEditingController(text: _texto(publicacion['municipio']));

    _categoria = _categoriaValida(_texto(publicacion['categoria']));

    _modalidad = _valorValido(_texto(publicacion['modalidad']), _modalidades);

    _estadoProducto = _valorValido(
      _texto(publicacion['estado_producto']),
      _estadosProducto,
    );

    _aceptaOfertas =
        publicacion['acepta_ofertas'] == 1 ||
        publicacion['acepta_ofertas'] == true;

    _ofreceComprobante =
        publicacion['ofrece_comprobante'] == 1 ||
        publicacion['ofrece_comprobante'] == true;

    if (!_categoriaPermiteComprobante) {
      _ofreceComprobante = false;
    }

    _cargarImagenes();
  }

  // ---------------------------------------------------------
  // UTILIDADES
  // ---------------------------------------------------------

  String _texto(Object? valor) {
    if (valor == null) return '';
    return valor.toString();
  }

  String _valorValido(String valor, List<String> opciones) {
    return opciones.contains(valor) ? valor : opciones.first;
  }

  String _categoriaValida(String valor) {
    final normalizada = _normalizar(valor);

    if (normalizada == 'autos' ||
        normalizada == 'automoviles' ||
        normalizada == 'automovil') {
      return 'Autos';
    }

    if (normalizada == 'motocicleta' ||
        normalizada == 'motocicletas' ||
        normalizada == 'motos') {
      return 'Motocicletas';
    }

    if (normalizada == 'bicicleta' || normalizada == 'bicicletas') {
      return 'Bicicletas';
    }

    if (normalizada == 'electronica' || normalizada == 'electronicas') {
      return 'Electrónica';
    }

    if (normalizada == 'mueble' || normalizada == 'muebles') {
      return 'Muebles';
    }

    if (normalizada == 'ropa') {
      return 'Ropa';
    }

    return 'Otros productos';
  }

  String _normalizar(String texto) {
    return texto
        .trim()
        .toLowerCase()
        .replaceAll('á', 'a')
        .replaceAll('é', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ü', 'u');
  }

  bool get _categoriaPermiteComprobante {
    final categoria = _normalizar(_categoria);

    return categoria == 'autos' ||
        categoria == 'automoviles' ||
        categoria == 'motocicletas' ||
        categoria == 'electronica' ||
        categoria == 'electronicas' ||
        categoria == 'bicicleta' ||
        categoria == 'bicicletas';
  }

  bool get _requierePrecio {
    return _modalidad == 'Vender' || _modalidad == 'Subastar';
  }

  // ---------------------------------------------------------
  // FOTOGRAFÍAS
  // ---------------------------------------------------------

  Future<void> _cargarImagenes() async {
    try {
      final id = (widget.publicacion['id'] as num?)?.toInt();

      if (id == null) {
        throw Exception('No se identificó la publicación.');
      }

      final imagenes = await PublicacionService.instance
          .obtenerImagenesPublicacion(id);

      if (!mounted) return;

      setState(() {
        _imagenesExistentes = imagenes;
      });
    } catch (error) {
      if (mounted) {
        _mostrarMensaje(
          'No se pudieron cargar las fotografías: '
          '${error.toString().replaceFirst('Exception: ', '')}',
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _cargandoImagenes = false;
        });
      }
    }
  }

  Future<void> _agregarImagenes() async {
    if (_guardando || _cargandoImagenes) return;

    final disponibles = _maximoImagenes - _totalImagenes;

    if (disponibles <= 0) {
      _mostrarMensaje('Ya tienes el máximo de cinco fotografías.');
      return;
    }

    try {
      final seleccionadas = await _selectorImagenes.pickMultiImage(
        imageQuality: 85,
        maxWidth: 1600,
      );

      if (!mounted || seleccionadas.isEmpty) return;

      final nuevas = seleccionadas.take(disponibles).toList();

      setState(() {
        _imagenesNuevas.addAll(nuevas.map((imagen) => imagen.path));
      });

      if (seleccionadas.length > disponibles) {
        _mostrarMensaje(
          'Solo se agregaron $disponibles fotografías '
          'porque el límite es de cinco.',
        );
      }
    } catch (error) {
      _mostrarMensaje('No se pudieron seleccionar las fotografías.');
    }
  }

  void _quitarImagenExistente(String ruta) {
    if (_guardando) return;

    setState(() {
      _imagenesExistentes.remove(ruta);
    });
  }

  void _quitarImagenNueva(String ruta) {
    if (_guardando) return;

    setState(() {
      _imagenesNuevas.remove(ruta);
    });
  }

  Widget _seccionImagenes() {
    return _seccion(
      numero: '01',
      titulo: 'Fotografías del objeto',
      descripcion:
          'Administra las imágenes de tu publicación. '
          'Puedes conservar, agregar o quitar fotografías.',
      icono: Icons.photo_library_outlined,
      contenido: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Tus fotografías',
              style: TextStyle(
                color: DaleColores.carbon,
                fontWeight: FontWeight.w600,
                fontSize: 13,
                fontFamily: 'Roboto',
              ),
            ),
            Text(
              '$_totalImagenes/$_maximoImagenes',
              style: const TextStyle(
                color: DaleColores.verdeBosque,
                fontWeight: FontWeight.bold,
                fontSize: 13,
                fontFamily: 'Roboto',
              ),
            ),
          ],
        ),
        if (_cargandoImagenes)
          const Padding(
            padding: EdgeInsets.all(20),
            child: Center(
              child: CircularProgressIndicator(color: DaleColores.verdeBosque),
            ),
          )
        else if (_totalImagenes == 0)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFFF5F8F1),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: DaleColores.borde),
            ),
            child: const Column(
              children: [
                Icon(
                  Icons.add_photo_alternate_outlined,
                  size: 35,
                  color: DaleColores.verdeBosque,
                ),
                SizedBox(height: 8),
                Text(
                  'Todavía no hay fotografías.',
                  style: TextStyle(
                    color: DaleColores.grisMusgo,
                    fontSize: 12,
                    fontFamily: 'Roboto',
                  ),
                ),
              ],
            ),
          )
        else
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              ..._imagenesExistentes.map(
                (ruta) => _tarjetaImagen(
                  imagen: Image.network(
                    ImagenService.instance.obtenerUrlPublica(ruta),
                    fit: BoxFit.cover,
                    errorBuilder: (_, error, stackTrace) {
                      return const Icon(
                        Icons.broken_image_outlined,
                        color: DaleColores.grisMusgo,
                        size: 30,
                      );
                    },
                  ),
                  onEliminar: () {
                    _quitarImagenExistente(ruta);
                  },
                ),
              ),
              ..._imagenesNuevas.map(
                (ruta) => _tarjetaImagen(
                  imagen: Image.file(
                    File(ruta),
                    fit: BoxFit.cover,
                    errorBuilder: (_, error, stackTrace) {
                      return const Icon(
                        Icons.broken_image_outlined,
                        color: DaleColores.grisMusgo,
                        size: 30,
                      );
                    },
                  ),
                  onEliminar: () {
                    _quitarImagenNueva(ruta);
                  },
                ),
              ),
            ],
          ),
        OutlinedButton.icon(
          onPressed:
              _totalImagenes >= _maximoImagenes ||
                  _cargandoImagenes ||
                  _guardando
              ? null
              : _agregarImagenes,
          icon: const Icon(Icons.add_photo_alternate_outlined),
          label: const Text('Agregar fotografías'),
          style: OutlinedButton.styleFrom(
            foregroundColor: DaleColores.verdeBosque,
            side: const BorderSide(color: DaleColores.verdeBosque),
            minimumSize: const Size.fromHeight(48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
        const Text(
          'Formatos permitidos: JPG, JPEG, PNG y WEBP. '
          'Máximo 5 MB por fotografía.',
          style: TextStyle(
            color: DaleColores.grisMusgo,
            fontSize: 10,
            height: 1.4,
            fontFamily: 'Roboto',
          ),
        ),
      ],
    );
  }

  Widget _tarjetaImagen({
    required Widget imagen,
    required VoidCallback onEliminar,
  }) {
    return SizedBox(
      width: 95,
      height: 95,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(13),
            child: Container(color: const Color(0xFFF1F4EF), child: imagen),
          ),
          if (!_guardando)
            Positioned(
              top: 4,
              right: 4,
              child: Material(
                color: Colors.black.withValues(alpha: 0.65),
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: onEliminar,
                  child: const Padding(
                    padding: EdgeInsets.all(5),
                    child: Icon(
                      Icons.close_rounded,
                      color: Colors.white,
                      size: 17,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------
  // UBICACIÓN
  // ---------------------------------------------------------

  Future<void> _seleccionarZona() async {
    final resultado = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const SeleccionarUbicacionScreen()),
    );

    if (!mounted || resultado == null || resultado.trim().isEmpty) {
      return;
    }

    setState(() {
      _colonia.text = resultado.trim();
      _zonaActualizada = true;
    });

    _mostrarMensaje('La nueva zona se seleccionó correctamente.');
  }

  void _borrarZona() {
    setState(() {
      _colonia.clear();
      _zonaActualizada = true;
    });
  }

  // ---------------------------------------------------------
  // GUARDAR CAMBIOS
  // ---------------------------------------------------------

  Future<void> _guardar() async {
    if (_guardando) return;

    if (_cargandoImagenes) {
      _mostrarMensaje('Espera a que terminen de cargar las fotografías.');
      return;
    }

    final formularioValido = _formKey.currentState?.validate() ?? false;

    if (!formularioValido) return;

    final usuarioId = Sesion.usuarioId;

    final publicacionId = (widget.publicacion['id'] as num?)?.toInt();

    if (usuarioId == null || usuarioId.isEmpty) {
      _mostrarMensaje('Debes iniciar sesión para editar la publicación.');
      return;
    }

    if (publicacionId == null) {
      _mostrarMensaje('No se pudo identificar la publicación.');
      return;
    }

    if (_totalImagenes == 0) {
      _mostrarMensaje('La publicación debe tener por lo menos una fotografía.');
      return;
    }

    if (_totalImagenes > _maximoImagenes) {
      _mostrarMensaje('Solo puedes conservar cinco fotografías.');
      return;
    }

    double precio = 0;

    if (_requierePrecio) {
      precio = double.tryParse(_precio.text.trim().replaceAll(',', '.')) ?? 0;

      if (precio <= 0) {
        _mostrarMensaje('Ingresa un precio válido mayor que cero.');
        return;
      }
    }

    setState(() {
      _guardando = true;
    });

    try {
      final filasActualizadas = await PublicacionService.instance
          .actualizarPublicacion(
            publicacionId: publicacionId,
            usuarioId: usuarioId,
            categoria: _categoria,
            modalidad: _modalidad,
            titulo: _titulo.text.trim(),
            marca: _marca.text.trim(),
            modelo: _modelo.text.trim(),
            anio: int.tryParse(_anio.text.trim()),
            talla: _talla.text.trim(),
            estadoProducto: _estadoProducto,
            descripcion: _descripcion.text.trim(),
            numeroSerie: _numeroSerie.text.trim(),
            caracteristicas: _caracteristicas.text.trim(),
            aceptaOfertas: _requierePrecio && _aceptaOfertas,
            precio: precio,
            colonia: _colonia.text.trim(),
            municipio: _municipio.text.trim(),
            latitud: (widget.publicacion['latitud'] as num?)?.toDouble(),
            longitud: (widget.publicacion['longitud'] as num?)?.toDouble(),
            referencia: widget.publicacion['referencia']?.toString(),
            ofreceComprobante:
                _categoriaPermiteComprobante && _ofreceComprobante,

            // Fotografías que se conservarán.
            rutasImagenesExistentes: List<String>.from(_imagenesExistentes),

            // Fotografías nuevas que se subirán.
            rutasImagenesTemporales: List<String>.from(_imagenesNuevas),
          );

      if (!mounted) return;

      if (filasActualizadas == 0) {
        throw Exception('La publicación no existe o no te pertenece.');
      }

      _mostrarMensaje('Publicación actualizada correctamente.');

      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;

      _mostrarMensaje(error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) {
        setState(() {
          _guardando = false;
        });
      }
    }
  }

  // ---------------------------------------------------------
  // MENSAJES Y DECORACIÓN
  // ---------------------------------------------------------

  void _mostrarMensaje(String mensaje) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensaje), behavior: SnackBarBehavior.floating),
    );
  }

  InputDecoration _decoracion(
    String etiqueta,
    IconData icono, {
    String? ayuda,
  }) {
    return InputDecoration(
      labelText: etiqueta,
      hintText: ayuda,
      prefixIcon: Icon(icono, color: DaleColores.verdeBosque, size: 21),
      filled: true,
      fillColor: const Color(0xFFF9FAF7),
      contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 16),
      labelStyle: const TextStyle(
        color: DaleColores.grisMusgo,
        fontFamily: 'Roboto',
      ),
      hintStyle: const TextStyle(
        color: Color(0xFF9AA39B),
        fontSize: 13,
        fontFamily: 'Roboto',
      ),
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
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: Colors.redAccent),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1.5),
      ),
    );
  }

  // ---------------------------------------------------------
  // DISPOSE
  // ---------------------------------------------------------

  @override
  void dispose() {
    _titulo.dispose();
    _marca.dispose();
    _modelo.dispose();
    _anio.dispose();
    _talla.dispose();
    _descripcion.dispose();
    _numeroSerie.dispose();
    _caracteristicas.dispose();
    _precio.dispose();
    _colonia.dispose();
    _municipio.dispose();

    super.dispose();
  }

  // ---------------------------------------------------------
  // INTERFAZ PRINCIPAL
  // ---------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DaleColores.crema,
      appBar: AppBar(
        backgroundColor: DaleColores.crema,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: DaleColores.carbon),
        title: const Text(
          'Editar publicación',
          style: TextStyle(
            color: DaleColores.carbon,
            fontWeight: FontWeight.bold,
            fontFamily: 'Roboto',
          ),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 30),
          children: [
            _encabezado(),
            const SizedBox(height: 24),

            _seccionImagenes(),
            const SizedBox(height: 18),

            _seccionInformacion(),
            const SizedBox(height: 18),

            _seccionPrecio(),
            const SizedBox(height: 18),

            _seccionUbicacion(),
            const SizedBox(height: 24),

            SizedBox(
              height: 54,
              child: ElevatedButton.icon(
                onPressed: _guardando ? null : _guardar,
                icon: _guardando
                    ? const SizedBox(
                        width: 19,
                        height: 19,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.save_rounded),
                label: Text(
                  _guardando ? 'Guardando cambios...' : 'Guardar cambios',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    fontFamily: 'Roboto',
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: DaleColores.verdeBosque,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: DaleColores.grisMusgo,
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 12),

            const Center(
              child: Text(
                'Cada objeto merece una segunda oportunidad 🌱',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: DaleColores.grisMusgo,
                  fontSize: 11,
                  fontFamily: 'Roboto',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------
  // INFORMACIÓN DEL OBJETO
  // ---------------------------------------------------------

  Widget _seccionInformacion() {
    return _seccion(
      numero: '02',
      titulo: 'Información del objeto',
      descripcion: 'Actualiza los datos principales de tu publicación.',
      icono: Icons.inventory_2_outlined,
      contenido: [
        _selector(
          etiqueta: 'Categoría',
          valor: _categoria,
          opciones: _categorias,
          icono: Icons.category_outlined,
          onChanged: (valor) {
            if (valor == null) return;

            setState(() {
              _categoria = valor;

              if (!_categoriaPermiteComprobante) {
                _ofreceComprobante = false;
              }
            });
          },
        ),
        _selector(
          etiqueta: 'Estado del producto',
          valor: _estadoProducto,
          opciones: _estadosProducto,
          icono: Icons.verified_outlined,
          onChanged: (valor) {
            if (valor == null) return;

            setState(() {
              _estadoProducto = valor;
            });
          },
        ),
        _campo(
          etiqueta: 'Título',
          controller: _titulo,
          icono: Icons.title_rounded,
          obligatorio: true,
          ayuda: 'Ej. Bicicleta de montaña rodada 26',
        ),
        _campo(
          etiqueta: 'Marca',
          controller: _marca,
          icono: Icons.sell_outlined,
        ),
        _campo(
          etiqueta: 'Modelo',
          controller: _modelo,
          icono: Icons.widgets_outlined,
        ),
        _filaDos(
          _campo(
            etiqueta: 'Año',
            controller: _anio,
            icono: Icons.calendar_today_outlined,
            numero: true,
          ),
          _campo(
            etiqueta: 'Talla',
            controller: _talla,
            icono: Icons.straighten_outlined,
          ),
        ),
        _campo(
          etiqueta: 'Descripción',
          controller: _descripcion,
          icono: Icons.description_outlined,
          obligatorio: true,
          lineas: 4,
          ayuda: 'Describe las condiciones de tu objeto...',
        ),
        _campo(
          etiqueta: 'Número de serie',
          controller: _numeroSerie,
          icono: Icons.qr_code_rounded,
        ),
        if (_categoriaPermiteComprobante) _selectorComprobante(),
        _campo(
          etiqueta: 'Características adicionales',
          controller: _caracteristicas,
          icono: Icons.tune_rounded,
          lineas: 3,
        ),
      ],
    );
  }

  Widget _selectorComprobante() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF5F8F1),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: DaleColores.borde),
      ),
      child: SwitchListTile.adaptive(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        activeThumbColor: DaleColores.verdeBosque,
        secondary: const Icon(
          Icons.description_outlined,
          color: DaleColores.verdeBosque,
        ),
        title: const Text(
          'Tengo comprobante del producto',
          style: TextStyle(
            color: DaleColores.carbon,
            fontWeight: FontWeight.w600,
            fontFamily: 'Roboto',
          ),
        ),
        subtitle: const Text(
          'Indica si puedes mostrar factura, recibo o documento '
          'de procedencia mediante el chat.',
          style: TextStyle(
            color: DaleColores.grisMusgo,
            fontSize: 11,
            height: 1.4,
            fontFamily: 'Roboto',
          ),
        ),
        value: _ofreceComprobante,
        onChanged: (valor) {
          setState(() {
            _ofreceComprobante = valor;
          });
        },
      ),
    );
  }

  // ---------------------------------------------------------
  // PRECIO Y MODALIDAD
  // ---------------------------------------------------------

  Widget _seccionPrecio() {
    return _seccion(
      numero: '03',
      titulo: 'Precio y modalidad',
      descripcion: 'Define cómo quieres compartir tu objeto.',
      icono: Icons.handshake_outlined,
      contenido: [
        _selector(
          etiqueta: 'Modalidad',
          valor: _modalidad,
          opciones: _modalidades,
          icono: Icons.swap_horiz_rounded,
          onChanged: (valor) {
            if (valor == null) return;

            setState(() {
              _modalidad = valor;

              if (!_requierePrecio) {
                _aceptaOfertas = false;
              }
            });
          },
        ),
        if (_requierePrecio) ...[
          _campo(
            etiqueta: 'Precio',
            controller: _precio,
            icono: Icons.attach_money_rounded,
            numero: true,
            obligatorio: true,
            ayuda: '0.00',
          ),
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFFF5F8F1),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: DaleColores.borde),
            ),
            child: SwitchListTile.adaptive(
              contentPadding: const EdgeInsets.symmetric(horizontal: 14),
              activeThumbColor: DaleColores.verdeBosque,
              secondary: const Icon(
                Icons.forum_outlined,
                color: DaleColores.verdeBosque,
              ),
              title: const Text(
                'Aceptar ofertas',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: DaleColores.carbon,
                  fontFamily: 'Roboto',
                ),
              ),
              subtitle: const Text(
                'Permite recibir propuestas de otras personas.',
                style: TextStyle(
                  fontSize: 11,
                  color: DaleColores.grisMusgo,
                  fontFamily: 'Roboto',
                ),
              ),
              value: _aceptaOfertas,
              onChanged: (valor) {
                setState(() {
                  _aceptaOfertas = valor;
                });
              },
            ),
          ),
        ] else
          _avisoModalidad(),
      ],
    );
  }

  // ---------------------------------------------------------
  // UBICACIÓN
  // ---------------------------------------------------------

  Widget _seccionUbicacion() {
    return _seccion(
      numero: '04',
      titulo: 'Ubicación',
      descripcion: 'Mantén actualizada la zona donde se encuentra tu objeto.',
      icono: Icons.location_on_outlined,
      contenido: [
        _tarjetaUbicacion(),
        TextFormField(
          controller: _colonia,
          textCapitalization: TextCapitalization.words,
          onChanged: (_) {
            setState(() {
              _zonaActualizada = true;
            });
          },
          decoration:
              _decoracion(
                'Colonia o zona cercana',
                Icons.location_city_outlined,
                ayuda: 'Ej. Centro, San Juan, Las Américas',
              ).copyWith(
                suffixIcon: _colonia.text.isNotEmpty
                    ? IconButton(
                        tooltip: 'Borrar zona',
                        onPressed: _borrarZona,
                        icon: const Icon(
                          Icons.close_rounded,
                          color: DaleColores.grisMusgo,
                        ),
                      )
                    : null,
              ),
        ),
        OutlinedButton.icon(
          onPressed: _seleccionarZona,
          icon: const Icon(Icons.map_outlined),
          label: const Text('Actualizar zona desde el mapa'),
          style: OutlinedButton.styleFrom(
            foregroundColor: DaleColores.verdeBosque,
            side: const BorderSide(color: DaleColores.verdeBosque),
            minimumSize: const Size.fromHeight(48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
        _campo(
          etiqueta: 'Municipio',
          controller: _municipio,
          icono: Icons.location_city_rounded,
          obligatorio: true,
          ayuda: 'Ej. Dolores Hidalgo',
        ),
        const Text(
          'Por privacidad, solamente se guarda la colonia o zona '
          'y el municipio. No se muestran direcciones exactas.',
          style: TextStyle(
            color: DaleColores.grisMusgo,
            fontSize: 11,
            height: 1.4,
            fontFamily: 'Roboto',
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------
  // COMPONENTES VISUALES
  // ---------------------------------------------------------

  Widget _encabezado() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [DaleColores.verdeBosque, DaleColores.verdeClaro],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: DaleColores.verdeBosque.withValues(alpha: 0.17),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Stack(
        children: [
          const Positioned.fill(child: DecoracionOrganica()),
          const Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Dale una vuelta más',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Roboto',
                      ),
                    ),
                    SizedBox(height: 7),
                    Text(
                      'Mantén actualizada la información '
                      'de tu publicación.',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        height: 1.5,
                        fontFamily: 'Roboto',
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 10),
              LogoDaleVuelta(size: 62),
            ],
          ),
        ],
      ),
    );
  }

  Widget _seccion({
    required String numero,
    required String titulo,
    required String descripcion,
    required IconData icono,
    required List<Widget> contenido,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: DaleColores.borde),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 43,
                height: 43,
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF1E5),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icono, color: DaleColores.verdeBosque, size: 23),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titulo,
                      style: const TextStyle(
                        color: DaleColores.carbon,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Roboto',
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      descripcion,
                      style: const TextStyle(
                        color: DaleColores.grisMusgo,
                        fontSize: 11,
                        height: 1.3,
                        fontFamily: 'Roboto',
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                numero,
                style: const TextStyle(
                  color: DaleColores.verdeClaro,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Roboto',
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          ...contenido.map(
            (elemento) => Padding(
              padding: const EdgeInsets.only(bottom: 13),
              child: elemento,
            ),
          ),
        ],
      ),
    );
  }

  Widget _campo({
    required String etiqueta,
    required TextEditingController controller,
    required IconData icono,
    bool obligatorio = false,
    bool numero = false,
    int lineas = 1,
    String? ayuda,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: lineas,
      textCapitalization: lineas > 1
          ? TextCapitalization.sentences
          : TextCapitalization.words,
      keyboardType: numero
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.text,
      validator: obligatorio
          ? (valor) {
              if (valor == null || valor.trim().isEmpty) {
                return 'Este campo es obligatorio.';
              }

              if (etiqueta == 'Precio') {
                final cantidad = double.tryParse(
                  valor.trim().replaceAll(',', '.'),
                );

                if (cantidad == null || cantidad <= 0) {
                  return 'Ingresa un precio válido.';
                }
              }

              return null;
            }
          : null,
      decoration: _decoracion(etiqueta, icono, ayuda: ayuda),
    );
  }

  Widget _filaDos(Widget primero, Widget segundo) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: primero),
        const SizedBox(width: 10),
        Expanded(child: segundo),
      ],
    );
  }

  Widget _selector({
    required String etiqueta,
    required String valor,
    required List<String> opciones,
    required ValueChanged<String?> onChanged,
    required IconData icono,
  }) {
    return DropdownButtonFormField<String>(
      initialValue: valor,
      isExpanded: true,
      items: opciones.map((opcion) {
        return DropdownMenuItem<String>(
          value: opcion,
          child: Text(
            opcion,
            style: const TextStyle(
              color: DaleColores.carbon,
              fontSize: 14,
              fontFamily: 'Roboto',
            ),
          ),
        );
      }).toList(),
      onChanged: onChanged,
      decoration: _decoracion(etiqueta, icono),
      dropdownColor: Colors.white,
      borderRadius: BorderRadius.circular(14),
    );
  }

  Widget _tarjetaUbicacion() {
    final tieneZona = _colonia.text.trim().isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F6ED),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFDCE8D5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(
              Icons.location_on_rounded,
              color: DaleColores.verdeBosque,
              size: 23,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tieneZona ? _colonia.text : 'Sin zona indicada',
                  style: const TextStyle(
                    color: DaleColores.carbon,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    fontFamily: 'Roboto',
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  tieneZona
                      ? _zonaActualizada
                            ? 'La zona tiene cambios pendientes de guardar.'
                            : 'Esta es la zona registrada actualmente.'
                      : 'Puedes agregar una colonia o zona cercana.',
                  style: const TextStyle(
                    color: DaleColores.grisMusgo,
                    fontSize: 11,
                    height: 1.4,
                    fontFamily: 'Roboto',
                  ),
                ),
              ],
            ),
          ),
          if (tieneZona)
            const Icon(
              Icons.check_circle_rounded,
              color: DaleColores.verdeBosque,
              size: 20,
            ),
        ],
      ),
    );
  }

  Widget _avisoModalidad() {
    final mensaje = _modalidad == 'Donar'
        ? 'Tu objeto estará disponible sin costo '
              'para quien lo necesite.'
        : 'Los detalles se acordarán directamente '
              'mediante el chat.';

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F6ED),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFDCE8D5)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.volunteer_activism_rounded,
            color: DaleColores.verdeBosque,
            size: 25,
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Text(
              mensaje,
              style: const TextStyle(
                color: DaleColores.grisMusgo,
                fontSize: 12,
                height: 1.4,
                fontFamily: 'Roboto',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
