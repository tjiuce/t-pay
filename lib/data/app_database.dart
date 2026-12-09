import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/category_model.dart';
import '../models/time_range.dart';
import '../models/transaction_model.dart';
import '../services/upi_service.dart';

class DataStats {
  const DataStats({
    required this.transactionCount,
    required this.categoryCount,
  });

  final int transactionCount;
  final int categoryCount;
}

class AppDatabase {
  AppDatabase({
    this.databaseFactoryOverride,
    this.customDbPath,
  });

  static const String _dbName = 't_pay.db';
  static const int _dbVersion = 1;

  final DatabaseFactory? databaseFactoryOverride;
  final String? customDbPath;

  Database? _db;

  static List<CategoryModel> defaultCategories({DateTime? now}) {
    final timestamp = now ?? DateTime.now();
    return [
      CategoryModel(
        name: 'Food',
        iconKey: 'restaurant',
        colorValue: 0xFFF89540,
        isDefault: true,
        createdAt: timestamp,
      ),
      CategoryModel(
        name: 'Needs',
        iconKey: 'shopping_bag',
        colorValue: 0xFF21918C,
        isDefault: true,
        createdAt: timestamp.add(const Duration(milliseconds: 1)),
      ),
      CategoryModel(
        name: 'Gift',
        iconKey: 'card_giftcard',
        colorValue: 0xFFCC4778,
        isDefault: true,
        createdAt: timestamp.add(const Duration(milliseconds: 2)),
      ),
      CategoryModel(
        name: 'Misc',
        iconKey: 'category',
        colorValue: 0xFF5EC962,
        isDefault: true,
        createdAt: timestamp.add(const Duration(milliseconds: 3)),
      ),
    ];
  }

  Future<Database> get database async {
    if (_db != null && _db!.isOpen) {
      return _db!;
    }
    _db = await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final factory = databaseFactoryOverride ?? databaseFactory;
    final dbPath =
        customDbPath ?? p.join(await factory.getDatabasesPath(), _dbName);

    return factory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: _dbVersion,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: (db, version) async {
          await _createSchema(db);
          await _seedDefaultCategories(db);
        },
      ),
    );
  }

  Future<void> _createSchema(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL UNIQUE COLLATE NOCASE,
        icon_key TEXT NOT NULL,
        color_value INTEGER NOT NULL,
        is_default INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        amount REAL NOT NULL,
        category_id INTEGER NULL,
        category_name TEXT NOT NULL,
        category_color_value INTEGER NOT NULL,
        payee_vpa TEXT NULL,
        payee_name TEXT NULL,
        note TEXT NULL,
        upi_app TEXT NOT NULL DEFAULT 'gpay',
        status TEXT NOT NULL DEFAULT 'initiated',
        created_at INTEGER NOT NULL,
        FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE SET NULL
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_transactions_created_at ON transactions(created_at DESC)',
    );
  }

  Future<void> _seedDefaultCategories(DatabaseExecutor db) async {
    for (final category in defaultCategories()) {
      await db.insert(
        'categories',
        category.toMap(),
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }
  }

  Future<List<CategoryModel>> getCategories() async {
    final db = await database;
    final rows = await db.query(
      'categories',
      orderBy: 'is_default DESC, created_at ASC',
    );
    return rows.map(CategoryModel.fromMap).toList();
  }

  Future<CategoryModel> addCategory({
    required String name,
    required String iconKey,
    required int colorValue,
  }) async {
    final cleaned = UpiService.sanitizeText(name, maxLength: 24);
    if (cleaned == null) {
      throw ArgumentError('Category name cannot be empty.');
    }

    final safeIconKey =
        CategoryIcons.icons.containsKey(iconKey) ? iconKey : 'category';

    final db = await database;
    final existing = await db.query(
      'categories',
      where: 'LOWER(name) = LOWER(?)',
      whereArgs: [cleaned],
      limit: 1,
    );
    if (existing.isNotEmpty) {
      throw StateError('Category "$cleaned" already exists.');
    }

    final category = CategoryModel(
      name: cleaned,
      iconKey: safeIconKey,
      colorValue: colorValue,
      isDefault: false,
      createdAt: DateTime.now(),
    );
    final id = await db.insert('categories', category.toMap());
    return CategoryModel(
      id: id,
      name: category.name,
      iconKey: category.iconKey,
      colorValue: category.colorValue,
      isDefault: category.isDefault,
      createdAt: category.createdAt,
    );
  }

  Future<void> deleteCategory(int categoryId) async {
    final db = await database;
    await db.delete(
      'categories',
      where: 'id = ?',
      whereArgs: [categoryId],
    );
  }

  Future<TransactionModel> insertTransaction(TransactionModel tx) async {
    if (!UpiService.isValidAmount(tx.amount)) {
      throw ArgumentError('Transaction amount must be positive and finite.');
    }
    final db = await database;
    final id = await db.insert('transactions', tx.toMap());
    return tx.copyWith(id: id);
  }

  Future<void> updateTransactionStatus(
    int transactionId,
    PaymentStatus status,
  ) async {
    final db = await database;
    await db.update(
      'transactions',
      {'status': status.dbValue},
      where: 'id = ?',
      whereArgs: [transactionId],
    );
  }

  Future<void> deleteTransaction(int transactionId) async {
    final db = await database;
    await db.delete(
      'transactions',
      where: 'id = ?',
      whereArgs: [transactionId],
    );
  }

  Future<List<TransactionModel>> getTransactions({
    TimeRange range = TimeRange.all,
    DateTime? now,
    bool includeFailed = true,
  }) async {
    final db = await database;
    final since = range.startDate(now ?? DateTime.now());

    final whereClauses = <String>[];
    final whereArgs = <Object?>[];

    if (since != null) {
      whereClauses.add('created_at >= ?');
      whereArgs.add(since.millisecondsSinceEpoch);
    }
    if (!includeFailed) {
      whereClauses.add('status != ?');
      whereArgs.add(PaymentStatus.failed.dbValue);
    }

    final rows = await db.query(
      'transactions',
      where: whereClauses.isEmpty ? null : whereClauses.join(' AND '),
      whereArgs: whereArgs.isEmpty ? null : whereArgs,
      orderBy: 'created_at DESC',
    );
    return rows.map(TransactionModel.fromMap).toList();
  }

  Future<List<PayeeSummary>> getRecentPayees({int limit = 8}) async {
    final db = await database;
    final rows = await db.rawQuery(
      '''
      SELECT
        payee_vpa,
        MAX(payee_name) AS payee_name,
        MAX(created_at) AS last_used_at
      FROM transactions
      WHERE payee_vpa IS NOT NULL AND TRIM(payee_vpa) != ''
      GROUP BY LOWER(payee_vpa)
      ORDER BY last_used_at DESC
      LIMIT ?
      ''',
      [limit],
    );

    return rows
        .map(
          (row) => PayeeSummary(
            vpa: row['payee_vpa'] as String,
            name: row['payee_name'] as String?,
            lastUsedAt: DateTime.fromMillisecondsSinceEpoch(
              row['last_used_at'] as int,
            ),
          ),
        )
        .toList();
  }

  Future<DataStats> getDataStats() async {
    final db = await database;
    final txCount = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM transactions'),
        ) ??
        0;
    final catCount = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM categories'),
        ) ??
        0;
    return DataStats(
      transactionCount: txCount,
      categoryCount: catCount,
    );
  }

  Future<void> deleteAllData({bool reseedDefaults = true}) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('transactions');
      await txn.delete('categories');
      if (reseedDefaults) {
        await _seedDefaultCategories(txn);
      }
    });
  }

  Future<void> close() async {
    if (_db != null && _db!.isOpen) {
      await _db!.close();
      _db = null;
    }
  }
}
