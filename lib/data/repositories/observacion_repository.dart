import 'dart:io';

import 'package:sqflite/sqflite.dart';

import '../database_helper.dart';
import '../models/observacion.dart';

class ObservacionRepository {
  final DatabaseHelper _helper = DatabaseHelper();

  Future<int> insertar(Observacion obs) async {
    final db = await _helper.database;
    final map = obs.toMap();
    map['creado_en'] = DateTime.now().toIso8601String();
    return db.insert('observacion', map);
  }

  Future<List<Observacion>> obtenerConFiltro({
    String? categoria,
    String? fechaDesde,
    String? ubicacion,
  }) async {
    final db = await _helper.database;

    final conditions = <String>[];
    final args = <Object>[];

    if (categoria != null && categoria.isNotEmpty && categoria != 'Todas') {
      conditions.add('categoria = ?');
      args.add(categoria);
    }
    if (fechaDesde != null && fechaDesde.isNotEmpty) {
      conditions.add('fecha_hora >= ?');
      args.add(fechaDesde);
    }
    if (ubicacion != null && ubicacion.isNotEmpty) {
      conditions.add('ubicacion_texto LIKE ?');
      args.add('%$ubicacion%');
    }

    final where = conditions.isNotEmpty ? conditions.join(' AND ') : null;

    final rows = await db.query(
      'observacion',
      where: where,
      whereArgs: args.isNotEmpty ? args : null,
      orderBy: 'fecha_hora DESC',
    );

    return rows.map(Observacion.fromMap).toList();
  }

  Future<Observacion?> obtenerPorId(int id) async {
    final db = await _helper.database;
    final rows = await db.query(
      'observacion',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Observacion.fromMap(rows.first);
  }

  Future<void> eliminar(int id) async {
    final db = await _helper.database;
    final rows = await db.query(
      'observacion',
      columns: ['foto_path', 'audio_path'],
      where: 'id = ?',
      whereArgs: [id],
    );
    if (rows.isNotEmpty) {
      await _eliminarArchivo(rows.first['foto_path'] as String?);
      await _eliminarArchivo(rows.first['audio_path'] as String?);
    }
    await db.delete('observacion', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> eliminarTodo() async {
    final db = await _helper.database;

    final obsRows = await db.query('observacion', columns: ['foto_path', 'audio_path']);
    for (final row in obsRows) {
      await _eliminarArchivo(row['foto_path'] as String?);
      await _eliminarArchivo(row['audio_path'] as String?);
    }

    final perfilRows = await db.query('perfil', columns: ['foto_path']);
    for (final row in perfilRows) {
      await _eliminarArchivo(row['foto_path'] as String?);
    }

    await db.delete('observacion');
    await db.delete('perfil');
  }

  Future<int> contar() async {
    final db = await _helper.database;
    final result = await db.rawQuery('SELECT COUNT(*) FROM observacion');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<void> _eliminarArchivo(String? path) async {
    if (path == null || path.isEmpty) return;
    final file = File(path);
    if (await file.exists()) await file.delete();
  }
}
