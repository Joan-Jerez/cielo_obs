import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../data/models/perfil.dart';
import '../../data/repositories/observacion_repository.dart';
import '../../data/repositories/perfil_repository.dart';

class AcercaDeScreen extends StatefulWidget {
  const AcercaDeScreen({super.key});

  @override
  State<AcercaDeScreen> createState() => _AcercaDeScreenState();
}

class _AcercaDeScreenState extends State<AcercaDeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nombreCtrl = TextEditingController();
  final _apellidoCtrl = TextEditingController();
  final _matriculaCtrl = TextEditingController();
  final _fraseCtrl = TextEditingController();

  final _perfilRepo = PerfilRepository();
  final _obsRepo = ObservacionRepository();

  String? _fotoPath;
  bool _cargando = true;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    _cargarPerfil();
  }

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _apellidoCtrl.dispose();
    _matriculaCtrl.dispose();
    _fraseCtrl.dispose();
    super.dispose();
  }

  Future<void> _cargarPerfil() async {
    final perfil = await _perfilRepo.obtener();
    if (mounted) {
      setState(() {
        if (perfil != null) {
          _nombreCtrl.text = perfil.nombre ?? '';
          _apellidoCtrl.text = perfil.apellido ?? '';
          _matriculaCtrl.text = perfil.matricula ?? '';
          _fraseCtrl.text = perfil.frase ?? '';
          _fotoPath = perfil.fotoPath;
        }
        _cargando = false;
      });
    }
  }

  Future<void> _seleccionarFoto() async {
    final status = await Permission.camera.request();
    if (!status.isGranted) {
      _showSnack('Permiso de cámara denegado');
      return;
    }
    final picker = ImagePicker();
    final picked =
        await picker.pickImage(source: ImageSource.camera, imageQuality: 85);
    if (picked == null) return;

    final appDir = await getApplicationDocumentsDirectory();
    final destPath =
        '${appDir.path}/PERFIL_${DateTime.now().millisecondsSinceEpoch}.jpg';
    await File(picked.path).copy(destPath);
    setState(() => _fotoPath = destPath);
  }

  Future<void> _guardarPerfil() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _guardando = true);
    final perfil = Perfil(
      nombre: _nombreCtrl.text.trim(),
      apellido: _apellidoCtrl.text.trim(),
      matricula: _matriculaCtrl.text.trim(),
      fotoPath: _fotoPath,
      frase: _fraseCtrl.text.trim(),
    );
    await _perfilRepo.guardar(perfil);
    if (mounted) {
      setState(() => _guardando = false);
      _showSnack('Perfil guardado');
    }
  }

  Future<void> _confirmarBorrarTodo() async {
    final primera = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Borrar Todo'),
        content: const Text(
          'Esta acción eliminará TODAS las observaciones y datos del dispositivo.\n\nNo se puede deshacer. ¿Confirmas?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('SÍ, CONTINUAR'),
          ),
        ],
      ),
    );
    if (primera != true || !mounted) return;

    final segunda = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirmación Final'),
        content: const Text(
          '¿Estás COMPLETAMENTE SEGURO?\n\nEsta operación es irreversible y eliminará todos los archivos del dispositivo.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('No, cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade900),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('SÍ, BORRAR TODO'),
          ),
        ],
      ),
    );
    if (segunda != true || !mounted) return;

    await _obsRepo.eliminarTodo();
    // Limpiar campos de perfil en pantalla
    setState(() {
      _nombreCtrl.clear();
      _apellidoCtrl.clear();
      _matriculaCtrl.clear();
      _fraseCtrl.clear();
      _fotoPath = null;
    });
    _showSnack('Todos los datos han sido eliminados');
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Acerca de')),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _buildFotoPerfil(),
                  const SizedBox(height: 20),
                  _buildCampos(),
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: _guardando ? null : _guardarPerfil,
                    icon: _guardando
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save),
                    label: const Text('Guardar Perfil'),
                  ),
                  const SizedBox(height: 32),
                  const Divider(),
                  const SizedBox(height: 16),
                  _buildZonaPeligro(),
                  const SizedBox(height: 32),
                ],
              ),
            ),
    );
  }

  Widget _buildFotoPerfil() {
    return Center(
      child: Column(
        children: [
          GestureDetector(
            onTap: _seleccionarFoto,
            child: CircleAvatar(
              radius: 54,
              backgroundColor:
                  Theme.of(context).colorScheme.primaryContainer,
              backgroundImage: _fotoPath != null && File(_fotoPath!).existsSync()
                  ? FileImage(File(_fotoPath!))
                  : null,
              child: _fotoPath == null
                  ? const Icon(Icons.person, size: 54, color: Colors.white54)
                  : null,
            ),
          ),
          TextButton.icon(
            onPressed: _seleccionarFoto,
            icon: const Icon(Icons.camera_alt_outlined, size: 16),
            label: const Text('Cambiar foto'),
          ),
          if (_matriculaCtrl.text.isNotEmpty)
            Text(
              'cielo_obs_${_matriculaCtrl.text.trim()}',
              style: Theme.of(context)
                  .textTheme
                  .labelSmall
                  ?.copyWith(fontFamily: 'monospace', color: Colors.white54),
            ),
        ],
      ),
    );
  }

  Widget _buildCampos() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Datos del Observador',
                style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 12),
            TextFormField(
              controller: _nombreCtrl,
              decoration: const InputDecoration(
                labelText: 'Nombre',
                prefixIcon: Icon(Icons.person_outline),
              ),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _apellidoCtrl,
              decoration: const InputDecoration(
                labelText: 'Apellido',
                prefixIcon: Icon(Icons.person_outline),
              ),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _matriculaCtrl,
              decoration: const InputDecoration(
                labelText: 'Matrícula',
                prefixIcon: Icon(Icons.badge_outlined),
              ),
              style: const TextStyle(fontFamily: 'monospace'),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _fraseCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Frase motivadora',
                alignLabelWithHint: true,
                prefixIcon: Padding(
                  padding: EdgeInsets.only(bottom: 42),
                  child: Icon(Icons.format_quote),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildZonaPeligro() {
    return Card(
      color: Colors.red.shade900.withValues(alpha: 0.15),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Colors.red, width: 1),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.warning_amber_rounded, color: Colors.red),
                const SizedBox(width: 8),
                Text(
                  'Zona de Peligro',
                  style: Theme.of(context)
                      .textTheme
                      .titleSmall
                      ?.copyWith(color: Colors.red),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Elimina TODAS las observaciones, archivos de imagen, archivos de audio y datos de perfil del dispositivo de forma permanente.',
              style: TextStyle(fontSize: 13, color: Colors.white70),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: _confirmarBorrarTodo,
              icon: const Icon(Icons.delete_forever),
              label: const Text('Borrar Todo'),
            ),
          ],
        ),
      ),
    );
  }
}
