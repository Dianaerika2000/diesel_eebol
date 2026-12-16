class Lote {
  final int id;
  final String codigo; // REC26-001
  final double litros;
  final String fechaRecepcion; // yyyy-MM-dd
  final String recibidoPor;
  final String observaciones;
  final bool activo;

  Lote({
    required this.id,
    required this.codigo,
    required this.litros,
    required this.fechaRecepcion,
    required this.recibidoPor,
    required this.observaciones,
    required this.activo,
  });

  factory Lote.fromMap(Map<String, Object?> m) => Lote(
        id: m['id'] as int,
        codigo: m['codigo'] as String,
        litros: (m['litros'] as num).toDouble(),
        fechaRecepcion: m['fecha_recepcion'] as String,
        recibidoPor: (m['recibido_por'] as String?) ?? '',
        observaciones: (m['observaciones'] as String?) ?? '',
        activo: (m['activo'] as int) == 1,
      );
}

class Carga {
  final int id;
  final int loteId;
  final String fecha; // yyyy-MM-dd
  final String hora; // HH:mm
  final String equipo;
  final String area;
  final String descripcionOtro;
  final double litros;
  final String fotoPath;
  final int? reporteId;

  Carga({
    required this.id,
    required this.loteId,
    required this.fecha,
    required this.hora,
    required this.equipo,
    required this.area,
    required this.descripcionOtro,
    required this.litros,
    required this.fotoPath,
    required this.reporteId,
  });

  bool get cerrada => reporteId != null;

  /// Nombre que se muestra: los "Otro equipo" llevan su descripción.
  String get nombreVisible =>
      area == 'Otro' ? 'Otro: $descripcionOtro' : equipo;

  factory Carga.fromMap(Map<String, Object?> m) => Carga(
        id: m['id'] as int,
        loteId: m['lote_id'] as int,
        fecha: m['fecha'] as String,
        hora: m['hora'] as String,
        equipo: m['equipo'] as String,
        area: m['area'] as String,
        descripcionOtro: (m['descripcion_otro'] as String?) ?? '',
        litros: (m['litros'] as num).toDouble(),
        fotoPath: m['foto_path'] as String,
        reporteId: m['reporte_id'] as int?,
      );
}

class Reporte {
  final int id;
  final int loteId;
  final int numero;
  final String fecha; // yyyy-MM-dd
  final String nombre; // REC26-001 · RDD-003
  final String pdfPath;
  final double totalLitros;
  final int cantidad;
  final double saldoCierre;

  Reporte({
    required this.id,
    required this.loteId,
    required this.numero,
    required this.fecha,
    required this.nombre,
    required this.pdfPath,
    required this.totalLitros,
    required this.cantidad,
    required this.saldoCierre,
  });

  factory Reporte.fromMap(Map<String, Object?> m) => Reporte(
        id: m['id'] as int,
        loteId: m['lote_id'] as int,
        numero: m['numero'] as int,
        fecha: m['fecha'] as String,
        nombre: m['nombre'] as String,
        pdfPath: m['pdf_path'] as String,
        totalLitros: (m['total_litros'] as num).toDouble(),
        cantidad: m['cantidad'] as int,
        saldoCierre: (m['saldo_cierre'] as num).toDouble(),
      );
}

class ConsumoEquipo {
  final String nombre;
  final double litros;
  ConsumoEquipo(this.nombre, this.litros);
}

class ResumenLote {
  final Lote lote;
  final double entregado;
  ResumenLote(this.lote, this.entregado);
  double get saldo => lote.litros - entregado;
}
