import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

import '../models/trail.dart';
import '../models/hike_record.dart';

class DatabaseHelper {
  DatabaseHelper._();

  static final DatabaseHelper instance = DatabaseHelper._();

  static Database? _database;

  String? _testDatabasePath;

  // Configure an isolated database for automated testing.
  Future<void> configureTestDatabase(String path) async {
    await closeDatabase();
    _testDatabasePath = path;
  }

  // Close the current database connection.
  Future<void> closeDatabase() async {
    final db = _database;

    if (db != null) {
      await db.close();
      _database = null;
    }
  }

  // Restore the normal application database configuration.
  Future<void> resetDatabaseConfiguration() async {
    await closeDatabase();
    _testDatabasePath = null;
  }

  Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }

    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final path =
        _testDatabasePath ?? join(await getDatabasesPath(), 'bigfoot.db');

    return openDatabase(
      path,
      version: 1,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _createDatabase,
    );
  }

  Future<void> _createDatabase(Database db, int version) async {
    await db.execute('''
      CREATE TABLE trails (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL
          CHECK(length(trim(name)) > 0),
        distance REAL NOT NULL
          CHECK(distance > 0),
        difficulty TEXT NOT NULL
          CHECK(difficulty IN ('Easy', 'Moderate', 'Hard')),
        terrain TEXT NOT NULL,
        estimatedMinutes INTEGER NOT NULL
          CHECK(estimatedMinutes > 0),
        condition TEXT NOT NULL
          CHECK(condition IN (
            'Dry', 'Wet', 'Hazardous', 'Unknown'
          )),
        notes TEXT NOT NULL DEFAULT '',
        updatedAt TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE hike_records (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        trailId INTEGER NOT NULL,
        distance REAL NOT NULL
          CHECK(distance >= 0),
        durationSeconds INTEGER NOT NULL
          CHECK(durationSeconds > 0),
        elevationGain REAL NOT NULL
          CHECK(elevationGain >= 0),
        completedAt TEXT NOT NULL,
        notes TEXT NOT NULL DEFAULT '',
        rating INTEGER NOT NULL DEFAULT 0
          CHECK(rating BETWEEN 0 AND 5),
        FOREIGN KEY (trailId)
          REFERENCES trails(id)
          ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE INDEX idx_hike_trail
      ON hike_records(trailId)
    ''');
  }

  // ==============================
  // TRAIL CRUD OPERATIONS
  // ==============================

  Future<int> insertTrail(Trail trail) async {
    final db = await database;

    final values = trail.toMap()..remove('id');

    return db.insert('trails', values);
  }

  Future<List<Trail>> getTrails() async {
    final db = await database;

    final results = await db.query('trails', orderBy: 'name ASC');

    return results.map(Trail.fromMap).toList();
  }

  Future<Trail?> getTrailById(int id) async {
    final db = await database;

    final results = await db.query(
      'trails',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (results.isEmpty) {
      return null;
    }

    return Trail.fromMap(results.first);
  }

  Future<int> updateTrail(Trail trail) async {
    if (trail.id == null) {
      throw ArgumentError('Trail ID is required.');
    }

    final db = await database;
    final values = trail.toMap()..remove('id');

    return db.update('trails', values, where: 'id = ?', whereArgs: [trail.id]);
  }

  Future<int> deleteTrail(int id) async {
    final db = await database;

    return db.delete('trails', where: 'id = ?', whereArgs: [id]);
  }

  // ==============================
  // HIKE RECORD CRUD OPERATIONS
  // ==============================

  Future<int> insertHike(HikeRecord hike) async {
    final db = await database;
    final values = hike.toMap()..remove('id');

    return db.insert('hike_records', values);
  }

  Future<List<HikeRecord>> getHikes() async {
    final db = await database;

    final results = await db.query('hike_records', orderBy: 'completedAt DESC');

    return results.map(HikeRecord.fromMap).toList();
  }

  Future<List<HikeRecord>> getHikesForTrail(int trailId) async {
    final db = await database;

    final results = await db.query(
      'hike_records',
      where: 'trailId = ?',
      whereArgs: [trailId],
      orderBy: 'completedAt DESC',
    );

    return results.map(HikeRecord.fromMap).toList();
  }

  Future<int> updateHike(HikeRecord hike) async {
    if (hike.id == null) {
      throw ArgumentError('Hike ID is required.');
    }

    final db = await database;
    final values = hike.toMap()..remove('id');

    return db.update(
      'hike_records',
      values,
      where: 'id = ?',
      whereArgs: [hike.id],
    );
  }

  Future<int> deleteHike(int id) async {
    final db = await database;

    return db.delete('hike_records', where: 'id = ?', whereArgs: [id]);
  }

  // ==============================
  // DASHBOARD STATISTICS
  // ==============================

  Future<int> getTotalHikes() async {
    final db = await database;

    final result = await db.rawQuery('SELECT COUNT(*) FROM hike_records');

    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<double> getTotalDistance() async {
    final db = await database;

    final result = await db.rawQuery('''
      SELECT COALESCE(SUM(distance), 0) AS total
      FROM hike_records
    ''');

    return (result.first['total'] as num).toDouble();
  }

  Future<double> getTotalElevation() async {
    final db = await database;

    final result = await db.rawQuery('''
      SELECT COALESCE(SUM(elevationGain), 0) AS total
      FROM hike_records
    ''');

    return (result.first['total'] as num).toDouble();
  }
}
