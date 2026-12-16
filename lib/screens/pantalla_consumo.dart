import 'package:flutter/material.dart';

import '../models/modelos.dart';
import '../services/servicio_diesel.dart';
import '../utils/formato.dart';
import '../widgets/tema.dart';

/// Total de litros cargados a cada equipo en el lote actual.
class PantallaConsumo extends StatefulWidget {
  final Lote lote;
  const PantallaConsumo({super.key, required this.lote});

  @override
  State<PantallaConsumo> createState() => _PantallaConsumoState();
}

class _PantallaConsumoState extends State<PantallaConsumo> {
  List<ConsumoEquipo>? _datos;

  @override
  void initState() {
    super.initState();
    ServicioDiesel.instancia.consumoPorEquipo(widget.lote.id).then((d) {
      if (mounted) setState(() => _datos = d);
    });
  }

  @override
  Widget build(BuildContext context) {
    final datos = _datos;
    final total = datos?.fold<double>(0, (s, e) => s + e.litros) ?? 0;
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Consumo por equipo'),
            Text('Lote ${widget.lote.codigo} · total entregado ${litrosL(total)}',
                style: const TextStyle(
                    fontSize: 13,
                    color: Colores.gris,
                    fontWeight: FontWeight.w400)),
          ],
        ),
      ),
      body: SafeArea(
        child: datos == null
            ? const Center(child: CircularProgressIndicator())
            : datos.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text('Todavía no hay cargas en este lote.',
                          style: TextStyle(color: Colores.gris)),
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(bottom: 8),
                        child: Row(children: [
                          Expanded(
                              child: Text('Equipo',
                                  style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: Colores.gris))),
                          Text('Litros',
                              style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Colores.gris)),
                        ]),
                      ),
                      for (final e in datos)
                        FilaDato(e.nombre, litrosL(e.litros)),
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: const BoxDecoration(
                            border: Border(
                                top: BorderSide(
                                    color: Colores.texto, width: 1.5))),
                        child: Row(children: [
                          const Expanded(
                              child: Text('Total',
                                  style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700))),
                          Text(litrosL(total),
                              style: const TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w700)),
                        ]),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                          'Ordenado de mayor a menor. Incluye días abiertos y cerrados.',
                          style:
                              TextStyle(fontSize: 13, color: Colores.gris)),
                    ],
                  ),
      ),
    );
  }
}
