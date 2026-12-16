import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Carpetas internas de la app (fotos y PDF). No aparecen en la galería.
class Archivos {
  static Future<Directory> _carpeta(String nombre) async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(base.path, nombre));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  static Future<Directory> fotos() => _carpeta('fotos');
  static Future<Directory> reportes() => _carpeta('reportes');

  /// Copia la foto tomada con la cámara a la carpeta interna de la app.
  static Future<String> guardarFoto(String rutaTemporal) async {
    final dir = await fotos();
    final nombre = 'carga_${DateTime.now().millisecondsSinceEpoch}.jpg';
    final destino = p.join(dir.path, nombre);
    await File(rutaTemporal).copy(destino);
    return destino;
  }

  static Future<void> borrarSiExiste(String ruta) async {
    try {
      final f = File(ruta);
      if (await f.exists()) await f.delete();
    } catch (_) {}
  }
}
