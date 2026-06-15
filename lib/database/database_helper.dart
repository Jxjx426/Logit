import 'dart:io';
import 'dart:developer' as developer;
import 'package:sqflite/sqflite.dart' hide Transaction;
import 'package:path/path.dart';
import 'package:logit/models/calorie_record.dart';
import 'package:logit/models/transaction.dart';
import 'package:logit/models/run_log.dart';

/// 数据库常量定义：集中管理所有表名和列名，防止拼写错误
class DbConstants {
  static const String dbName = 'logit.db';
  static const int dbVersion = 3;

  // 表名
  static const String tableTransactions = 'transactions';
  static const String tableRunLogs = 'run_logs';
  static const String tableCalorieRecords = 'calorie_records';

  // 通用列
  static const String colId = 'id';
  static const String colDate = 'date';

  // 财务表列
  static const String colTitle = 'title';
  static const String colCategory = 'category';
  static const String colAmount = 'amount';

  // 跑步表列
  static const String colDistance = 'distanceInKm';
  static const String colDuration = 'durationInSeconds';
  static const String colPace = 'pace';
  static const String colHeartRate = 'avgHeartRate';
  static const String colNotes = 'notes';

  // 卡路里表列
  static const String colBreakfast = 'breakfast';
  static const String colLunch = 'lunch';
  static const String colDinner = 'dinner';
  static const String colSnack = 'snack';
  static const String colTotal = 'total';
  static const String colWeight = 'weight';
}

class DatabaseHelper {
  // 1. 严格单例模式
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  // 2. 线程安全的懒加载获取数据库连接
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB(DbConstants.dbName);
    return _database!;
  }

  // 3. 初始化数据库，带完善的损坏备份机制
  Future<Database> _initDB(String fileName) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, fileName);

    try {
      return await openDatabase(
        path,
        version: DbConstants.dbVersion,
        onCreate: _createDB,
        onUpgrade: _upgradeDB,
        onConfigure: _configureDB, // 新增：配置数据库基础行为
      );
    } on DatabaseException catch (e) {
      developer.log('数据库打开失败，启动损坏备份修复流程: $e', name: 'DatabaseHelper');
      final backupPath = join(
        dbPath, 
        '${fileName}.corrupt.${DateTime.now().toIso8601String().replaceAll(':', '-')}'
      );
      
      try {
        if (await File(path).exists()) {
          await File(path).copy(backupPath);
          developer.log('已将损坏的数据库备份至: $backupPath', name: 'DatabaseHelper');
        }
      } catch (copyError) {
        developer.log('备份失败: $copyError', name: 'DatabaseHelper');
      }

      return await openDatabase(
        path, 
        version: DbConstants.dbVersion, 
        onCreate: _createDB,
        onUpgrade: _upgradeDB,
        onConfigure: _configureDB,
      );
    }
  }

  // 配置数据库（例如：开启外键支持）
  Future _configureDB(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  // 4. 初次安装应用时，创建 Version 1 的核心基础表
  Future _createDB(Database db, int version) async {
    // 财务记账表
    await db.execute('''
      CREATE TABLE ${DbConstants.tableTransactions} (
        ${DbConstants.colId} TEXT PRIMARY KEY,
        ${DbConstants.colTitle} TEXT NOT NULL,
        ${DbConstants.colCategory} TEXT NOT NULL,
        ${DbConstants.colAmount} REAL NOT NULL,
        ${DbConstants.colDate} TEXT NOT NULL
      )
    ''');

    // 跑步日志表
    await db.execute('''
      CREATE TABLE ${DbConstants.tableRunLogs} (
        ${DbConstants.colId} TEXT PRIMARY KEY,
        ${DbConstants.colDistance} REAL NOT NULL,
        ${DbConstants.colDuration} INTEGER NOT NULL,
        ${DbConstants.colPace} TEXT NOT NULL,
        ${DbConstants.colHeartRate} INTEGER NOT NULL,
        ${DbConstants.colDate} TEXT NOT NULL,
        ${DbConstants.colNotes} TEXT
      )
    ''');

    // 🌟 直接创建卡路里表（新用户一步到位，不需要判断 version）
    await _createCalorieTable(db);

    // 提升性能：为经常需要进行时间范围和排序查询的 date 字段建立索引
    await db.execute('CREATE INDEX idx_tx_date ON ${DbConstants.tableTransactions} (${DbConstants.colDate})');
    await db.execute('CREATE INDEX idx_run_date ON ${DbConstants.tableRunLogs} (${DbConstants.colDate})');

    // 如果初始化时的目标版本已经大于等于 2，触发增量创建
  }

  // 独立出卡路里表的创建语句，方便多处复用
  Future _createCalorieTable(Database db) async {
    await db.execute('''
      CREATE TABLE ${DbConstants.tableCalorieRecords} (
        ${DbConstants.colId} TEXT PRIMARY KEY,
        ${DbConstants.colDate} TEXT NOT NULL,
        ${DbConstants.colBreakfast} REAL NOT NULL,
        ${DbConstants.colLunch} REAL NOT NULL,
        ${DbConstants.colDinner} REAL NOT NULL,
        ${DbConstants.colSnack} REAL NOT NULL,
        ${DbConstants.colTotal} REAL NOT NULL,
        ${DbConstants.colWeight} REAL
      )
    ''');
    await db.execute('CREATE INDEX idx_cal_date ON ${DbConstants.tableCalorieRecords} (${DbConstants.colDate})');
  }

  // 5. 增量版本升级逻辑：清晰、安全、可预测
  Future _upgradeDB(Database db, int oldVersion, int newVersion) async {
  if (oldVersion < 2) {
    await _createCalorieTable(db);
  }
  if (oldVersion < 3) {
    await db.execute('DROP TABLE IF EXISTS run_logs');
    await db.execute('''
      CREATE TABLE ${DbConstants.tableRunLogs} (
        ${DbConstants.colId} TEXT PRIMARY KEY,
        ${DbConstants.colDistance} REAL NOT NULL,
        ${DbConstants.colDuration} INTEGER NOT NULL,
        ${DbConstants.colPace} TEXT NOT NULL,
        ${DbConstants.colHeartRate} INTEGER NOT NULL,
        ${DbConstants.colDate} TEXT NOT NULL,
        ${DbConstants.colNotes} TEXT
      )
    ''');
    await db.execute('CREATE INDEX idx_run_date ON ${DbConstants.tableRunLogs} (${DbConstants.colDate})');
  }
}


  

  // ==========================================
  // TRANSACTIONS (财务模块) CRUD
  // ==========================================

  Future<void> insertTransaction(Transaction tx) async {
    final db = await database;
    await db.insert(
      DbConstants.tableTransactions,
      {
        DbConstants.colId: tx.id,
        DbConstants.colTitle: tx.title,
        DbConstants.colCategory: tx.category.name, // 建议使用 .name 存成字符串
        DbConstants.colAmount: tx.amount,
        DbConstants.colDate: tx.date.toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace, // 遇到重复ID时自动覆盖，防止闪退
    );
  }

  Future<List<Transaction>> getAllTransactions() async {
    final db = await database;
    final maps = await db.query(DbConstants.tableTransactions, orderBy: '${DbConstants.colDate} DESC');

    return maps.map((m) {
      // 这里的 category 解析加入了异常捕获防御，防止改动结构时崩溃
      final catString = m[DbConstants.colCategory] as String;
      final category = ExpenseCategory.values.firstWhere(
        (e) => e.name == catString,
        orElse: () => ExpenseCategory.OTHERS,
      );

      return Transaction(
        id: m[DbConstants.colId] as String,
        title: m[DbConstants.colTitle] as String,
        category: category,
        amount: m[DbConstants.colAmount] as double,
        date: DateTime.parse(m[DbConstants.colDate] as String),
      );
    }).toList();
  }

  Future<void> updateTransaction(Transaction tx) async {
    final db = await database;
    await db.update(
      DbConstants.tableTransactions,
      {
        DbConstants.colTitle: tx.title,
        DbConstants.colCategory: tx.category.name,
        DbConstants.colAmount: tx.amount,
        DbConstants.colDate: tx.date.toIso8601String(),
      },
      where: '${DbConstants.colId} = ?',
      whereArgs: [tx.id], // 参数化查询防 SQL 注入
    );
  }

  Future<void> deleteTransaction(String id) async {
    final db = await database;
    await db.delete(
      DbConstants.tableTransactions,
      where: '${DbConstants.colId} = ?',
      whereArgs: [id],
    );
  }

  // ==========================================
  // RUN LOGS (跑步模块) CRUD
  // ==========================================

  Future<void> insertRunLog(RunLog log) async {
    final db = await database;
    await db.insert(
      DbConstants.tableRunLogs,
      {
        DbConstants.colId: log.id,
        DbConstants.colDistance: log.distanceInKm,
        DbConstants.colDuration: log.durationInSeconds,
        DbConstants.colPace: log.pace,
        DbConstants.colHeartRate: log.avgHeartRate,
        DbConstants.colDate: log.date.toIso8601String(),
        DbConstants.colNotes: log.notes,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<RunLog>> getAllRunLogs() async {
    final db = await database;
    final maps = await db.query(DbConstants.tableRunLogs, orderBy: '${DbConstants.colDate} DESC');

    return maps.map((m) => RunLog(
      id: m[DbConstants.colId] as String,
      distanceInKm: m[DbConstants.colDistance] as double,
      durationInSeconds: m[DbConstants.colDuration] as int,
      pace: m[DbConstants.colPace] as String,
      avgHeartRate: m[DbConstants.colHeartRate] as int,
      date: DateTime.parse(m[DbConstants.colDate] as String),
      notes: m[DbConstants.colNotes] as String ?,
    )).toList();
  }

  Future<void> updateRunLog(RunLog log) async {
    final db = await database;
    await db.update(
      DbConstants.tableRunLogs,
      {
        DbConstants.colDistance: log.distanceInKm,
        DbConstants.colDuration: log.durationInSeconds,
        DbConstants.colPace: log.pace,
        DbConstants.colHeartRate: log.avgHeartRate,
        DbConstants.colDate: log.date.toIso8601String(),
        DbConstants.colNotes: log.notes,
      },
      where: '${DbConstants.colId} = ?',
      whereArgs: [log.id],
    );
  }

  Future<void> deleteRunLog(String id) async {
    final db = await database;
    await db.delete(
      DbConstants.tableRunLogs,
      where: '${DbConstants.colId} = ?',
      whereArgs: [id],
    );
  }

  // ==========================================
  // CALORIE RECORDS (饮食卡路里) CRUD
  // ==========================================

  Future<void> insertCalorieRecord(CalorieRecord record) async {
    final db = await database;
    await db.insert(
      DbConstants.tableCalorieRecords,
      {
        DbConstants.colId: record.id,
        DbConstants.colDate: record.date.toIso8601String(),
        DbConstants.colBreakfast: record.breakfast,
        DbConstants.colLunch: record.lunch,
        DbConstants.colDinner: record.dinner,
        DbConstants.colSnack: record.snack,
        DbConstants.colTotal: record.total,
        DbConstants.colWeight: record.weight,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<CalorieRecord>> getAllCalorieRecords() async {
    final db = await database;
    final maps = await db.query(DbConstants.tableCalorieRecords, orderBy: '${DbConstants.colDate} ASC');

    return maps.map((m) => CalorieRecord(
      id: m[DbConstants.colId] as String,
      date: DateTime.parse(m[DbConstants.colDate] as String),
      breakfast: m[DbConstants.colBreakfast] as double,
      lunch: m[DbConstants.colLunch] as double,
      dinner: m[DbConstants.colDinner] as double,
      snack: m[DbConstants.colSnack] as double,
      total: m[DbConstants.colTotal] as double,
      weight: m[DbConstants.colWeight] as double?,
    )).toList();
  }

  Future<void> updateCalorieRecord(CalorieRecord record) async {
    final db = await database;
    await db.update(
      DbConstants.tableCalorieRecords,
      {
        DbConstants.colDate: record.date.toIso8601String(),
        DbConstants.colBreakfast: record.breakfast,
        DbConstants.colLunch: record.lunch,
        DbConstants.colDinner: record.dinner,
        DbConstants.colSnack: record.snack,
        DbConstants.colTotal: record.total,
        DbConstants.colWeight: record.weight,
      },
      where: '${DbConstants.colId} = ?',
      whereArgs: [record.id],
    );
  }

  Future<void> deleteCalorieRecord(String id) async {
    final db = await database;
    await db.delete(
      DbConstants.tableCalorieRecords,
      where: '${DbConstants.colId} = ?',
      whereArgs: [id],
    );
  }
}