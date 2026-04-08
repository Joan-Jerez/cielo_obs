import 'package:flutter/material.dart';

import '../../data/models/observacion.dart';
import '../../data/repositories/observacion_repository.dart';
import '../detalle/detalle_screen.dart';
import '../nueva_observacion/nueva_observacion_screen.dart';
import 'observacion_card.dart';

const _categorias = [
  'Todas',
  'Astronomía',
  'Fenómeno atmosférico',
  'Aves',
  'Aeronave/Objeto artificial',
  'Fase lunar',
  'Meteoros',
  'Otro',
];

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _obsRepo = ObservacionRepository();
  List<Observacion> _lista = [];
  bool _cargando = true;
  String _filtroCategoria = 'Todas';

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() => _cargando = true);
    final lista = await _obsRepo.obtenerConFiltro(
      categoria: _filtroCategoria,
    );
    if (mounted) setState(() { _lista = lista; _cargando = false; });
  }

  Future<void> _irANueva() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const NuevaObservacionScreen()),
    );
    if (result == true) _cargar();
  }

  Future<void> _irADetalle(Observacion obs) async {
    final eliminado = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => DetalleScreen(observacionId: obs.id!)),
    );
    if (eliminado == true) _cargar();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('🌌 CieloObs'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _cargar,
            tooltip: 'Actualizar',
          ),
        ],
      ),
      body: Column(
        children: [
          _buildFiltros(),
          Expanded(child: _buildLista()),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _irANueva,
        icon: const Icon(Icons.add),
        label: const Text('Nueva'),
      ),
    );
  }

  Widget _buildFiltros() {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        itemCount: _categorias.length,
        separatorBuilder: (_, _) => const SizedBox(width: 6),
        itemBuilder: (_, i) {
          final cat = _categorias[i];
          return FilterChip(
            label: Text(cat),
            selected: _filtroCategoria == cat,
            onSelected: (_) {
              setState(() => _filtroCategoria = cat);
              _cargar();
            },
          );
        },
      ),
    );
  }

  Widget _buildLista() {
    if (_cargando) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_lista.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('🌌', style: TextStyle(fontSize: 48)),
            const SizedBox(height: 12),
            Text(
              'No hay observaciones aún.\nToca + para registrar una.',
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: Colors.white54),
            ),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _cargar,
      child: ListView.builder(
        padding: const EdgeInsets.only(bottom: 80),
        itemCount: _lista.length,
        itemBuilder: (_, i) => ObservacionCard(
          obs: _lista[i],
          onTap: () => _irADetalle(_lista[i]),
        ),
      ),
    );
  }
}
