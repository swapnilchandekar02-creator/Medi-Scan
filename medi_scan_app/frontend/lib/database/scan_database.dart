import 'dart:async';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class ScanDatabase {
  static final ScanDatabase instance = ScanDatabase._init();

  static Database? _database;

  ScanDatabase._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('scans.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 1,
      onCreate: _createDB,
    );
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
CREATE TABLE scans (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  imagePath TEXT,
  fractureType TEXT,
  confidence REAL,
  blockchainTx TEXT,
  recordHash TEXT,
  createdAt TEXT
)
''');
  }

  // ⭐ INSERT SCAN
  Future<int> insertScan(Map<String, dynamic> data) async {
    final db = await instance.database;
    return await db.insert('scans', data);
  }

  // ⭐ GET RECENT SCANS
  Future<List<Map<String, dynamic>>> getRecentScans() async {
    final db = await instance.database;

    return await db.query(
      'scans',
      orderBy: 'createdAt DESC',
      limit: 5,
    );
  }

  // ⭐ GET FULL HISTORY
  Future<List<Map<String, dynamic>>> getAllScans() async {
    final db = await instance.database;

    return await db.query(
      'scans',
      orderBy: 'createdAt DESC',
    );
  }
}
