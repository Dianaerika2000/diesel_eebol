import 'dart:ui' show FontVariation;

import 'package:flutter/material.dart';

import '../data/base_datos.dart';
import '../widgets/tema.dart';
import 'pantalla_inicio.dart';

class PantallaSplash extends StatefulWidget {
  const PantallaSplash({super.key});

  @override
  State<PantallaSplash> createState() => _PantallaSplashState();
}

class _PantallaSplashState extends State<PantallaSplash> {
  @override
  void initState() {
    super.initState();
    _iniciar();
  }

  Future<void> _iniciar() async {
    // Abre la base de datos mientras se muestra el splash.
    await Future.wait([
      BaseDatos.instancia.db,
      Future.delayed(const Duration(milliseconds: 1500)),
    ]);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const PantallaInicio()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 112,
              height: 112,
              decoration: BoxDecoration(
                color: Colores.azul,
                borderRadius: BorderRadius.circular(28),
              ),
              child: const Icon(Icons.water_drop_outlined,
                  color: Colors.white, size: 64),
            ),
            const SizedBox(height: 28),
            const Text(
              'EEBOL',
              style: TextStyle(
                fontFamily: 'Montserrat',
                fontVariations: [FontVariation('wght', 800)],
                fontWeight: FontWeight.w800,
                fontSize: 40,
                letterSpacing: 4,
                color: Colores.marino,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Control de diésel',
              style: TextStyle(
                fontFamily: 'Montserrat',
                fontVariations: [FontVariation('wght', 500)],
                fontSize: 17,
                letterSpacing: 1,
                color: Colores.azul,
              ),
            ),
            const SizedBox(height: 28),
            const SizedBox(
              width: 120,
              child: ClipRRect(
                borderRadius: BorderRadius.all(Radius.circular(2)),
                child: LinearProgressIndicator(
                  minHeight: 4,
                  color: Colores.azul,
                  backgroundColor: Color(0xFFE1EAF5),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
