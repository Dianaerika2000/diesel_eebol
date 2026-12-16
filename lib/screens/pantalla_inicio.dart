import 'package:flutter/material.dart';

import '../models/modelos.dart';
import '../services/servicio_diesel.dart';
import '../utils/formato.dart';
import '../widgets/tema.dart';
import 'pantalla_consumo.dart';
import 'pantalla_nuevo_lote.dart';
import 'pantalla_registrar_carga.dart';
import 'pantalla_reporte.dart';

class PantallaInicio extends StatefulWidget {
  const PantallaInicio({super.key});

  @override
  State<PantallaInicio> createState() => _PantallaInicioState();
}

class _PantallaInicioState extends State<PantallaInicio> {
  final _servicio = ServicioDiesel.instancia;
  bool _cargando = true;
  ResumenLote? _resumen;
  int _cargasHoy = 0;
  double _litrosHoy = 0;
  List<DiaPendiente> _pendientesAnteriores = [];

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    final resumen = await _servicio.resumenLoteActivo();
    final (c, l) = await _servicio.resumenHoy();
    final hoy = fechaIso(DateTime.now());
    final pendientes = (await _servicio.diasPendientes())
        .where((d) => d.fecha.compareTo(hoy) < 0)
        .toList();
    if (!mounted) return;
    setState(() {
      _resumen = resumen;
      _cargasHoy = c;
      _litrosHoy = l;
      _pendientesAnteriores = pendientes;
      _cargando = false;
    });
  }

  Future<void> _ir(Widget pantalla) async {
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => pantalla));
    _cargar();
  }

  @override
  Widget build(BuildContext context) {
    final resumen = _resumen;
    return Scaffold(
      body: SafeArea(
        child: _cargando
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _cargar,
                child: LayoutBuilder(
                  builder: (context, c) => SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: c.maxHeight),
                      child: IntrinsicHeight(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Text('Control de diésel',
                                  style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w700)),
                              const SizedBox(height: 2),
                              Text(fechaLarga(DateTime.now()),
                                  style: const TextStyle(
                                      fontSize: 14, color: Colores.gris)),
                              const SizedBox(height: 20),
                              if (resumen == null)
                                _sinLote()
                              else ...[
                                _tarjetaSaldo(resumen),
                                TextButton(
                                  style: TextButton.styleFrom(
                                      padding: EdgeInsets.zero,
                                      alignment: Alignment.centerLeft),
                                  onPressed: () => _ir(
                                      PantallaConsumo(lote: resumen.lote)),
                                  child: const Row(children: [
                                    Expanded(
                                        child:
                                            Text('Ver consumo por equipo')),
                                    Icon(Icons.chevron_right),
                                  ]),
                                ),
                                FilaDato('Hoy',
                                    '$_cargasHoy cargas · ${litrosL(_litrosHoy)}'),
                              ],
                              if (_pendientesAnteriores.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Material(
                                  color: Colores.fondoSuave,
                                  borderRadius: BorderRadius.circular(12),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(12),
                                    onTap: () =>
                                        _ir(const PantallaReporte()),
                                    child: Padding(
                                      padding: const EdgeInsets.all(14),
                                      child: Row(children: [
                                        Expanded(
                                          child: Text(
                                            'Día pendiente de cierre: '
                                            '${fechaVisible(_pendientesAnteriores.first.fecha)}',
                                            style:
                                                const TextStyle(fontSize: 15),
                                          ),
                                        ),
                                        const Text('Cerrar',
                                            style: TextStyle(
                                                color: Colores.azul,
                                                fontWeight: FontWeight.w600)),
                                      ]),
                                    ),
                                  ),
                                ),
                              ],
                              const Spacer(),
                              const SizedBox(height: 24),
                              FilledButton(
                                onPressed: resumen == null
                                    ? null
                                    : () => _ir(
                                        const PantallaRegistrarCarga()),
                                child: const Text('Registrar carga'),
                              ),
                              const SizedBox(height: 12),
                              OutlinedButton(
                                onPressed: () =>
                                    _ir(const PantallaReporte()),
                                child: const Text('Reporte diario'),
                              ),
                              const SizedBox(height: 4),
                              TextButton(
                                style: TextButton.styleFrom(
                                    foregroundColor: Colores.marino),
                                onPressed: () =>
                                    _ir(const PantallaNuevoLote()),
                                child: const Text('Registrar nuevo lote'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }

  Widget _sinLote() => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
            color: Colores.fondoSuave,
            borderRadius: BorderRadius.circular(16)),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Todavía no hay un lote registrado',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            SizedBox(height: 6),
            Text(
                'Registra el lote de diésel recibido para empezar a descontar las cargas.',
                style: TextStyle(fontSize: 14, color: Colores.gris)),
          ],
        ),
      );

  Widget _tarjetaSaldo(ResumenLote r) {
    final fraccion =
        r.lote.litros <= 0 ? 0.0 : (r.saldo / r.lote.litros).clamp(0.0, 1.0);
    final negativo = r.saldo < 0;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
          color: Colores.fondoSuave, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Saldo del lote ${r.lote.codigo}',
              style: const TextStyle(fontSize: 14, color: Colores.gris)),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(litrosL(r.saldo),
                style: TextStyle(
                    fontSize: 44,
                    fontWeight: FontWeight.w700,
                    height: 1,
                    color: negativo ? Colores.error : Colores.texto)),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: fraccion.toDouble(),
              minHeight: 8,
              color: Colores.azul,
              backgroundColor: Colores.barra,
            ),
          ),
          const SizedBox(height: 10),
          Text(
              'Recibido ${litrosL(r.lote.litros)} · Entregado ${litrosL(r.entregado)}',
              style: const TextStyle(fontSize: 13, color: Colores.gris)),
          if (negativo)
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Text(
                  'Las entregas superan lo recibido. Revisa si falta registrar un lote.',
                  style: TextStyle(fontSize: 13, color: Colores.error)),
            ),
        ],
      ),
    );
  }
}
