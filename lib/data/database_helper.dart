import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  static Database? _database;

  Future<Database> get database async {
    _database ??= await _initDB();
    return _database!;
  }

  Future<Database> _initDB() async {
    final dir = await getApplicationDocumentsDirectory();
    final dbPath = join(dir.path, 'cieloobs.db');
    return openDatabase(
      dbPath,
      version: 1,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE observacion (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        titulo TEXT NOT NULL,
        fecha_hora TEXT NOT NULL,
        lat REAL,
        lng REAL,
        ubicacion_texto TEXT,
        duracion_seg INTEGER,
        categoria TEXT NOT NULL,
        condiciones_cielo TEXT NOT NULL,
        descripcion TEXT NOT NULL,
        foto_path TEXT,
        audio_path TEXT,
        creado_en TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE perfil (
        id INTEGER PRIMARY KEY,
        nombre TEXT,
        apellido TEXT,
        matricula TEXT,
        foto_path TEXT,
        frase TEXT
      )
    ''');
  }
}
