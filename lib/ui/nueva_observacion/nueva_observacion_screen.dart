import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';

import '../../data/models/observacion.dart';
import '../../data/repositories/observacion_repository.dart';

const _categorias = [
  'Astronomía',
  'Fenómeno atmosférico',
  'Aves',
  'Aeronave/Objeto artificial',
  'Fase lunar',
  'Meteoros',
  'Otro',
];

const _condiciones = [
  'Despejado ☀️',
  'Parcialmente nublado 🌤️',
  'Nublado ☁️',
  'Bruma 🌫️',
  'Lluvia ligera 🌦️',
];

class NuevaObservacionScreen extends StatefulWidget {
  const NuevaObservacionScreen({super.key});

  @override
  State<NuevaObservacionScreen> createState() => _NuevaObservacionScreenState();
}

class _NuevaObservacionScreenState extends State<NuevaObservacionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _tituloCtrl = TextEditingController();
  final _ubicacionCtrl = TextEditingController();
  final _duracionCtrl = TextEditingController();
  final _descripcionCtrl = TextEditingController();

  String _categoria = _categorias.first;
  String _condicion = _condiciones.first;

  double? _lat;
  double? _lng;
  bool _obtenindoGps = false;

  String? _fotoPath;
  String? _audioPath;
  bool _grabando = false;
  int _segundosGrabacion = 0;
  Timer? _timerGrabacion;

  final _obsRepo = ObservacionRepository();
  final _recorder = AudioRecorder();
  bool _guardando = false;

  @override
  void dispose() {
    _tituloCtrl.dispose();
    _ubicacionCtrl.dispose();
    _duracionCtrl.dispose();
    _descripcionCtrl.dispose();
    _timerGrabacion?.cancel();
    _recorder.dispose();
    super.dispose();
  }

  // ── GPS ──────────────────────────────────────────────────────────────────

  Future<void> _capturarGps() async {
    setState(() => _obtenindoGps = true);
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _showSnack('Permiso de ubicación denegado');
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      setState(() {
        _lat = pos.latitude;
        _lng = pos.longitude;
      });
    } catch (e) {
      _showSnack('No se pudo obtener la ubicación. Ingresa manualmente.');
    } finally {
      if (mounted) setState(() => _obtenindoGps = false);
    }
  }

  // ── FOTO ─────────────────────────────────────────────────────────────────

  Future<void> _seleccionarFoto(ImageSource source) async {
    if (source == ImageSource.camera) {
      final status = await Permission.camera.request();
      if (!status.isGranted) {
        _showSnack('Permiso de cámara denegado');
        return;
      }
    }
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: source, imageQuality: 85);
    if (picked == null) return;

    final appDir = await getApplicationDocumentsDirectory();
    final destPath =
        '${appDir.path}/IMG_${DateTime.now().millisecondsSinceEpoch}.jpg';
    await File(picked.path).copy(destPath);
    setState(() => _fotoPath = destPath);
  }

  // ── AUDIO ─────────────────────────────────────────────────────────────────

  Future<void> _toggleGrabacion() async {
    if (_grabando) {
      _timerGrabacion?.cancel();
      await _recorder.stop();
      setState(() => _grabando = false);
    } else {
      final status = await Permission.microphone.request();
      if (!status.isGranted) {
        _showSnack('Permiso de micrófono denegado');
        return;
      }
      final appDir = await getApplicationDocumentsDirectory();
      final audioPath =
          '${appDir.path}/AUDIO_${DateTime.now().millisecondsSinceEpoch}.m4a';
      await _recorder.start(const RecordConfig(), path: audioPath);
      setState(() {
        _grabando = true;
        _segundosGrabacion = 0;
        _audioPath = audioPath;
      });
      _timerGrabacion =
          Timer.periodic(const Duration(seconds: 1), (_) {
        setState(() => _segundosGrabacion++);
      });
    }
  }

  String get _tiempoGrabacion {
    final m = _segundosGrabacion ~/ 60;
    final s = _segundosGrabacion % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  // ── GUARDAR ───────────────────────────────────────────────────────────────

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;
    if (_grabando) {
      _showSnack('Detén la grabación antes de guardar');
      return;
    }

    setState(() => _guardando = true);
    final obs = Observacion(
      titulo: _tituloCtrl.text.trim(),
      fechaHora: DateTime.now().toIso8601String(),
      lat: _lat,
      lng: _lng,
      ubicacionTexto:
          _ubicacionCtrl.text.trim().isEmpty ? null : _ubicacionCtrl.text.trim(),
      duracionSeg: int.tryParse(_duracionCtrl.text.trim()),
      categoria: _categoria,
      condicionesCielo: _condicion,
      descripcion: _descripcionCtrl.text.trim(),
      fotoPath: _fotoPath,
      audioPath: _audioPath,
      creadoEn: DateTime.now().toIso8601String(),
    );

    await _obsRepo.insertar(obs);
    if (mounted) Navigator.pop(context, true);
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg)));
  }

  // ── UI ────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nueva Observación')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildFechaHora(),
            const SizedBox(height: 12),
            _buildTitulo(),
            const SizedBox(height: 12),
            _buildCategoria(),
            const SizedBox(height: 12),
            _buildCondicion(),
            const SizedBox(height: 12),
            _buildDuracion(),
            const SizedBox(height: 12),
            _buildDescripcion(),
            const SizedBox(height: 16),
            _buildGps(),
            const SizedBox(height: 16),
            _buildFoto(),
            const SizedBox(height: 16),
            _buildAudio(),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _guardando ? null : _guardar,
              icon: _guardando
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save),
              label: const Text('Guardar Observación'),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildFechaHora() {
    final now = DateTime.now();
    final fecha =
        '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year}  '
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            const Icon(Icons.schedule, size: 18),
            const SizedBox(width: 8),
            Text(fecha, style: Theme.of(context).textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }

  Widget _buildTitulo() {
    return TextFormField(
      controller: _tituloCtrl,
      decoration: const InputDecoration(
        labelText: 'Título *',
        prefixIcon: Icon(Icons.title),
      ),
      validator: (v) =>
          (v == null || v.trim().isEmpty) ? 'El título es obligatorio' : null,
    );
  }

  Widget _buildCategoria() {
    return DropdownButtonFormField<String>(
      initialValue: _categoria,
      decoration: const InputDecoration(
        labelText: 'Categoría',
        prefixIcon: Icon(Icons.category_outlined),
      ),
      items: _categorias
          .map((c) => DropdownMenuItem(value: c, child: Text(c)))
          .toList(),
      onChanged: (v) => setState(() => _categoria = v!),
    );
  }

  Widget _buildCondicion() {
    return DropdownButtonFormField<String>(
      initialValue: _condicion,
      decoration: const InputDecoration(
        labelText: 'Condiciones del cielo',
        prefixIcon: Icon(Icons.cloud_outlined),
      ),
      items: _condiciones
          .map((c) => DropdownMenuItem(value: c, child: Text(c)))
          .toList(),
      onChanged: (v) => setState(() => _condicion = v!),
    );
  }

  Widget _buildDuracion() {
    return TextFormField(
      controller: _duracionCtrl,
      keyboardType: TextInputType.number,
      decoration: const InputDecoration(
        labelText: 'Duración (segundos)',
        prefixIcon: Icon(Icons.timer_outlined),
      ),
    );
  }

  Widget _buildDescripcion() {
    return TextFormField(
      controller: _descripcionCtrl,
      maxLines: 4,
      decoration: const InputDecoration(
        labelText: 'Descripción *',
        alignLabelWithHint: true,
        prefixIcon: Padding(
          padding: EdgeInsets.only(bottom: 60),
          child: Icon(Icons.notes),
        ),
      ),
      validator: (v) =>
          (v == null || v.trim().isEmpty) ? 'La descripción es obligatoria' : null,
    );
  }

  Widget _buildGps() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Ubicación',
                style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: _obtenindoGps ? null : _capturarGps,
                  icon: _obtenindoGps
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.gps_fixed, size: 18),
                  label: const Text('Capturar GPS'),
                ),
                const SizedBox(width: 8),
                if (_lat != null)
                  Expanded(
                    child: Text(
                      '${_lat!.toStringAsFixed(5)}, ${_lng!.toStringAsFixed(5)}',
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(fontFamily: 'monospace'),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _ubicacionCtrl,
              decoration: const InputDecoration(
                labelText: 'Ubicación manual (sector/municipio)',
                prefixIcon: Icon(Icons.place_outlined),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFoto() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Foto', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: () => _seleccionarFoto(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt_outlined, size: 18),
                  label: const Text('Cámara'),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: () => _seleccionarFoto(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_outlined, size: 18),
                  label: const Text('Galería'),
                ),
              ],
            ),
            if (_fotoPath != null) ...[
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.file(
                  File(_fotoPath!),
                  height: 160,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildAudio() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Nota de voz', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            Row(
              children: [
                FilledButton.tonalIcon(
                  onPressed: _toggleGrabacion,
                  icon: Icon(_grabando ? Icons.stop : Icons.mic),
                  label: Text(_grabando
                      ? 'Detener  $_tiempoGrabacion'
                      : 'Grabar'),
                  style: _grabando
                      ? FilledButton.styleFrom(
                          backgroundColor:
                              Theme.of(context).colorScheme.errorContainer,
                          foregroundColor:
                              Theme.of(context).colorScheme.onErrorContainer,
                        )
                      : null,
                ),
                if (!_grabando && _audioPath != null) ...[
                  const SizedBox(width: 8),
                  const Icon(Icons.check_circle_outline,
                      color: Colors.greenAccent, size: 20),
                  const SizedBox(width: 4),
                  const Text('Audio guardado',
                      style: TextStyle(fontSize: 12)),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
