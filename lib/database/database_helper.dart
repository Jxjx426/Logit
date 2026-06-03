import 'dart:io';
import 'dart:developer' as developer;
import 'package:sqflite/sqflite.dart' hide Transaction;
import 'package:path/path.dart';
import 'package:logit/models/calorie_record.dart';
import 'package:logit/models/transaction.dart';
import 'package:logit/models/run_log.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('logit.db');
    return _database!;
  }

  Future<Database> _initDB(String fileName) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, fileName);
    try {
      return await openDatabase(
        path,
        version: 2,
        onCreate: _createDB,
        onUpgrade: (db, oldVersion, newVersion) async {
          if (oldVersion < 2) {
            await db.execute('''
              CREATE TABLE calorie_records (
                id TEXT PRIMARY KEY,
                date TEXT NOT NULL,
                breakfast REAL NOT NULL,
                lunch REAL NOT NULL,
                dinner REAL NOT NULL,
                snack REAL NOT NULL,
                total REAL NOT NULL,
                weight REAL
              )
            ''');
          }
        },
      );
    } on DatabaseException {
      // Backup corrupted DB before deleting to avoid silent data loss
      final backupPath = join(dbPath, '$fileName.corrupt.${DateTime.now().toIso8601String()}');
      try {
        if (await File(path).exists()) {
          await File(path).copy(backupPath);
          developer.log('Backed up corrupted DB to $backupPath', name: 'DatabaseHelper');
        }
      } catch (copyErr, copySt) {
        developer.log('Failed to backup DB: $copyErr', name: 'DatabaseHelper', error: copyErr, stackTrace: copySt);
      }

      try {
        await deleteDatabase(path);
      } catch (delErr, delSt) {
        developer.log('Failed to delete corrupted DB: $delErr', name: 'DatabaseHelper', error: delErr, stackTrace: delSt);
      }

      // Create a fresh database
      return await openDatabase(
        path,
        version: 1,
        onCreate: _createDB,
      );
    } catch (e, st) {
      developer.log('Unexpected error opening DB: $e', name: 'DatabaseHelper', error: e, stackTrace: st);
      rethrow;
    }
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE transactions (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        category TEXT NOT NULL,
        amount REAL NOT NULL,
        date TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE run_logs (
        id TEXT PRIMARY KEY,
        distanceInKm REAL NOT NULL,
        durationInMinutes INTEGER NOT NULL,
        pace TEXT NOT NULL,
        avgHeartRate INTEGER NOT NULL,
        date TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE calorie_records (
        id TEXT PRIMARY KEY,
        date TEXT NOT NULL,
        breakfast REAL NOT NULL,
        lunch REAL NOT NULL,
        dinner REAL NOT NULL,
        snack REAL NOT NULL,
        total REAL NOT NULL,
        weight REAL
      )
    ''');
  }

  // ================================
  // TRANSACTIONS CRUD
  // ================================

  Future<void> insertTransaction(Transaction t) async {
    final db = await database;
    await db.insert('transactions', {
      'id': t.id,
      'title': t.title,
      'category': t.category.name,
      'amount': t.amount,
      'date': t.date.toIso8601String(),
    });
  }

  Future<List<Transaction>> getAllTransactions() async {
    final db = await database;
    final maps = await db.query('transactions', orderBy: 'date DESC');
    return maps.map((m) => Transaction(
      id: m['id'] as String,
      title: m['title'] as String,
      category: ExpenseCategory.values.firstWhere((e) => e.name == m['category']),
      amount: m['amount'] as double,
      date: DateTime.parse(m['date'] as String),
    )).toList();
  }

  Future<void> updateTransaction(Transaction t) async {
    final db = await database;
    await db.update('transactions', {
      'title': t.title,
      'category': t.category.name,
      'amount': t.amount,
      'date': t.date.toIso8601String(),
    }, where: 'id = ?', whereArgs: [t.id]);
  }

  Future<void> deleteTransaction(String id) async {
    final db = await database;
    await db.delete('transactions', where: 'id = ?', whereArgs: [id]);
  }

  // ================================
  // RUN LOGS CRUD
  // ================================

  Future<void> insertRunLog(RunLog r) async {
    final db = await database;
    await db.insert('run_logs', {
      'id': r.id,
      'distanceInKm': r.distanceInKm,
      'durationInMinutes': r.durationInMinutes,
      'pace': r.pace,
      'avgHeartRate': r.avgHeartRate,
      'date': r.date.toIso8601String(),
    });
  }

  Future<List<RunLog>> getAllRunLogs() async {
    final db = await database;
    final maps = await db.query('run_logs', orderBy: 'date DESC');
    return maps.map((m) => RunLog(
      id: m['id'] as String,
      distanceInKm: m['distanceInKm'] as double,
      durationInMinutes: m['durationInMinutes'] as int,
      pace: m['pace'] as String,
      avgHeartRate: m['avgHeartRate'] as int,
      date: DateTime.parse(m['date'] as String),
    )).toList();
  }

  Future<void> updateRunLog(RunLog r) async {
    final db = await database;
    await db.update('run_logs', {
      'distanceInKm': r.distanceInKm,
      'durationInMinutes': r.durationInMinutes,
      'pace': r.pace,
      'avgHeartRate': r.avgHeartRate,
      'date': r.date.toIso8601String(),
    }, where: 'id = ?', whereArgs: [r.id]);
  }

  Future<void> deleteRunLog(String id) async {
    final db = await database;
    await db.delete('run_logs', where: 'id = ?', whereArgs: [id]);
  }

  // ================================
  // CALORIE RECORDS CRUD
  // ================================

  Future<void> insertCalorieRecord(CalorieRecord record) async {
    final db = await database;
    await db.insert('calorie_records', {
      'id': record.id,
      'date': record.date.toIso8601String(),
      'breakfast': record.breakfast,
      'lunch': record.lunch,
      'dinner': record.dinner,
      'snack': record.snack,
      'total': record.total,
      'weight': record.weight,
    });
  }

  Future<List<CalorieRecord>> getAllCalorieRecords() async {
    final db = await database;
    final maps = await db.query('calorie_records', orderBy: 'date ASC');
    return maps.map((m) => CalorieRecord(
      id: m['id'] as String,
      date: DateTime.parse(m['date'] as String),
      breakfast: m['breakfast'] as double,
      lunch: m['lunch'] as double,
      dinner: m['dinner'] as double,
      snack: m['snack'] as double,
      total: m['total'] as double,
      weight: m['weight'] as double?,
    )).toList();
  }

  Future<void> updateCalorieRecord(CalorieRecord record) async {
    final db = await database;
    await db.update('calorie_records', {
      'date': record.date.toIso8601String(),
      'breakfast': record.breakfast,
      'lunch': record.lunch,
      'dinner': record.dinner,
      'snack': record.snack,
      'total': record.total,
      'weight': record.weight,
    }, where: 'id = ?', whereArgs: [record.id]);
  }

  Future<void> deleteCalorieRecord(String id) async {
    final db = await database;
    await db.delete('calorie_records', where: 'id = ?', whereArgs: [id]);
  }
}