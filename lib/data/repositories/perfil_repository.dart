import 'package:sqflite/sqflite.dart';

import '../database_helper.dart';
import '../models/perfil.dart';

class PerfilRepository {
  final DatabaseHelper _helper = DatabaseHelper();

  Future<void> guardar(Perfil perfil) async {
    final db = await _helper.database;
    await db.insert(
      'perfil',
      perfil.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Perfil?> obtener() async {
    final db = await _helper.database;
    final rows = await db.query(
      'perfil',
      where: 'id = 1',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Perfil.fromMap(rows.first);
  }
}
