import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/equipos.dart';
import '../models/modelos.dart';
import '../services/servicio_diesel.dart';
import '../utils/formato.dart';
import '../widgets/tema.dart';

/// Registrar una carga nueva o corregir una carga de un día abierto.
class PantallaRegistrarCarga extends StatefulWidget {
  final Carga? editar;
  const PantallaRegistrarCarga({super.key, this.editar});

  @override
  State<PantallaRegistrarCarga> createState() => _PantallaRegistrarCargaState();
}

class _PantallaRegistrarCargaState extends State<PantallaRegistrarCarga> {
  final _servicio = ServicioDiesel.instancia;
  final _litrosCtrl = TextEditingController();
  final _otroCtrl = TextEditingController();
  final _momento = DateTime.now();

  String? _equipo;
  String? _fotoNueva; // ruta temporal de la cámara
  String? _fotoExistente; // al corregir
  double? _saldoActual;
  bool _guardando = false;
  String? _errorEquipo, _errorOtro, _errorLitros, _errorFoto;

  bool get _editando => widget.editar != null;

  @override
  void initState() {
    super.initState();
    final c = widget.editar;
    if (c != null) {
      final nombres = [
        for (final e in [...kEquiposPlanta, ...kEquiposMina]) e.nombre
      ];
      _equipo = c.area == 'Otro'
          ? kOtroEquipo
          : (nombres.contains(c.equipo) ? c.equipo : null);
      _otroCtrl.text = c.descripcionOtro;
      _litrosCtrl.text = litros(c.litros);
      _fotoExistente = c.fotoPath;
    }
    _litrosCtrl.addListener(() => setState(() {}));
    _cargarSaldo();
  }

  Future<void> _cargarSaldo() async {
    final r = await _servicio.resumenLoteActivo();
    if (!mounted) return;
    setState(() => _saldoActual = r?.saldo);
  }

  @override
  void dispose() {
    _litrosCtrl.dispose();
    _otroCtrl.dispose();
    super.dispose();
  }

  Future<void> _tomarFoto() async {
    try {
      final foto = await ImagePicker().pickImage(
        source: ImageSource.camera,
        imageQuality: 60,
        maxWidth: 1280,
        maxHeight: 1280,
      );
      if (foto == null || !mounted) return;
      setState(() {
        _fotoNueva = foto.path;
        _errorFoto = null;
      });
    } catch (e) {
      if (mounted) {
        mostrarMensaje(context, 'No se pudo abrir la cámara: $e', error: true);
      }
    }
  }

  Future<void> _guardar() async {
    final l = leerLitros(_litrosCtrl.text);
    setState(() {
      _errorEquipo = _equipo == null ? 'Selecciona el equipo' : null;
      _errorOtro = _equipo == kOtroEquipo && _otroCtrl.text.trim().isEmpty
          ? 'Describe el equipo'
          : null;
      _errorLitros =
          (l == null || l <= 0) ? 'Escribe los litros (mayor a 0)' : null;
      _errorFoto = (_fotoNueva == null && _fotoExistente == null)
          ? 'La foto del contador es obligatoria'
          : null;
    });
    if (_errorEquipo != null ||
        _errorOtro != null ||
        _errorLitros != null ||
        _errorFoto != null) {
      return;
    }
    setState(() => _guardando = true);
    try {
      final c = widget.editar;
      if (c != null) {
        await _servicio.actualizarCarga(
          id: c.id,
          equipo: _equipo!,
          descripcionOtro: _otroCtrl.text,
          litros: l!,
          fotoTemporalNueva: _fotoNueva,
        );
      } else {
        await _servicio.registrarCarga(
          equipo: _equipo!,
          descripcionOtro: _otroCtrl.text,
          litros: l!,
          fotoTemporal: _fotoNueva!,
        );
      }
      if (!mounted) return;
      mostrarMensaje(context, _editando ? 'Carga corregida' : 'Carga guardada');
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _guardando = false);
      mostrarMensaje(context, mensajeDeError(e), error: true);
    }
  }

  List<DropdownMenuItem<String>> _opciones() {
    DropdownMenuItem<String> titulo(String t) => DropdownMenuItem<String>(
          value: '__$t',
          enabled: false,
          child: Text(t.toUpperCase(),
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Colores.gris,
                  letterSpacing: 0.6)),
        );
    DropdownMenuItem<String> item(String n) => DropdownMenuItem<String>(
          value: n,
          child: Text(n, overflow: TextOverflow.ellipsis),
        );
    return [
      titulo('Planta'),
      for (final e in kEquiposPlanta) item(e.nombre),
      titulo('Mina'),
      for (final e in kEquiposMina) item(e.nombre),
      titulo('Otro'),
      item(kOtroEquipo),
    ];
  }

  String? _textoQuedaran() {
    final saldo = _saldoActual;
    final l = leerLitros(_litrosCtrl.text);
    if (saldo == null || l == null || l <= 0) return null;
    final anterior = widget.editar?.litros ?? 0;
    return 'Quedarán ${litrosL(saldo + anterior - l)} en el lote';
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.editar;
    final subtitulo = c != null
        ? 'Corregir carga · ${fechaVisible(c.fecha)} · ${c.hora}'
        : '${fechaVisible(fechaIso(_momento))} · ${horaCorta(_momento)}';
    final quedaran = _textoQuedaran();
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_editando ? 'Corregir carga' : 'Registrar carga'),
            Text(subtitulo,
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
            const Etiqueta('Equipo'),
            DropdownButtonFormField<String>(
              value: _equipo,
              isExpanded: true,
              hint: const Text('Seleccionar equipo'),
              items: _opciones(),
              decoration: InputDecoration(errorText: _errorEquipo),
              style: const TextStyle(fontSize: 16, color: Colores.texto),
              onChanged: (v) => setState(() {
                _equipo = v;
                _errorEquipo = null;
              }),
            ),
            if (_equipo == kOtroEquipo) ...[
              const SizedBox(height: 12),
              TextField(
                controller: _otroCtrl,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  hintText: 'Describe el equipo (obligatorio)',
                  errorText: _errorOtro,
                ),
                onChanged: (_) {
                  if (_errorOtro != null) setState(() => _errorOtro = null);
                },
              ),
            ],
            const SizedBox(height: 22),
            const Etiqueta('Litros'),
            TextField(
              controller: _litrosCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600),
              decoration: InputDecoration(
                suffixText: 'L',
                errorText: _errorLitros,
              ),
              onChanged: (_) {
                if (_errorLitros != null) setState(() => _errorLitros = null);
              },
            ),
            if (quedaran != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(quedaran,
                    style: const TextStyle(fontSize: 13, color: Colores.gris)),
              ),
            const SizedBox(height: 22),
            const Etiqueta('Foto del contador'),
            _foto(),
            if (_errorFoto != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(_errorFoto!,
                    style:
                        const TextStyle(fontSize: 13, color: Colores.error)),
              ),
            const SizedBox(height: 32),
            FilledButton(
              onPressed: _guardando ? null : _guardar,
              child: _guardando
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                          strokeWidth: 2.5, color: Colors.white))
                  : Text(_editando ? 'Guardar cambios' : 'Guardar'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _foto() {
    final ruta = _fotoNueva ?? _fotoExistente;
    if (ruta == null) {
      return InkWell(
        onTap: _tomarFoto,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 120,
          decoration: BoxDecoration(
            color: Colores.fondoSuave,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
                color: _errorFoto != null ? Colores.error : const Color(0xFF9FB4CC),
                width: 1.5),
          ),
          child: const Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.photo_camera_outlined, color: Colores.azul, size: 28),
              SizedBox(height: 8),
              Text('Tomar foto',
                  style: TextStyle(
                      color: Colores.azul,
                      fontSize: 15,
                      fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.file(File(ruta),
              width: 110, height: 140, fit: BoxFit.cover),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Foto lista',
                  style: TextStyle(
                      color: Colores.azul, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48)),
                onPressed: _tomarFoto,
                icon: const Icon(Icons.photo_camera_outlined),
                label: const Text('Repetir foto'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
