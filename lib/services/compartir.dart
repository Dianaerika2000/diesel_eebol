import 'dart:io';

import 'package:open_filex/open_filex.dart';
import 'package:share_plus/share_plus.dart';

import '../models/modelos.dart';

/// Abrir y compartir los PDF ya generados (nunca se generan de nuevo).
class Compartir {
  static Future<String?> verPdf(Reporte r) async {
    if (!await File(r.pdfPath).exists()) {
      return 'No se encontró el archivo PDF en el teléfono.';
    }
    final res = await OpenFilex.open(r.pdfPath, type: 'application/pdf');
    if (res.type != ResultType.done) {
      return 'No hay una aplicación para abrir PDF en el teléfono.';
    }
    return null;
  }

  static Future<String?> compartirPdf(Reporte r) async {
    if (!await File(r.pdfPath).exists()) {
      return 'No se encontró el archivo PDF en el teléfono.';
    }
    await Share.shareXFiles(
      [XFile(r.pdfPath, mimeType: 'application/pdf')],
      text: 'Reporte diario de diésel ${r.nombre}',
    );
    return null;
  }
}
