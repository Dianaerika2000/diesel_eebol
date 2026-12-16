import 'package:flutter/material.dart';

/// Paleta azul de la app.
class Colores {
  static const azul = Color(0xFF1F5FAD);
  static const marino = Color(0xFF12345E);
  static const texto = Color(0xFF16202B);
  static const gris = Color(0xFF5A6673);
  static const fondoSuave = Color(0xFFF2F6FB);
  static const barra = Color(0xFFD9E4F2);
  static const borde = Color(0xFFC9D3DE);
  static const linea = Color(0xFFE6EAEF);
  static const error = Color(0xFFB3261E);
}

ThemeData temaApp() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: Colores.azul,
      primary: Colores.azul,
      secondary: Colores.marino,
      surface: Colors.white,
    ),
    scaffoldBackgroundColor: Colors.white,
  );
  final bordeCampo = OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: const BorderSide(color: Colores.borde),
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(
      bodyColor: Colores.texto,
      displayColor: Colores.texto,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: Colores.texto,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: TextStyle(
          fontSize: 20, fontWeight: FontWeight.w700, color: Colores.texto),
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: bordeCampo,
      enabledBorder: bordeCampo,
      focusedBorder: bordeCampo.copyWith(
          borderSide: const BorderSide(color: Colores.azul, width: 2)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: Colores.azul,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(60),
        textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: Colores.azul,
        minimumSize: const Size.fromHeight(56),
        side: const BorderSide(color: Colores.azul, width: 1.5),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: Colores.azul,
        minimumSize: const Size(48, 48),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}

/// Etiqueta de campo (encima del control).
class Etiqueta extends StatelessWidget {
  final String texto;
  final String? extra;
  const Etiqueta(this.texto, {super.key, this.extra});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text.rich(TextSpan(children: [
          TextSpan(
              text: texto,
              style:
                  const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
          if (extra != null)
            TextSpan(
                text: ' $extra',
                style: const TextStyle(fontSize: 14, color: Colores.gris)),
        ])),
      );
}

/// Fila "texto ........ valor" con línea separadora arriba.
class FilaDato extends StatelessWidget {
  final String izquierda;
  final String derecha;
  final bool fuerte;
  final VoidCallback? onTap;
  const FilaDato(this.izquierda, this.derecha,
      {super.key, this.fuerte = false, this.onTap});

  @override
  Widget build(BuildContext context) {
    final estilo = TextStyle(
        fontSize: 15, fontWeight: fuerte ? FontWeight.w700 : FontWeight.w400);
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 46),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: Colores.linea))),
        child: Row(
          children: [
            Expanded(child: Text(izquierda, style: estilo)),
            const SizedBox(width: 12),
            Text(derecha,
                style: estilo.copyWith(
                    fontWeight: fuerte ? FontWeight.w700 : FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

void mostrarMensaje(BuildContext context, String texto, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(texto),
      backgroundColor: error ? Colores.error : Colores.marino,
    ));
}

String mensajeDeError(Object e) {
  final s = e.toString();
  if (s.contains('carga cerrada') || s.contains('reporte cerrado')) {
    return 'Este registro pertenece a un día cerrado y no se puede modificar.';
  }
  return s.replaceFirst('Exception: ', '');
}
