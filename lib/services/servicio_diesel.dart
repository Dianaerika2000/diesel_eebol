import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../data/base_datos.dart';
import '../models/equipos.dart';
import '../models/modelos.dart';
import '../utils/formato.dart';
import 'archivos.dart';
import 'pdf_reporte.dart';

/// Error de regla de negocio: el mensaje se muestra tal cual al usuario.
class ReglaException implements Exception {
  final String mensaje;
  ReglaException(this.mensaje);
  @override
  String toString() => mensaje;
}

class DiaPendiente {
  final int loteId;
  final String fecha;
  DiaPendiente(this.loteId, this.fecha);
}

class DatosCierre {
  final Lote lote;
  final String fecha;
  final List<Carga> cargas;
  final int numero;
  final double totalDia;
  final double saldoInicio;
  final double saldoCierre;
  DatosCierre({
    required this.lote,
    required this.fecha,
    required this.cargas,
    required this.numero,
    required this.totalDia,
    required this.saldoInicio,
    required this.saldoCierre,
  });

  String get nombre => '${lote.codigo} · RDD-${tresDigitos(numero)}';
  String get nombreArchivo =>
      '${lote.codigo}_RDD-${tresDigitos(numero)}_${fechaVisible(fecha)}.pdf';
}

/// Toda la lógica de negocio de la app.
class ServicioDiesel {
  ServicioDiesel._();
  static final ServicioDiesel instancia = ServicioDiesel._();

  Future<Database> get _db => BaseDatos.instancia.db;

  // ---------------------------------------------------------------- Lotes

  Future<Lote?> loteActivo() async {
    final db = await _db;
    final r = await db.query('lotes',
        where: 'activo = 1', orderBy: 'id DESC', limit: 1);
    return r.isEmpty ? null : Lote.fromMap(r.first);
  }

  Future<Lote> lotePorId(int id) async {
    final db = await _db;
    final r = await db.query('lotes', where: 'id = ?', whereArgs: [id]);
    return Lote.fromMap(r.first);
  }

  Future<double> _entregado(DatabaseExecutor db, int loteId,
      {String? hastaFecha}) async {
    final r = await db.rawQuery(
      hastaFecha == null
          ? 'SELECT COALESCE(SUM(litros),0) AS t FROM cargas WHERE lote_id = ?'
          : 'SELECT COALESCE(SUM(litros),0) AS t FROM cargas WHERE lote_id = ? AND fecha <= ?',
      hastaFecha == null ? [loteId] : [loteId, hastaFecha],
    );
    return (r.first['t'] as num).toDouble();
  }

  Future<ResumenLote?> resumenLoteActivo() async {
    final lote = await loteActivo();
    if (lote == null) return null;
    final db = await _db;
    return ResumenLote(lote, await _entregado(db, lote.id));
  }

  /// Próximo código de lote, p. ej. REC26-002.
  Future<String> siguienteCodigoLote() async {
    final db = await _db;
    final anio = DateTime.now().year;
    final r = await db.rawQuery(
        'SELECT COALESCE(MAX(numero),0) AS n FROM lotes WHERE anio = ?',
        [anio]);
    final n = (r.first['n'] as int) + 1;
    return 'REC${(anio % 100).toString().padLeft(2, '0')}-${tresDigitos(n)}';
  }

  /// Registra un lote nuevo. El anterior queda cerrado y todo se reinicia.
  Future<Lote> crearLote({
    required double litros,
    required String fechaRecepcion,
    required String recibidoPor,
    required String observaciones,
  }) async {
    if (litros <= 0) throw ReglaException('Los litros deben ser mayores a 0.');
    if (recibidoPor.trim().isEmpty) {
      throw ReglaException('Indica quién recibió el diésel.');
    }
    final pendientes = await diasPendientes();
    if (pendientes.isNotEmpty) {
      throw ReglaException(
          'Antes de registrar un lote nuevo, cierra los días pendientes '
          '(${pendientes.map((d) => fechaVisible(d.fecha)).join(', ')}).');
    }
    final db = await _db;
    final anio = DateTime.now().year;
    late int id;
    await db.transaction((txn) async {
      final r = await txn.rawQuery(
          'SELECT COALESCE(MAX(numero),0) AS n FROM lotes WHERE anio = ?',
          [anio]);
      final numero = (r.first['n'] as int) + 1;
      final codigo =
          'REC${(anio % 100).toString().padLeft(2, '0')}-${tresDigitos(numero)}';
      await txn.update('lotes', {'activo': 0}, where: 'activo = 1');
      id = await txn.insert('lotes', {
        'codigo': codigo,
        'anio': anio,
        'numero': numero,
        'litros': litros,
        'fecha_recepcion': fechaRecepcion,
        'recibido_por': recibidoPor.trim(),
        'observaciones': observaciones.trim(),
        'activo': 1,
        'creado_en': DateTime.now().toIso8601String(),
      });
    });
    return lotePorId(id);
  }

  // --------------------------------------------------------------- Cargas

  Future<bool> _diaCerrado(DatabaseExecutor db, int loteId, String fecha) async {
    final r = await db.query('reportes',
        where: 'lote_id = ? AND fecha = ?', whereArgs: [loteId, fecha]);
    return r.isNotEmpty;
  }

  void _validarCarga(String equipo, String descripcion, double litros) {
    if (equipo.isEmpty) throw ReglaException('Selecciona el equipo.');
    if (equipo == kOtroEquipo && descripcion.trim().isEmpty) {
      throw ReglaException('Describe el equipo.');
    }
    if (litros <= 0) throw ReglaException('Los litros deben ser mayores a 0.');
  }

  /// Registra una carga con fecha y hora del momento.
  Future<void> registrarCarga({
    required String equipo,
    required String descripcionOtro,
    required double litros,
    required String fotoTemporal,
  }) async {
    _validarCarga(equipo, descripcionOtro, litros);
    final lote = await loteActivo();
    if (lote == null) {
      throw ReglaException('Primero registra un lote de diésel.');
    }
    final ahora = DateTime.now();
    final fecha = fechaIso(ahora);
    final db = await _db;
    if (await _diaCerrado(db, lote.id, fecha)) {
      throw ReglaException(
          'El día ${fechaVisible(fecha)} ya fue cerrado. No se pueden agregar cargas.');
    }
    final foto = await Archivos.guardarFoto(fotoTemporal);
    try {
      await db.insert('cargas', {
        'lote_id': lote.id,
        'fecha': fecha,
        'hora': horaCorta(ahora),
        'creado_en': ahora.toIso8601String(),
        'equipo': equipo,
        'area': equipo == kOtroEquipo ? 'Otro' : areaDeEquipo(equipo),
        'descripcion_otro':
            equipo == kOtroEquipo ? descripcionOtro.trim() : null,
        'litros': litros,
        'foto_path': foto,
        'reporte_id': null,
      });
    } catch (e) {
      await Archivos.borrarSiExiste(foto);
      rethrow;
    }
  }

  Future<Carga> cargaPorId(int id) async {
    final db = await _db;
    final r = await db.query('cargas', where: 'id = ?', whereArgs: [id]);
    return Carga.fromMap(r.first);
  }

  /// Corrige una carga de un día todavía abierto. La hora original no cambia.
  Future<void> actualizarCarga({
    required int id,
    required String equipo,
    required String descripcionOtro,
    required double litros,
    String? fotoTemporalNueva,
  }) async {
    _validarCarga(equipo, descripcionOtro, litros);
    final actual = await cargaPorId(id);
    if (actual.cerrada) {
      throw ReglaException('Esta carga pertenece a un día cerrado.');
    }
    String foto = actual.fotoPath;
    if (fotoTemporalNueva != null) {
      foto = await Archivos.guardarFoto(fotoTemporalNueva);
    }
    final db = await _db;
    await db.update(
      'cargas',
      {
        'equipo': equipo,
        'area': equipo == kOtroEquipo ? 'Otro' : areaDeEquipo(equipo),
        'descripcion_otro':
            equipo == kOtroEquipo ? descripcionOtro.trim() : null,
        'litros': litros,
        'foto_path': foto,
      },
      where: 'id = ? AND reporte_id IS NULL',
      whereArgs: [id],
    );
    if (fotoTemporalNueva != null) {
      await Archivos.borrarSiExiste(actual.fotoPath);
    }
  }

  Future<void> eliminarCarga(int id) async {
    final actual = await cargaPorId(id);
    if (actual.cerrada) {
      throw ReglaException('Esta carga pertenece a un día cerrado.');
    }
    final db = await _db;
    await db.delete('cargas',
        where: 'id = ? AND reporte_id IS NULL', whereArgs: [id]);
    await Archivos.borrarSiExiste(actual.fotoPath);
  }

  Future<List<Carga>> cargasDelDia(int loteId, String fecha) async {
    final db = await _db;
    final r = await db.query('cargas',
        where: 'lote_id = ? AND fecha = ?',
        whereArgs: [loteId, fecha],
        orderBy: 'creado_en ASC');
    return r.map(Carga.fromMap).toList();
  }

  /// Cantidad y litros de hoy en el lote activo.
  Future<(int, double)> resumenHoy() async {
    final lote = await loteActivo();
    if (lote == null) return (0, 0.0);
    final db = await _db;
    final r = await db.rawQuery(
        'SELECT COUNT(*) AS c, COALESCE(SUM(litros),0) AS t FROM cargas '
        'WHERE lote_id = ? AND fecha = ?',
        [lote.id, fechaIso(DateTime.now())]);
    return (r.first['c'] as int, (r.first['t'] as num).toDouble());
  }

  Future<List<ConsumoEquipo>> consumoPorEquipo(int loteId) async {
    final db = await _db;
    final r = await db.rawQuery(
        'SELECT equipo, area, descripcion_otro, SUM(litros) AS t FROM cargas '
        'WHERE lote_id = ? GROUP BY equipo, area, descripcion_otro '
        'ORDER BY t DESC',
        [loteId]);
    return r.map((m) {
      final area = m['area'] as String;
      final nombre = area == 'Otro'
          ? 'Otro: ${(m['descripcion_otro'] as String?) ?? ''}'
          : m['equipo'] as String;
      return ConsumoEquipo(nombre, (m['t'] as num).toDouble());
    }).toList();
  }

  // ------------------------------------------------------- Cierre diario

  /// Días con cargas sin cerrar, del más antiguo al más reciente.
  Future<List<DiaPendiente>> diasPendientes() async {
    final db = await _db;
    final r = await db.rawQuery(
        'SELECT DISTINCT lote_id, fecha FROM cargas WHERE reporte_id IS NULL '
        'ORDER BY fecha ASC, lote_id ASC');
    return r
        .map((m) => DiaPendiente(m['lote_id'] as int, m['fecha'] as String))
        .toList();
  }

  Future<int> _siguienteNumero(DatabaseExecutor db, int loteId) async {
    final r = await db.rawQuery(
        'SELECT COALESCE(MAX(numero),0) AS n FROM reportes WHERE lote_id = ?',
        [loteId]);
    return (r.first['n'] as int) + 1;
  }

  Future<DatosCierre> datosCierre(int loteId, String fecha) async {
    final db = await _db;
    final lote = await lotePorId(loteId);
    final cargas = await cargasDelDia(loteId, fecha);
    final total = cargas.fold<double>(0, (s, c) => s + c.litros);
    final hastaHoy = await _entregado(db, loteId, hastaFecha: fecha);
    final saldoCierre = lote.litros - hastaHoy;
    return DatosCierre(
      lote: lote,
      fecha: fecha,
      cargas: cargas,
      numero: await _siguienteNumero(db, loteId),
      totalDia: total,
      saldoInicio: saldoCierre + total,
      saldoCierre: saldoCierre,
    );
  }

  /// Cierre definitivo: genera el PDF y, solo si salió bien, asigna el
  /// número y bloquea las cargas, todo en una sola transacción.
  Future<Reporte> cerrarDia(int loteId, String fecha) async {
    final pendientes = await diasPendientes();
    if (pendientes.isEmpty ||
        pendientes.first.loteId != loteId ||
        pendientes.first.fecha != fecha) {
      throw ReglaException(
          'Solo se puede cerrar el día pendiente más antiguo.');
    }
    final datos = await datosCierre(loteId, fecha);
    if (datos.cargas.isEmpty) {
      throw ReglaException('Este día no tiene cargas.');
    }
    if (datos.cargas.any((c) => c.cerrada)) {
      throw ReglaException('Este día ya fue cerrado.');
    }

    // 1) PDF primero. Si falla, no se toca nada.
    final bytes = await generarPdfReporte(datos);
    final dir = await Archivos.reportes();
    final ruta = p.join(dir.path, datos.nombreArchivo);
    await File(ruta).writeAsBytes(bytes, flush: true);

    // 2) Número + bloqueo, en una sola transacción.
    final db = await _db;
    try {
      late int id;
      await db.transaction((txn) async {
        if (await _diaCerrado(txn, loteId, fecha)) {
          throw ReglaException('Este día ya fue cerrado.');
        }
        final numero = await _siguienteNumero(txn, loteId);
        if (numero != datos.numero) {
          throw ReglaException(
              'La numeración cambió mientras se cerraba. Intenta de nuevo.');
        }
        id = await txn.insert('reportes', {
          'lote_id': loteId,
          'numero': numero,
          'fecha': fecha,
          'nombre': datos.nombre,
          'pdf_path': ruta,
          'total_litros': datos.totalDia,
          'cantidad': datos.cargas.length,
          'saldo_cierre': datos.saldoCierre,
          'creado_en': DateTime.now().toIso8601String(),
        });
        final actualizadas = await txn.update(
          'cargas',
          {'reporte_id': id},
          where: 'lote_id = ? AND fecha = ? AND reporte_id IS NULL',
          whereArgs: [loteId, fecha],
        );
        if (actualizadas != datos.cargas.length) {
          throw ReglaException(
              'Las cargas del día cambiaron mientras se cerraba. Intenta de nuevo.');
        }
      });
      final r = await db.query('reportes', where: 'id = ?', whereArgs: [id]);
      return Reporte.fromMap(r.first);
    } catch (e) {
      await Archivos.borrarSiExiste(ruta);
      rethrow;
    }
  }

  Future<List<Reporte>> reportesDelLote(int loteId) async {
    final db = await _db;
    final r = await db.query('reportes',
        where: 'lote_id = ?', whereArgs: [loteId], orderBy: 'numero DESC');
    return r.map(Reporte.fromMap).toList();
  }
}
