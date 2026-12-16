import 'package:flutter/material.dart';

import '../services/servicio_diesel.dart';
import '../utils/formato.dart';
import '../widgets/tema.dart';

class PantallaNuevoLote extends StatefulWidget {
  const PantallaNuevoLote({super.key});

  @override
  State<PantallaNuevoLote> createState() => _PantallaNuevoLoteState();
}

class _PantallaNuevoLoteState extends State<PantallaNuevoLote> {
  final _servicio = ServicioDiesel.instancia;
  final _litrosCtrl = TextEditingController();
  final _recibidoCtrl = TextEditingController();
  final _obsCtrl = TextEditingController();
  DateTime _fecha = DateTime.now();
  String? _codigo;
  bool _hayLoteActual = false;
  bool _guardando = false;
  String? _errorLitros, _errorRecibido;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    final codigo = await _servicio.siguienteCodigoLote();
    final actual = await _servicio.loteActivo();
    if (!mounted) return;
    setState(() {
      _codigo = codigo;
      _hayLoteActual = actual != null;
    });
  }

  @override
  void dispose() {
    _litrosCtrl.dispose();
    _recibidoCtrl.dispose();
    _obsCtrl.dispose();
    super.dispose();
  }

  Future<void> _elegirFecha() async {
    final hoy = DateTime.now();
    final f = await showDatePicker(
      context: context,
      initialDate: _fecha,
      firstDate: DateTime(hoy.year - 1),
      lastDate: hoy,
      helpText: 'Fecha de recepción',
      cancelText: 'Cancelar',
      confirmText: 'Aceptar',
    );
    if (f != null) setState(() => _fecha = f);
  }

  Future<void> _guardar() async {
    final l = leerLitros(_litrosCtrl.text);
    setState(() {
      _errorLitros =
          (l == null || l <= 0) ? 'Escribe los litros recibidos' : null;
      _errorRecibido = _recibidoCtrl.text.trim().isEmpty
          ? 'Indica quién recibió el diésel'
          : null;
    });
    if (_errorLitros != null || _errorRecibido != null) return;

    if (_hayLoteActual) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('¿Registrar un lote nuevo?'),
          content: const Text(
              'El lote actual se cerrará. El saldo pasará a ser los litros '
              'recibidos y los reportes volverán a empezar en RDD-001.'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancelar')),
            TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Registrar lote')),
          ],
        ),
      );
      if (ok != true || !mounted) return;
    }

    setState(() => _guardando = true);
    try {
      final lote = await _servicio.crearLote(
        litros: l!,
        fechaRecepcion: fechaIso(_fecha),
        recibidoPor: _recibidoCtrl.text,
        observaciones: _obsCtrl.text,
      );
      if (!mounted) return;
      mostrarMensaje(context, 'Lote ${lote.codigo} registrado');
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _guardando = false);
      mostrarMensaje(context, mensajeDeError(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Registrar nuevo lote'),
            Text(_codigo == null ? '' : 'Será el lote $_codigo',
                style: const TextStyle(
                    fontSize: 13,
                    color: Colores.gris,
                    fontWeight: FontWeight.w400)),
          ],
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          children: [
            const Etiqueta('Litros recibidos'),
            TextField(
              controller: _litrosCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600),
              decoration:
                  InputDecoration(suffixText: 'L', errorText: _errorLitros),
            ),
            const SizedBox(height: 18),
            const Etiqueta('Fecha de recepción'),
            InkWell(
              onTap: _elegirFecha,
              borderRadius: BorderRadius.circular(12),
              child: InputDecorator(
                decoration: const InputDecoration(
                    suffixIcon: Icon(Icons.calendar_today_outlined)),
                child: Text(fechaVisible(fechaIso(_fecha)),
                    style: const TextStyle(fontSize: 16)),
              ),
            ),
            const SizedBox(height: 18),
            const Etiqueta('Recibido por'),
            TextField(
              controller: _recibidoCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(errorText: _errorRecibido),
            ),
            const SizedBox(height: 18),
            const Etiqueta('Observaciones', extra: '(opcional)'),
            TextField(
              controller: _obsCtrl,
              textCapitalization: TextCapitalization.sentences,
              maxLines: 2,
            ),
            const SizedBox(height: 16),
            const Text(
              'Al guardar empieza un lote nuevo: el saldo pasa a ser los litros '
              'recibidos y los reportes vuelven a RDD-001.',
              style: TextStyle(fontSize: 13, color: Colores.gris, height: 1.4),
            ),
            const SizedBox(height: 28),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colores.marino),
              onPressed: _guardando ? null : _guardar,
              child: _guardando
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                          strokeWidth: 2.5, color: Colors.white))
                  : const Text('Guardar lote'),
            ),
          ],
        ),
      ),
    );
  }
}
