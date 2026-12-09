import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:t_pay/data/app_database.dart';
import 'package:t_pay/models/time_range.dart';
import 'package:t_pay/models/transaction_model.dart';

void main() {
  sqfliteFfiInit();

  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(
      databaseFactoryOverride: databaseFactoryFfi,
      customDbPath: inMemoryDatabasePath,
    );
    await db.database;
  });

  tearDown(() async {
    await db.close();
  });

  test('seeds default categories Food, Needs, Gift, Misc', () async {
    final categories = await db.getCategories();
    expect(
      categories.map((c) => c.name).toList(),
      ['Food', 'Needs', 'Gift', 'Misc'],
    );
  });

  test('can add and delete categories while keeping tx category snapshot',
      () async {
    final added = await db.addCategory(
      name: 'Travel',
      iconKey: 'flight',
      colorValue: 0xFF34D399,
    );
    expect(added.id, isNotNull);

    await db.insertTransaction(
      TransactionModel(
        amount: 450,
        categoryId: added.id,
        categoryName: added.name,
        categoryColorValue: added.colorValue,
        payeeVpa: 'metro@sbi',
        upiApp: 'gpay',
        status: PaymentStatus.completed,
        createdAt: DateTime.now(),
      ),
    );

    await db.deleteCategory(added.id!);

    final categories = await db.getCategories();
    expect(categories.any((c) => c.name == 'Travel'), isFalse);

    final txs = await db.getTransactions(range: TimeRange.all);
    expect(txs, hasLength(1));
    expect(txs.first.categoryId, isNull);
    expect(txs.first.categoryName, 'Travel');
  });

  test('filters transactions across 1D, 1W, 1M, All slicers', () async {
    final now = DateTime(2026, 12, 9, 12, 0);
    final categories = await db.getCategories();
    final food = categories.first;

    final timestamps = [
      now.subtract(const Duration(hours: 2)),
      now.subtract(const Duration(days: 3)),
      now.subtract(const Duration(days: 15)),
      now.subtract(const Duration(days: 60)),
    ];

    for (var i = 0; i < timestamps.length; i++) {
      await db.insertTransaction(
        TransactionModel(
          amount: 100.0 * (i + 1),
          categoryId: food.id,
          categoryName: food.name,
          categoryColorValue: food.colorValue,
          upiApp: 'gpay',
          status: PaymentStatus.completed,
          createdAt: timestamps[i],
        ),
      );
    }

    expect(await db.getTransactions(range: TimeRange.oneDay, now: now),
        hasLength(1));
    expect(await db.getTransactions(range: TimeRange.oneWeek, now: now),
        hasLength(2));
    expect(await db.getTransactions(range: TimeRange.oneMonth, now: now),
        hasLength(3));
    expect(await db.getTransactions(range: TimeRange.all, now: now),
        hasLength(4));
  });

  test('deleteAllData wipes transactions and resets default categories',
      () async {
    final custom = await db.addCategory(
      name: 'Gaming',
      iconKey: 'movie',
      colorValue: 0xFFA78BFA,
    );
    await db.insertTransaction(
      TransactionModel(
        amount: 999,
        categoryId: custom.id,
        categoryName: custom.name,
        categoryColorValue: custom.colorValue,
        upiApp: 'gpay',
        status: PaymentStatus.completed,
        createdAt: DateTime.now(),
      ),
    );

    final statsBefore = await db.getDataStats();
    expect(statsBefore.transactionCount, 1);
    expect(statsBefore.categoryCount, 5);

    await db.deleteAllData();

    final statsAfter = await db.getDataStats();
    expect(statsAfter.transactionCount, 0);
    expect(statsAfter.categoryCount, 4);

    final categories = await db.getCategories();
    expect(
      categories.map((c) => c.name).toList(),
      ['Food', 'Needs', 'Gift', 'Misc'],
    );
  });
}
