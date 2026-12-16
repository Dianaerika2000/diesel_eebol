import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Base de datos local (SQLite). Todo queda en el teléfono; no usa internet.
class BaseDatos {
  BaseDatos._();
  static final BaseDatos instancia = BaseDatos._();

  Database? _db;

  Future<Database> get db async {
    final actual = _db;
    if (actual != null) return actual;
    final ruta = p.join(await getDatabasesPath(), 'diesel_eebol.db');
    final abierta = await openDatabase(
      ruta,
      version: 1,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE lotes (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            codigo TEXT NOT NULL UNIQUE,
            anio INTEGER NOT NULL,
            numero INTEGER NOT NULL,
            litros REAL NOT NULL CHECK (litros > 0),
            fecha_recepcion TEXT NOT NULL,
            recibido_por TEXT NOT NULL,
            observaciones TEXT,
            activo INTEGER NOT NULL DEFAULT 1,
            creado_en TEXT NOT NULL,
            UNIQUE (anio, numero)
          )''');
        await db.execute('''
          CREATE TABLE reportes (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            lote_id INTEGER NOT NULL REFERENCES lotes(id),
            numero INTEGER NOT NULL,
            fecha TEXT NOT NULL,
            nombre TEXT NOT NULL,
            pdf_path TEXT NOT NULL,
            total_litros REAL NOT NULL,
            cantidad INTEGER NOT NULL,
            saldo_cierre REAL NOT NULL,
            creado_en TEXT NOT NULL,
            UNIQUE (lote_id, numero),
            UNIQUE (lote_id, fecha)
          )''');
        await db.execute('''
          CREATE TABLE cargas (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            lote_id INTEGER NOT NULL REFERENCES lotes(id),
            fecha TEXT NOT NULL,
            hora TEXT NOT NULL,
            creado_en TEXT NOT NULL,
            equipo TEXT NOT NULL,
            area TEXT NOT NULL,
            descripcion_otro TEXT,
            litros REAL NOT NULL CHECK (litros > 0),
            foto_path TEXT NOT NULL,
            reporte_id INTEGER REFERENCES reportes(id)
          )''');
        await db.execute(
            'CREATE INDEX idx_cargas_lote_fecha ON cargas(lote_id, fecha)');
        // Bloqueo definitivo a nivel de base de datos: una carga incluida en
        // un reporte cerrado no se puede modificar ni eliminar.
        await db.execute('''
          CREATE TRIGGER cargas_bloqueadas_upd BEFORE UPDATE ON cargas
          WHEN OLD.reporte_id IS NOT NULL
          BEGIN SELECT RAISE(ABORT, 'carga cerrada'); END''');
        await db.execute('''
          CREATE TRIGGER cargas_bloqueadas_del BEFORE DELETE ON cargas
          WHEN OLD.reporte_id IS NOT NULL
          BEGIN SELECT RAISE(ABORT, 'carga cerrada'); END''');
        await db.execute('''
          CREATE TRIGGER reportes_bloqueados_upd BEFORE UPDATE ON reportes
          BEGIN SELECT RAISE(ABORT, 'reporte cerrado'); END''');
        await db.execute('''
          CREATE TRIGGER reportes_bloqueados_del BEFORE DELETE ON reportes
          BEGIN SELECT RAISE(ABORT, 'reporte cerrado'); END''');
      },
    );
    _db = abierta;
    return abierta;
  }
}
