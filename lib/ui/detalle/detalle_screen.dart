import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';

import '../../data/models/observacion.dart';
import '../../data/repositories/observacion_repository.dart';

class DetalleScreen extends StatefulWidget {
  final int observacionId;

  const DetalleScreen({super.key, required this.observacionId});

  @override
  State<DetalleScreen> createState() => _DetalleScreenState();
}

class _DetalleScreenState extends State<DetalleScreen> {
  final _obsRepo = ObservacionRepository();
  final _player = AudioPlayer();
  Observacion? _obs;
  bool _cargando = true;
  PlayerState _playerState = PlayerState.stopped;

  @override
  void initState() {
    super.initState();
    _cargar();
    _player.onPlayerStateChanged.listen((s) {
      if (mounted) setState(() => _playerState = s);
    });
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _cargar() async {
    final obs = await _obsRepo.obtenerPorId(widget.observacionId);
    if (mounted) setState(() { _obs = obs; _cargando = false; });
  }

  Future<void> _toggleAudio() async {
    if (_obs?.audioPath == null) return;
    if (_playerState == PlayerState.playing) {
      await _player.pause();
    } else {
      await _player.play(DeviceFileSource(_obs!.audioPath!));
    }
  }

  Future<void> _eliminar() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar observación'),
        content: const Text('¿Estás seguro? Esta acción no se puede deshacer.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmar != true) return;
    await _obsRepo.eliminar(widget.observacionId);
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    if (_cargando) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (_obs == null) {
      return const Scaffold(
        body: Center(child: Text('Observación no encontrada')),
      );
    }

    final obs = _obs!;
    final fecha = obs.fechaHora.length >= 16
        ? obs.fechaHora.substring(0, 16).replaceAll('T', '  ')
        : obs.fechaHora;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalle'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
            onPressed: _eliminar,
            tooltip: 'Eliminar',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Text(obs.categoriaEmoji,
                        style: const TextStyle(fontSize: 40)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(obs.titulo,
                              style: Theme.of(context).textTheme.titleMedium),
                          Text(obs.categoria,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .primary)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Datos
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    _infoRow(Icons.schedule, 'Fecha / Hora', fecha),
                    if (obs.ubicacionTexto != null &&
                        obs.ubicacionTexto!.isNotEmpty)
                      _infoRow(Icons.place_outlined, 'Ubicación',
                          obs.ubicacionTexto!),
                    if (obs.duracionSeg != null)
                      _infoRow(Icons.timer_outlined, 'Duración',
                          obs.duracionFormateada),
                    _infoRow(Icons.cloud_outlined, 'Condiciones',
                        obs.condicionesCielo),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Descripción
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('📝 Descripción',
                        style: Theme.of(context).textTheme.labelLarge),
                    const SizedBox(height: 8),
                    Text(obs.descripcion),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Foto
            if (obs.fotoPath != null && File(obs.fotoPath!).existsSync())
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.file(
                  File(obs.fotoPath!),
                  width: double.infinity,
                  fit: BoxFit.contain,
                ),
              ),
            if (obs.fotoPath != null) const SizedBox(height: 12),

            // Audio
            if (obs.audioPath != null)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.mic),
                  title: const Text('Nota de voz'),
                  trailing: IconButton(
                    icon: Icon(
                      _playerState == PlayerState.playing
                          ? Icons.pause_circle
                          : Icons.play_circle,
                      size: 36,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    onPressed: _toggleAudio,
                  ),
                ),
              ),
            if (obs.audioPath != null) const SizedBox(height: 12),

            // GPS
            if (obs.lat != null && obs.lng != null)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('📍 Coordenadas GPS',
                          style: Theme.of(context).textTheme.labelLarge),
                      const SizedBox(height: 6),
                      Text(
                        'Lat: ${obs.lat!.toStringAsFixed(6)}\nLng: ${obs.lng!.toStringAsFixed(6)}',
                        style: const TextStyle(fontFamily: 'monospace'),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: Colors.white54),
          const SizedBox(width: 8),
          Text('$label: ',
              style: const TextStyle(
                  color: Colors.white54, fontSize: 13)),
          Expanded(
            child: Text(value,
                style: const TextStyle(fontSize: 13)),
          ),
        ],
      ),
    );
  }
}
