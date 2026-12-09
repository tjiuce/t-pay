import 'package:flutter/foundation.dart';

import '../data/app_database.dart';
import '../models/category_model.dart';
import '../models/time_range.dart';
import '../models/transaction_model.dart';
import '../services/upi_service.dart';

class CategoryBreakdown {
  const CategoryBreakdown({
    required this.categoryName,
    required this.colorValue,
    required this.totalAmount,
    required this.transactionCount,
    required this.percentage,
  });

  final String categoryName;
  final int colorValue;
  final double totalAmount;
  final int transactionCount;
  final double percentage;
}

class TrendBucket {
  const TrendBucket({
    required this.label,
    required this.amount,
  });

  final String label;
  final double amount;
}

class TPayController extends ChangeNotifier {
  TPayController({
    required AppDatabase database,
    UpiService? upiService,
  })  : _db = database,
        _upiService = upiService ?? UpiService();

  final AppDatabase _db;
  final UpiService _upiService;

  bool _isLoading = true;
  String? _errorMessage;
  List<CategoryModel> _categories = const [];
  int? _selectedCategoryId;
  TimeRange _selectedRange = TimeRange.oneWeek;
  List<TransactionModel> _transactions = const [];
  List<PayeeSummary> _recentPayees = const [];
  UpiAppTarget _preferredApp = UpiAppTarget.gpay;
  bool _includeAmountInUpi = true;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  List<CategoryModel> get categories => _categories;
  int? get selectedCategoryId => _selectedCategoryId;
  TimeRange get selectedRange => _selectedRange;
  List<TransactionModel> get transactions => _transactions;
  List<PayeeSummary> get recentPayees => _recentPayees;
  UpiAppTarget get preferredApp => _preferredApp;
  bool get includeAmountInUpi => _includeAmountInUpi;

  CategoryModel? get selectedCategory {
    if (_categories.isEmpty) return null;
    if (_selectedCategoryId == null) return _categories.first;
    return _categories.firstWhere(
      (c) => c.id == _selectedCategoryId,
      orElse: () => _categories.first,
    );
  }

  List<TransactionModel> get activeSpendTransactions => _transactions
      .where((t) => t.status != PaymentStatus.failed)
      .toList();

  double get totalPaid => activeSpendTransactions.fold<double>(
        0,
        (sum, tx) => sum + tx.amount,
      );

  int get paidCount => activeSpendTransactions.length;

  double get averagePaid => paidCount == 0 ? 0 : totalPaid / paidCount;

  List<CategoryBreakdown> get categoryBreakdowns {
    final active = activeSpendTransactions;
    if (active.isEmpty) return const [];

    final grouped = <String, _MutableCategoryAgg>{};
    for (final tx in active) {
      final key = tx.categoryName.toLowerCase();
      final current = grouped[key];
      if (current == null) {
        grouped[key] = _MutableCategoryAgg(
          name: tx.categoryName,
          colorValue: tx.categoryColorValue,
          total: tx.amount,
          count: 1,
        );
      } else {
        current.total += tx.amount;
        current.count += 1;
      }
    }

    final total = totalPaid;
    final list = grouped.values
        .map(
          (agg) => CategoryBreakdown(
            categoryName: agg.name,
            colorValue: agg.colorValue,
            totalAmount: agg.total,
            transactionCount: agg.count,
            percentage: total > 0 ? (agg.total / total) * 100 : 0,
          ),
        )
        .toList()
      ..sort((a, b) => b.totalAmount.compareTo(a.totalAmount));

    return list;
  }

  List<TrendBucket> buildTrendBuckets({DateTime? now}) {
    final reference = now ?? DateTime.now();
    final active = activeSpendTransactions;

    switch (_selectedRange) {
      case TimeRange.oneDay:
        final labels = ['0-4h', '4-8h', '8-12h', '12-16h', '16-20h', '20-24h'];
        final totals = List<double>.filled(6, 0);
        final windowStart = reference.subtract(const Duration(hours: 24));
        for (final tx in active) {
          final diffHours = tx.createdAt.difference(windowStart).inHours;
          if (diffHours >= 0 && diffHours < 24) {
            final idx = (diffHours ~/ 4).clamp(0, 5);
            totals[idx] += tx.amount;
          }
        }
        return List.generate(
          6,
          (i) => TrendBucket(label: labels[i], amount: totals[i]),
        );

      case TimeRange.oneWeek:
        const weekdayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
        final today = DateTime(reference.year, reference.month, reference.day);
        final totals = List<double>.filled(7, 0);
        final labels = <String>[];
        for (var i = 6; i >= 0; i--) {
          final day = today.subtract(Duration(days: i));
          labels.add(weekdayNames[day.weekday - 1]);
        }
        for (final tx in active) {
          final txDay =
              DateTime(tx.createdAt.year, tx.createdAt.month, tx.createdAt.day);
          final daysAgo = today.difference(txDay).inDays;
          if (daysAgo >= 0 && daysAgo < 7) {
            totals[6 - daysAgo] += tx.amount;
          }
        }
        return List.generate(
          7,
          (i) => TrendBucket(label: labels[i], amount: totals[i]),
        );

      case TimeRange.oneMonth:
        final today = DateTime(reference.year, reference.month, reference.day);
        final totals = List<double>.filled(5, 0);
        final labels = ['D1-6', 'D7-12', 'D13-18', 'D19-24', 'D25-30'];
        for (final tx in active) {
          final txDay =
              DateTime(tx.createdAt.year, tx.createdAt.month, tx.createdAt.day);
          final daysAgo = today.difference(txDay).inDays;
          if (daysAgo >= 0 && daysAgo < 30) {
            final bucketFromStart = ((29 - daysAgo) ~/ 6).clamp(0, 4);
            totals[bucketFromStart] += tx.amount;
          }
        }
        return List.generate(
          5,
          (i) => TrendBucket(label: labels[i], amount: totals[i]),
        );

      case TimeRange.all:
        const months = [
          'Jan',
          'Feb',
          'Mar',
          'Apr',
          'May',
          'Jun',
          'Jul',
          'Aug',
          'Sep',
          'Oct',
          'Nov',
          'Dec',
        ];
        final monthly = <DateTime, double>{};
        for (final tx in active) {
          final key = DateTime(tx.createdAt.year, tx.createdAt.month);
          monthly[key] = (monthly[key] ?? 0) + tx.amount;
        }
        if (monthly.isEmpty) {
          return const [];
        }
        final sortedKeys = monthly.keys.toList()..sort();
        final recentKeys = sortedKeys.length > 6
            ? sortedKeys.sublist(sortedKeys.length - 6)
            : sortedKeys;
        return recentKeys
            .map(
              (k) => TrendBucket(
                label: '${months[k.month - 1]} ${k.year % 100}',
                amount: monthly[k]!,
              ),
            )
            .toList();
    }
  }

  Future<void> initialize() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _reloadAll();
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _reloadAll() async {
    _categories = await _db.getCategories();
    if (_categories.isNotEmpty &&
        (_selectedCategoryId == null ||
            !_categories.any((c) => c.id == _selectedCategoryId))) {
      _selectedCategoryId = _categories.first.id;
    } else if (_categories.isEmpty) {
      _selectedCategoryId = null;
    }

    _transactions = await _db.getTransactions(range: _selectedRange);
    _recentPayees = await _db.getRecentPayees();
  }

  void selectCategory(int categoryId) {
    _selectedCategoryId = categoryId;
    notifyListeners();
  }

  void setPreferredApp(UpiAppTarget target) {
    _preferredApp = target;
    notifyListeners();
  }

  void setIncludeAmountInUpi(bool value) {
    _includeAmountInUpi = value;
    notifyListeners();
  }

  Future<void> setTimeRange(TimeRange range) async {
    _selectedRange = range;
    _transactions = await _db.getTransactions(range: range);
    notifyListeners();
  }

  Future<CategoryModel> addCategory({
    required String name,
    required String iconKey,
    required int colorValue,
  }) async {
    final created = await _db.addCategory(
      name: name,
      iconKey: iconKey,
      colorValue: colorValue,
    );
    _categories = await _db.getCategories();
    _selectedCategoryId = created.id;
    notifyListeners();
    return created;
  }

  Future<void> deleteCategory(int categoryId) async {
    await _db.deleteCategory(categoryId);
    _categories = await _db.getCategories();
    if (_selectedCategoryId == categoryId) {
      _selectedCategoryId = _categories.isNotEmpty ? _categories.first.id : null;
    }
    notifyListeners();
  }

  Future<({TransactionModel transaction, UpiLaunchResult launchResult})>
      recordAndPay({
    required double amount,
    required CategoryModel category,
    required String payeeVpa,
    String? payeeName,
    String? note,
    String? merchantCode,
    String? mode,
    String? orgId,
    String? purpose,
  }) async {
    final cleanVpa = payeeVpa.trim();
    final cleanName = payeeName?.trim();
    final cleanNote = note?.trim();

    final tx = TransactionModel(
      amount: amount,
      categoryId: category.id,
      categoryName: category.name,
      categoryColorValue: category.colorValue,
      payeeVpa: cleanVpa.isEmpty ? null : cleanVpa,
      payeeName: (cleanName == null || cleanName.isEmpty) ? null : cleanName,
      note: (cleanNote == null || cleanNote.isEmpty) ? null : cleanNote,
      upiApp: _preferredApp.id,
      status: PaymentStatus.initiated,
      createdAt: DateTime.now(),
    );

    final savedTx = await _db.insertTransaction(tx);
    await _reloadAll();
    notifyListeners();

    final launchResult = cleanVpa.isEmpty
        ? const UpiLaunchResult(
            launched: false,
            message:
                'Saved locally. Add a UPI ID or scan a QR code next time to open your UPI app.',
          )
        : await _upiService.launchPayment(
            payeeVpa: cleanVpa,
            payeeName: cleanName,
            amount: amount,
            note: (cleanNote == null || cleanNote.isEmpty)
                ? category.name
                : cleanNote,
            merchantCode: merchantCode,
            mode: mode,
            orgId: orgId,
            purpose: purpose,
            target: _preferredApp,
            includeAmount: _includeAmountInUpi,
          );

    return (transaction: savedTx, launchResult: launchResult);
  }

  Future<void> markTransactionStatus(
    int transactionId,
    PaymentStatus status,
  ) async {
    await _db.updateTransactionStatus(transactionId, status);
    await _reloadAll();
    notifyListeners();
  }

  Future<void> deleteTransaction(int transactionId) async {
    await _db.deleteTransaction(transactionId);
    await _reloadAll();
    notifyListeners();
  }

  Future<DataStats> getDataStats() => _db.getDataStats();

  Future<void> wipeAllData() async {
    await _db.deleteAllData(reseedDefaults: true);
    await _reloadAll();
    notifyListeners();
  }
}

class _MutableCategoryAgg {
  _MutableCategoryAgg({
    required this.name,
    required this.colorValue,
    required this.total,
    required this.count,
  });

  final String name;
  final int colorValue;
  double total;
  int count;
}
