/// Formatos en español (Bolivia), sin depender de paquetes externos.

const _dias = [
  'Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado', 'Domingo'
];

String _dos(int n) => n.toString().padLeft(2, '0');

/// yyyy-MM-dd (formato interno para guardar y ordenar)
String fechaIso(DateTime d) => '${d.year}-${_dos(d.month)}-${_dos(d.day)}';

/// HH:mm
String horaCorta(DateTime d) => '${_dos(d.hour)}:${_dos(d.minute)}';

/// yyyy-MM-dd -> dd-MM-yyyy
String fechaVisible(String iso) {
  final p = iso.split('-');
  if (p.length != 3) return iso;
  return '${p[2]}-${p[1]}-${p[0]}';
}

/// "Miércoles 16-12-2026"
String fechaLarga(DateTime d) =>
    '${_dias[d.weekday - 1]} ${fechaVisible(fechaIso(d))}';

/// 18450 -> "18.450"; 220.5 -> "220,5"
String litros(double v) {
  final negativo = v < 0;
  v = v.abs();
  final redondeado = (v * 100).round() / 100;
  final entero = redondeado.truncate();
  final dec = ((redondeado - entero) * 100).round();
  final s = entero.toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  var out = b.toString();
  if (dec != 0) {
    var d = _dos(dec);
    if (d.endsWith('0')) d = d.substring(0, 1);
    out = '$out,$d';
  }
  return negativo ? '-$out' : out;
}

String litrosL(double v) => '${litros(v)} L';

/// Lee "1.250,5", "1250.5", "1250,5" o "30.000" como número.
double? leerLitros(String texto) {
  var t = texto.trim().replaceAll(' ', '');
  if (t.isEmpty) return null;
  if (t.contains(',')) {
    // coma = decimal; los puntos son miles
    t = t.replaceAll('.', '').replaceAll(',', '.');
  } else if (RegExp(r'^\d{1,3}(\.\d{3})+$').hasMatch(t)) {
    // 30.000 -> miles
    t = t.replaceAll('.', '');
  }
  return double.tryParse(t);
}

String tresDigitos(int n) => n.toString().padLeft(3, '0');
