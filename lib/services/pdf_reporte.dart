import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/modelos.dart';
import '../utils/formato.dart';
import 'servicio_diesel.dart';

const _azul = PdfColor.fromInt(0xFF1F5FAD);
const _marino = PdfColor.fromInt(0xFF12345E);
const _gris = PdfColor.fromInt(0xFF5A6673);
const _linea = PdfColor.fromInt(0xFFD9E1EA);
const _fondo = PdfColor.fromInt(0xFFF2F6FB);

/// Genera el PDF del reporte diario: resumen, tabla de cargas, total por
/// equipo y anexo con las fotos del contador (4 por página).
Future<Uint8List> generarPdfReporte(DatosCierre d) async {
  final normal = pw.Font.ttf(await rootBundle.load('assets/fonts/DejaVuSans.ttf'));
  final negrita =
      pw.Font.ttf(await rootBundle.load('assets/fonts/DejaVuSans-Bold.ttf'));
  final tema = pw.ThemeData.withFont(base: normal, bold: negrita);
  final doc = pw.Document(
    title: d.nombreArchivo,
    author: 'EEBOL – Control de diésel',
    theme: tema,
  );

  final generado = DateTime.now();
  final porEquipo = <String, double>{};
  for (final c in d.cargas) {
    porEquipo[c.nombreVisible] = (porEquipo[c.nombreVisible] ?? 0) + c.litros;
  }
  final equiposOrdenados = porEquipo.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));

  pw.Widget fila(String a, String b, {bool fuerte = false}) => pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 3),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(a,
                style: pw.TextStyle(
                    fontSize: 10,
                    color: fuerte ? PdfColors.black : _gris,
                    fontWeight: fuerte ? pw.FontWeight.bold : null)),
            pw.Text(b,
                style: pw.TextStyle(
                    fontSize: 10,
                    fontWeight: fuerte ? pw.FontWeight.bold : null)),
          ],
        ),
      );

  pw.Widget encabezado(pw.Context ctx) => pw.Container(
        padding: const pw.EdgeInsets.only(bottom: 8),
        margin: const pw.EdgeInsets.only(bottom: 12),
        decoration: const pw.BoxDecoration(
            border: pw.Border(bottom: pw.BorderSide(color: _azul, width: 2))),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text('EEBOL',
                    style: pw.TextStyle(
                        fontSize: 16,
                        fontWeight: pw.FontWeight.bold,
                        color: _marino)),
                pw.Text('Reporte diario de diésel',
                    style: const pw.TextStyle(fontSize: 10, color: _gris)),
              ],
            ),
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text(d.nombre,
                    style: pw.TextStyle(
                        fontSize: 13,
                        fontWeight: pw.FontWeight.bold,
                        color: _azul)),
                pw.Text('Fecha: ${fechaVisible(d.fecha)}',
                    style: const pw.TextStyle(fontSize: 10)),
              ],
            ),
          ],
        ),
      );

  pw.Widget pie(pw.Context ctx) => pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
              'Generado el ${fechaVisible(fechaIso(generado))} a las ${horaCorta(generado)} · Documento definitivo',
              style: const pw.TextStyle(fontSize: 8, color: _gris)),
          pw.Text('Página ${ctx.pageNumber}',
              style: const pw.TextStyle(fontSize: 8, color: _gris)),
        ],
      );

  // ---------------------------------------------------------- Resumen
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.letter,
      margin: const pw.EdgeInsets.all(36),
      header: encabezado,
      footer: pie,
      build: (ctx) => [
        pw.Container(
          padding: const pw.EdgeInsets.all(12),
          decoration: const pw.BoxDecoration(
            color: _fondo,
            borderRadius: pw.BorderRadius.all(pw.Radius.circular(6)),
          ),
          child: pw.Column(children: [
            fila('Lote', d.lote.codigo),
            fila('Litros recibidos en el lote', litrosL(d.lote.litros)),
            fila('Saldo al inicio del día', litrosL(d.saldoInicio)),
            fila('Entregas del día (${d.cargas.length} cargas)',
                '− ${litrosL(d.totalDia)}'),
            pw.Divider(color: _linea, height: 8),
            fila('Saldo del lote al cierre', litrosL(d.saldoCierre),
                fuerte: true),
          ]),
        ),
        pw.SizedBox(height: 16),
        pw.Text('Detalle de cargas',
            style: pw.TextStyle(
                fontSize: 12, fontWeight: pw.FontWeight.bold, color: _marino)),
        pw.SizedBox(height: 6),
        pw.TableHelper.fromTextArray(
          headers: ['N°', 'Hora', 'Equipo', 'Litros'],
          data: [
            for (var i = 0; i < d.cargas.length; i++)
              [
                '${i + 1}',
                d.cargas[i].hora,
                d.cargas[i].nombreVisible,
                litros(d.cargas[i].litros),
              ],
          ],
          headerStyle: pw.TextStyle(
              fontSize: 9, fontWeight: pw.FontWeight.bold, color: PdfColors.white),
          headerDecoration: const pw.BoxDecoration(color: _azul),
          cellStyle: const pw.TextStyle(fontSize: 9),
          cellAlignments: {
            0: pw.Alignment.center,
            1: pw.Alignment.center,
            2: pw.Alignment.centerLeft,
            3: pw.Alignment.centerRight,
          },
          columnWidths: {
            0: const pw.FixedColumnWidth(30),
            1: const pw.FixedColumnWidth(45),
            2: const pw.FlexColumnWidth(),
            3: const pw.FixedColumnWidth(70),
          },
          border: pw.TableBorder.all(color: _linea, width: 0.5),
          oddRowDecoration: const pw.BoxDecoration(color: _fondo),
        ),
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text('Total del día',
                  style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
              pw.Text(litrosL(d.totalDia),
                  style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
            ],
          ),
        ),
        pw.SizedBox(height: 14),
        pw.Text('Total por equipo',
            style: pw.TextStyle(
                fontSize: 12, fontWeight: pw.FontWeight.bold, color: _marino)),
        pw.SizedBox(height: 6),
        pw.TableHelper.fromTextArray(
          headers: ['Equipo', 'Litros'],
          data: [
            for (final e in equiposOrdenados) [e.key, litros(e.value)],
          ],
          headerStyle: pw.TextStyle(
              fontSize: 9, fontWeight: pw.FontWeight.bold, color: PdfColors.white),
          headerDecoration: const pw.BoxDecoration(color: _azul),
          cellStyle: const pw.TextStyle(fontSize: 9),
          cellAlignments: {
            0: pw.Alignment.centerLeft,
            1: pw.Alignment.centerRight,
          },
          columnWidths: {
            0: const pw.FlexColumnWidth(),
            1: const pw.FixedColumnWidth(70),
          },
          border: pw.TableBorder.all(color: _linea, width: 0.5),
        ),
        pw.SizedBox(height: 10),
        pw.Text('Las fotos del contador de cada carga están en el anexo.',
            style: const pw.TextStyle(fontSize: 9, color: _gris)),
      ],
    ),
  );

  // ------------------------------------------------ Anexo fotográfico
  final fotos = <(int, Carga, pw.ImageProvider?)>[];
  for (var i = 0; i < d.cargas.length; i++) {
    final c = d.cargas[i];
    pw.ImageProvider? img;
    try {
      final f = File(c.fotoPath);
      if (await f.exists()) img = pw.MemoryImage(await f.readAsBytes());
    } catch (_) {
      img = null;
    }
    fotos.add((i + 1, c, img));
  }

  pw.Widget celda((int, Carga, pw.ImageProvider?) f) {
    final (n, c, img) = f;
    return pw.Container(
      padding: const pw.EdgeInsets.all(6),
      decoration: pw.BoxDecoration(
          border: pw.Border.all(color: _linea, width: 0.5)),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Expanded(
            child: pw.Center(
              child: img == null
                  ? pw.Text('Foto no disponible',
                      style: const pw.TextStyle(fontSize: 9, color: _gris))
                  : pw.Image(img, fit: pw.BoxFit.contain),
            ),
          ),
          pw.SizedBox(height: 4),
          pw.Text('N° $n · ${c.hora} · ${litrosL(c.litros)}',
              style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
          pw.Text(c.nombreVisible,
              style: const pw.TextStyle(fontSize: 9), maxLines: 2),
        ],
      ),
    );
  }

  for (var i = 0; i < fotos.length; i += 4) {
    final grupo = fotos.sublist(i, i + 4 > fotos.length ? fotos.length : i + 4);
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.letter,
        margin: const pw.EdgeInsets.all(36),
        build: (ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            encabezado(ctx),
            pw.Text('Anexo: fotos del contador',
                style: pw.TextStyle(
                    fontSize: 12,
                    fontWeight: pw.FontWeight.bold,
                    color: _marino)),
            pw.SizedBox(height: 8),
            pw.Expanded(
              child: pw.Column(
                children: [
                  for (var r = 0; r < 2; r++) ...[
                    if (r == 1) pw.SizedBox(height: 10),
                    pw.Expanded(
                      child: pw.Row(
                        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                        children: [
                          for (var k = 0; k < 2; k++) ...[
                            if (k == 1) pw.SizedBox(width: 10),
                            pw.Expanded(
                              child: (r * 2 + k) < grupo.length
                                  ? celda(grupo[r * 2 + k])
                                  : pw.SizedBox(),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            pw.SizedBox(height: 8),
            pie(ctx),
          ],
        ),
      ),
    );
  }

  return doc.save();
}
