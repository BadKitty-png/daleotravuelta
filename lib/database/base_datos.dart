import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class BaseDatos {
  static final BaseDatos instance = BaseDatos._init();

  static Database? _database;

  BaseDatos._init();

  Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }

    _database = await _initDB('dale_la_vuelta.db');

    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final pathDB = join(dbPath, filePath);

    return openDatabase(
      pathDB,
      version: 11,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _crearTablas,
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('''
            ALTER TABLE publicaciones
            ADD COLUMN caracteristicas TEXT
            ''');

          await db.execute('''
            ALTER TABLE publicaciones
            ADD COLUMN acepta_ofertas
            INTEGER NOT NULL DEFAULT 0
            ''');
        }

        if (oldVersion < 3) {
          await _crearTablasChat(db);
        }

        if (oldVersion < 4) {
          await _crearTablaImagenes(db);
        }

        if (oldVersion < 5) {
          await _crearTablaFavoritos(db);
        }

        if (oldVersion < 6) {
          await db.execute('''
            ALTER TABLE publicaciones
            ADD COLUMN latitud REAL
            ''');

          await db.execute('''
            ALTER TABLE publicaciones
            ADD COLUMN longitud REAL
            ''');

          await db.execute('''
            ALTER TABLE publicaciones
            ADD COLUMN referencia TEXT
            ''');
        }

        // Se mantienen estas columnas para no dañar
        // las bases instaladas anteriormente.
        if (oldVersion < 8) {
          await db.execute('''
            ALTER TABLE publicaciones
            ADD COLUMN nivel_riesgo
            TEXT NOT NULL DEFAULT 'bajo'
            ''');

          await db.execute('''
            ALTER TABLE publicaciones
            ADD COLUMN estado_verificacion
            TEXT NOT NULL DEFAULT 'no_solicitada'
            ''');

          await db.execute('''
            ALTER TABLE publicaciones
            ADD COLUMN motivo_revision TEXT
            ''');

          await db.execute('''
            ALTER TABLE publicaciones
            ADD COLUMN revisado_por INTEGER
            ''');

          await db.execute('''
            ALTER TABLE publicaciones
            ADD COLUMN fecha_revision TEXT
            ''');

          await db.execute('''
            CREATE INDEX IF NOT EXISTS
            idx_publicaciones_verificacion
            ON publicaciones(
              estado_verificacion,
              nivel_riesgo
            )
            ''');
        }

        if (oldVersion < 10) {
          await db.execute('''
            ALTER TABLE publicaciones
            ADD COLUMN ofrece_comprobante
            INTEGER NOT NULL DEFAULT 0
            ''');
        }

        // Versión 11:
        // comprador, calificaciones y eco-puntos.
        if (oldVersion < 11) {
          await db.execute('''
            ALTER TABLE usuarios
            ADD COLUMN eco_puntos
            INTEGER NOT NULL DEFAULT 0
            ''');

          await db.execute('''
            ALTER TABLE publicaciones
            ADD COLUMN comprador_id INTEGER
            REFERENCES usuarios(id)
            ON DELETE SET NULL
            ''');

          await db.execute('''
            CREATE INDEX IF NOT EXISTS
            idx_publicaciones_comprador
            ON publicaciones(comprador_id)
            ''');

          await _crearTablaCalificaciones(db);
          await _crearReglasVenta(db);
        }
      },
    );
  }

  Future<void> _crearTablas(Database db, int version) async {
    await db.execute('''
      CREATE TABLE usuarios (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nombre TEXT NOT NULL,
        correo TEXT NOT NULL UNIQUE,
        password_hash TEXT NOT NULL,
        municipio TEXT NOT NULL,
        rol TEXT NOT NULL DEFAULT 'usuario',
        fecha_creacion TEXT NOT NULL,
        activo INTEGER NOT NULL DEFAULT 1,
        eco_puntos INTEGER NOT NULL DEFAULT 0,

        CHECK (eco_puntos >= 0)
      )
      ''');

    await db.execute('''
      CREATE TABLE publicaciones (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        usuario_id INTEGER NOT NULL,
        comprador_id INTEGER,
        categoria TEXT NOT NULL,
        modalidad TEXT NOT NULL,
        titulo TEXT NOT NULL,
        marca TEXT,
        modelo TEXT,
        anio INTEGER,
        talla TEXT,
        estado_producto TEXT NOT NULL,
        descripcion TEXT NOT NULL,
        numero_serie TEXT,
        caracteristicas TEXT,
        acepta_ofertas
          INTEGER NOT NULL DEFAULT 0,
        precio REAL NOT NULL DEFAULT 0,
        colonia TEXT,
        municipio TEXT NOT NULL,
        latitud REAL,
        longitud REAL,
        referencia TEXT,
        ofrece_comprobante
          INTEGER NOT NULL DEFAULT 0,

        nivel_riesgo
          TEXT NOT NULL DEFAULT 'bajo',
        estado_verificacion
          TEXT NOT NULL DEFAULT 'no_solicitada',
        motivo_revision TEXT,
        revisado_por INTEGER,
        fecha_revision TEXT,

        estado_publicacion
          TEXT NOT NULL DEFAULT 'activa',
        fecha_creacion TEXT NOT NULL,

        FOREIGN KEY (usuario_id)
          REFERENCES usuarios(id)
          ON DELETE CASCADE,

        FOREIGN KEY (comprador_id)
          REFERENCES usuarios(id)
          ON DELETE SET NULL,

        CHECK (
          comprador_id IS NULL
          OR comprador_id != usuario_id
        )
      )
      ''');

    await db.execute('''
      CREATE TABLE categorias (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nombre TEXT NOT NULL UNIQUE,
        activa INTEGER NOT NULL DEFAULT 1
      )
      ''');

    await db.execute('''
      CREATE TABLE sesion (
        id INTEGER PRIMARY KEY
          CHECK (id = 1),
        usuario_id INTEGER NOT NULL,
        fecha_inicio TEXT NOT NULL,

        FOREIGN KEY (usuario_id)
          REFERENCES usuarios(id)
          ON DELETE CASCADE
      )
      ''');

    const categorias = [
      'Bicicletas',
      'Electrónica',
      'Muebles',
      'Ropa',
      'Otros productos',
    ];

    for (final categoria in categorias) {
      await db.insert('categorias', {
        'nombre': categoria,
        'activa': 1,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }

    await db.execute('''
      CREATE INDEX idx_publicaciones_usuario
      ON publicaciones(usuario_id)
      ''');

    await db.execute('''
      CREATE INDEX idx_publicaciones_comprador
      ON publicaciones(comprador_id)
      ''');

    await db.execute('''
      CREATE INDEX idx_publicaciones_categoria
      ON publicaciones(categoria)
      ''');

    await db.execute('''
      CREATE INDEX idx_publicaciones_estado
      ON publicaciones(estado_publicacion)
      ''');

    await db.execute('''
      CREATE INDEX idx_publicaciones_verificacion
      ON publicaciones(
        estado_verificacion,
        nivel_riesgo
      )
      ''');

    await _crearTablasChat(db);
    await _crearTablaImagenes(db);
    await _crearTablaFavoritos(db);
    await _crearTablaCalificaciones(db);
    await _crearReglasVenta(db);
  }

  Future<void> _crearTablasChat(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS conversaciones (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        publicacion_id INTEGER NOT NULL,
        comprador_id INTEGER NOT NULL,
        vendedor_id INTEGER NOT NULL,
        fecha_creacion TEXT NOT NULL,
        ultima_actividad TEXT NOT NULL,

        FOREIGN KEY (publicacion_id)
          REFERENCES publicaciones(id)
          ON DELETE CASCADE,

        FOREIGN KEY (comprador_id)
          REFERENCES usuarios(id)
          ON DELETE CASCADE,

        FOREIGN KEY (vendedor_id)
          REFERENCES usuarios(id)
          ON DELETE CASCADE,

        CHECK (comprador_id != vendedor_id),

        UNIQUE (
          publicacion_id,
          comprador_id,
          vendedor_id
        )
      )
      ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS mensajes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        conversacion_id INTEGER NOT NULL,
        autor_id INTEGER NOT NULL,
        texto TEXT NOT NULL,
        fecha_envio TEXT NOT NULL,
        leido INTEGER NOT NULL DEFAULT 0,

        FOREIGN KEY (conversacion_id)
          REFERENCES conversaciones(id)
          ON DELETE CASCADE,

        FOREIGN KEY (autor_id)
          REFERENCES usuarios(id)
          ON DELETE CASCADE
      )
      ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS
      idx_conversaciones_comprador
      ON conversaciones(comprador_id)
      ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS
      idx_conversaciones_vendedor
      ON conversaciones(vendedor_id)
      ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS
      idx_conversaciones_publicacion
      ON conversaciones(publicacion_id)
      ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS
      idx_mensajes_conversacion
      ON mensajes(
        conversacion_id,
        fecha_envio
      )
      ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS
      idx_mensajes_autor
      ON mensajes(autor_id)
      ''');
  }

  Future<void> _crearTablaImagenes(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS
      publicacion_imagenes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        publicacion_id INTEGER NOT NULL,
        ruta TEXT NOT NULL,
        posicion INTEGER NOT NULL DEFAULT 0,

        FOREIGN KEY (publicacion_id)
          REFERENCES publicaciones(id)
          ON DELETE CASCADE
      )
      ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS
      idx_imagenes_publicacion
      ON publicacion_imagenes(
        publicacion_id,
        posicion
      )
      ''');
  }

  Future<void> _crearTablaFavoritos(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS favoritos (
        usuario_id INTEGER NOT NULL,
        publicacion_id INTEGER NOT NULL,
        fecha_creacion TEXT NOT NULL,

        PRIMARY KEY (
          usuario_id,
          publicacion_id
        ),

        FOREIGN KEY (usuario_id)
          REFERENCES usuarios(id)
          ON DELETE CASCADE,

        FOREIGN KEY (publicacion_id)
          REFERENCES publicaciones(id)
          ON DELETE CASCADE
      )
      ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS
      idx_favoritos_usuario
      ON favoritos(
        usuario_id,
        fecha_creacion
      )
      ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS
      idx_favoritos_publicacion
      ON favoritos(publicacion_id)
      ''');
  }

  Future<void> _crearTablaCalificaciones(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS calificaciones (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        publicacion_id INTEGER NOT NULL UNIQUE,
        comprador_id INTEGER NOT NULL,
        vendedor_id INTEGER NOT NULL,
        hojitas INTEGER NOT NULL,
        comentario TEXT,
        fecha_creacion TEXT NOT NULL,

        FOREIGN KEY (publicacion_id)
          REFERENCES publicaciones(id)
          ON DELETE CASCADE,

        FOREIGN KEY (comprador_id)
          REFERENCES usuarios(id)
          ON DELETE CASCADE,

        FOREIGN KEY (vendedor_id)
          REFERENCES usuarios(id)
          ON DELETE CASCADE,

        CHECK (hojitas BETWEEN 1 AND 5),
        CHECK (comprador_id != vendedor_id)
      )
      ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS
      idx_calificaciones_comprador
      ON calificaciones(comprador_id)
      ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS
      idx_calificaciones_vendedor
      ON calificaciones(vendedor_id)
      ''');

    // Solamente el comprador asignado puede calificar.
    await db.execute('''
      CREATE TRIGGER IF NOT EXISTS
      validar_calificacion_antes_insertar
      BEFORE INSERT ON calificaciones
      BEGIN
        SELECT CASE
          WHEN NOT EXISTS (
            SELECT 1
            FROM publicaciones p
            WHERE p.id = NEW.publicacion_id
              AND p.usuario_id =
                NEW.vendedor_id
              AND p.comprador_id =
                NEW.comprador_id
              AND p.estado_publicacion =
                'vendida'
          )
          THEN RAISE(
            ABORT,
            'Solo el comprador asignado puede calificar esta publicación'
          )
        END;
      END
      ''');

    // Cada hojita suma un eco-punto.
    await db.execute('''
      CREATE TRIGGER IF NOT EXISTS
      sumar_ecopuntos_calificacion
      AFTER INSERT ON calificaciones
      BEGIN
        UPDATE usuarios
        SET eco_puntos =
          eco_puntos + NEW.hojitas
        WHERE id = NEW.vendedor_id;
      END
      ''');

    // Si se elimina una calificación, se descuentan
    // los eco-puntos correspondientes.
    await db.execute('''
      CREATE TRIGGER IF NOT EXISTS
      restar_ecopuntos_calificacion
      AFTER DELETE ON calificaciones
      BEGIN
        UPDATE usuarios
        SET eco_puntos =
          CASE
            WHEN eco_puntos - OLD.hojitas < 0
              THEN 0
            ELSE eco_puntos - OLD.hojitas
          END
        WHERE id = OLD.vendedor_id;
      END
      ''');

    // Las calificaciones son definitivas.
    await db.execute('''
      CREATE TRIGGER IF NOT EXISTS
      impedir_editar_calificacion
      BEFORE UPDATE ON calificaciones
      BEGIN
        SELECT RAISE(
          ABORT,
          'Las calificaciones no pueden modificarse'
        );
      END
      ''');
  }

  Future<void> _crearReglasVenta(Database db) async {
    // Para marcar como vendida una publicación se debe
    // seleccionar a una persona que haya conversado
    // con el vendedor sobre ese producto.
    await db.execute('''
      CREATE TRIGGER IF NOT EXISTS
      validar_comprador_publicacion
      BEFORE UPDATE OF
        estado_publicacion,
        comprador_id
      ON publicaciones
      WHEN NEW.estado_publicacion = 'vendida'
      BEGIN
        SELECT CASE
          WHEN NEW.comprador_id IS NULL
          THEN RAISE(
            ABORT,
            'Debes seleccionar al comprador'
          )
        END;

        SELECT CASE
          WHEN NEW.comprador_id =
            NEW.usuario_id
          THEN RAISE(
            ABORT,
            'El vendedor no puede ser el comprador'
          )
        END;

        SELECT CASE
          WHEN NOT EXISTS (
            SELECT 1
            FROM conversaciones c
            WHERE c.publicacion_id = NEW.id
              AND c.comprador_id =
                NEW.comprador_id
              AND c.vendedor_id =
                NEW.usuario_id
          )
          THEN RAISE(
            ABORT,
            'El comprador debe tener una conversación sobre esta publicación'
          )
        END;
      END
      ''');

    // Si una publicación deja de estar vendida,
    // se elimina la selección del comprador.
    await db.execute('''
      CREATE TRIGGER IF NOT EXISTS
      limpiar_comprador_al_reactivar
      AFTER UPDATE OF estado_publicacion
      ON publicaciones
      WHEN OLD.estado_publicacion = 'vendida'
        AND NEW.estado_publicacion != 'vendida'
      BEGIN
        UPDATE publicaciones
        SET comprador_id = NULL
        WHERE id = NEW.id;
      END
      ''');
  }

  Future<void> cerrar() async {
    final db = await database;

    await db.close();

    _database = null;
  }
}
