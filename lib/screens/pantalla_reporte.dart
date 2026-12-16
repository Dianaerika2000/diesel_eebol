import 'dart:io';

import 'package:flutter/material.dart';

import '../models/modelos.dart';
import '../services/compartir.dart';
import '../services/servicio_diesel.dart';
import '../utils/formato.dart';
import '../widgets/tema.dart';
import 'pantalla_registrar_carga.dart';

/// Reporte diario: revisar/corregir las cargas del día pendiente, cerrarlo
/// (PDF definitivo) y consultar los reportes ya cerrados del lote.
class PantallaReporte extends StatefulWidget {
  const PantallaReporte({super.key});

  @override
  State<PantallaReporte> createState() => _PantallaReporteState();
}

class _PantallaReporteState extends State<PantallaReporte> {
  final _servicio = ServicioDiesel.instancia;
  bool _cargando = true;
  Lote? _loteActivo;
  DatosCierre? _datos;
  List<DiaPendiente> _pendientes = [];
  List<Reporte> _reportes = [];

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    final lote = await _servicio.loteActivo();
    final pendientes = await _servicio.diasPendientes();
    DatosCierre? datos;
    if (pendientes.isNotEmpty) {
      datos = await _servicio.datosCierre(
          pendientes.first.loteId, pendientes.first.fecha);
    }
    final reportes =
        lote == null ? <Reporte>[] : await _servicio.reportesDelLote(lote.id);
    if (!mounted) return;
    setState(() {
      _loteActivo = lote;
      _pendientes = pendientes;
      _datos = datos;
      _reportes = reportes;
      _cargando = false;
    });
  }

  // ------------------------------------------------------------ Cargas

  Future<void> _opcionesCarga(Carga c) async {
    final accion = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text('${c.hora} · ${c.nombreVisible}',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(litrosL(c.litros)),
            ),
            ListTile(
              leading: const Icon(Icons.photo_outlined),
              title: const Text('Ver foto del contador'),
              onTap: () => Navigator.pop(ctx, 'foto'),
            ),
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Corregir carga'),
              onTap: () => Navigator.pop(ctx, 'editar'),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: Colores.error),
              title: const Text('Eliminar carga',
                  style: TextStyle(color: Colores.error)),
              onTap: () => Navigator.pop(ctx, 'eliminar'),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (!mounted || accion == null) return;
    switch (accion) {
      case 'foto':
        await showDialog(
          context: context,
          builder: (ctx) => Dialog(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Image.file(File(c.fotoPath),
                      errorBuilder: (_, __, ___) =>
                          const Text('Foto no disponible')),
                ),
                TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Cerrar')),
              ],
            ),
          ),
        );
        break;
      case 'editar':
        await Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => PantallaRegistrarCarga(editar: c)));
        await _cargar();
        break;
      case 'eliminar':
        final ok = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('¿Eliminar esta carga?'),
            content: Text(
                '${c.hora} · ${c.nombreVisible} · ${litrosL(c.litros)}\n\nNo se puede deshacer.'),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Cancelar')),
              TextButton(
                  style: TextButton.styleFrom(foregroundColor: Colores.error),
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('Eliminar')),
            ],
          ),
        );
        if (ok != true) return;
        try {
          await _servicio.eliminarCarga(c.id);
          if (mounted) mostrarMensaje(context, 'Carga eliminada');
        } catch (e) {
          if (mounted) mostrarMensaje(context, mensajeDeError(e), error: true);
        }
        await _cargar();
        break;
    }
  }

  // ------------------------------------------------------------ Cierre

  Future<void> _cerrarDia() async {
    final d = _datos;
    if (d == null) return;
    final esHoy = d.fecha == fechaIso(DateTime.now());
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        var entiendo = false;
        return StatefulBuilder(
          builder: (ctx, setD) => AlertDialog(
            title: Text('¿Cerrar el día ${fechaVisible(d.fecha)}?'),
            content: SizedBox(
              width: double.maxFinite,
              child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _lineaDialogo('Cargas', '${d.cargas.length}'),
                _lineaDialogo('Litros entregados', litrosL(d.totalDia)),
                _lineaDialogo('Reporte', d.nombre),
                const SizedBox(height: 12),
                Text(
                  'Después del cierre las cargas de este día ya no se podrán '
                  'corregir ni eliminar.'
                  '${esHoy ? ' Tampoco podrás registrar más cargas hoy.' : ''}',
                  style: const TextStyle(color: Colores.gris, height: 1.4),
                ),
                const SizedBox(height: 8),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: entiendo,
                  onChanged: (v) => setD(() => entiendo = v ?? false),
                  title: const Text('Entiendo que el cierre es definitivo'),
                ),
              ],
            ),
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Cancelar')),
              FilledButton(
                style: FilledButton.styleFrom(
                    minimumSize: const Size(120, 48),
                    textStyle: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w600)),
                onPressed: entiendo ? () => Navigator.pop(ctx, true) : null,
                child: const Text('Cerrar día'),
              ),
            ],
          ),
        );
      },
    );
    if (confirmado != true || !mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const PopScope(
        canPop: false,
        child: AlertDialog(
          content: Row(children: [
            CircularProgressIndicator(),
            SizedBox(width: 20),
            Expanded(child: Text('Generando el PDF…')),
          ]),
        ),
      ),
    );
    Reporte? reporte;
    String? error;
    try {
      reporte = await _servicio.cerrarDia(d.lote.id, d.fecha);
    } catch (e) {
      error = mensajeDeError(e);
    }
    if (!mounted) return;
    Navigator.of(context).pop(); // cierra "Generando…"
    await _cargar();
    if (!mounted) return;
    if (reporte == null) {
      mostrarMensaje(context,
          'No se pudo cerrar el día. No se asignó número ni se bloqueó nada. $error',
          error: true);
      return;
    }
    final r = reporte;
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Día cerrado'),
        content: Text(r.nombre,
            style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: Colores.marino)),
        actions: [
          TextButton(
              onPressed: () => _verPdf(r), child: const Text('Ver PDF')),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: Colores.marino,
                minimumSize: const Size(120, 48),
                textStyle:
                    const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
            onPressed: () => _compartir(r),
            child: const Text('Compartir'),
          ),
        ],
      ),
    );
  }

  Widget _lineaDialogo(String a, String b) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(children: [
          Expanded(
              child: Text(a, style: const TextStyle(color: Colores.gris))),
          Text(b),
        ]),
      );

  Future<void> _verPdf(Reporte r) async {
    final error = await Compartir.verPdf(r);
    if (error != null && mounted) mostrarMensaje(context, error, error: true);
  }

  Future<void> _compartir(Reporte r) async {
    final error = await Compartir.compartirPdf(r);
    if (error != null && mounted) mostrarMensaje(context, error, error: true);
  }

  // ------------------------------------------------------------ Vista

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Reporte diario'),
            if (_loteActivo != null)
              Text('Lote ${_loteActivo!.codigo}',
                  style: const TextStyle(
                      fontSize: 13,
                      color: Colores.gris,
                      fontWeight: FontWeight.w400)),
          ],
        ),
      ),
      body: SafeArea(
        child: _cargando
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _cargar,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
                  children: [
                    ..._seccionPendiente(),
                    const SizedBox(height: 28),
                    ..._seccionCerrados(),
                  ],
                ),
              ),
      ),
    );
  }

  List<Widget> _seccionPendiente() {
    final d = _datos;
    if (d == null) {
      return [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
              color: Colores.fondoSuave,
              borderRadius: BorderRadius.circular(14)),
          child: const Text('No hay días pendientes de cierre.',
              style: TextStyle(fontSize: 15)),
        ),
      ];
    }
    final esHoy = d.fecha == fechaIso(DateTime.now());
    final otros = _pendientes.skip(1).map((p) => fechaVisible(p.fecha)).toList();
    return [
      Row(children: [
        Expanded(
          child: Text(fechaVisible(d.fecha),
              style:
                  const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        ),
        Text(esHoy ? 'Día en curso' : 'Pendiente de cierre',
            style: const TextStyle(fontSize: 13, color: Colores.gris)),
      ]),
      if (d.lote.id != _loteActivo?.id)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text('Lote ${d.lote.codigo}',
              style: const TextStyle(fontSize: 13, color: Colores.gris)),
        ),
      const SizedBox(height: 8),
      for (final c in d.cargas)
        FilaDato('${c.hora} · ${c.nombreVisible}', litrosL(c.litros),
            onTap: () => _opcionesCarga(c)),
      FilaDato('Total del día', litrosL(d.totalDia), fuerte: true),
      Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Row(children: [
          const Expanded(
              child: Text('Saldo del lote al cierre',
                  style: TextStyle(fontSize: 15, color: Colores.gris))),
          Text(litrosL(d.saldoCierre), style: const TextStyle(fontSize: 15)),
        ]),
      ),
      const SizedBox(height: 6),
      const Text('Toca una carga para ver su foto, corregirla o eliminarla.',
          style: TextStyle(fontSize: 12, color: Colores.gris)),
      if (otros.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text('Después quedan pendientes: ${otros.join(', ')}',
              style: const TextStyle(fontSize: 13, color: Colores.gris)),
        ),
      const SizedBox(height: 20),
      FilledButton(
        onPressed: _cerrarDia,
        child: const Text('Cerrar día y generar PDF'),
      ),
    ];
  }

  List<Widget> _seccionCerrados() {
    return [
      const Text('Reportes cerrados de este lote',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
      const SizedBox(height: 6),
      if (_reportes.isEmpty)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 10),
          child: Text('Todavía no hay reportes cerrados.',
              style: TextStyle(color: Colores.gris)),
        ),
      for (final r in _reportes)
        Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: Colores.linea))),
          child: Row(children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(r.nombre,
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w600)),
                  Text('${fechaVisible(r.fecha)} · ${litrosL(r.totalLitros)}',
                      style:
                          const TextStyle(fontSize: 13, color: Colores.gris)),
                ],
              ),
            ),
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                  minimumSize: const Size(88, 44),
                  side: const BorderSide(color: Colores.borde),
                  textStyle: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w600),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10))),
              onPressed: () => _verPdf(r),
              child: const Text('Ver PDF'),
            ),
            IconButton(
              tooltip: 'Compartir',
              icon: const Icon(Icons.share_outlined, color: Colores.azul),
              onPressed: () => _compartir(r),
            ),
          ]),
        ),
    ];
  }
}
