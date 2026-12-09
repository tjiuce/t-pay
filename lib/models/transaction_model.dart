import 'package:flutter/material.dart';

enum PaymentStatus {
  initiated('initiated', 'Pending'),
  completed('completed', 'Paid'),
  failed('failed', 'Failed');

  const PaymentStatus(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static PaymentStatus fromDb(String? value) {
    return PaymentStatus.values.firstWhere(
      (s) => s.dbValue == value,
      orElse: () => PaymentStatus.initiated,
    );
  }
}

class TransactionModel {
  const TransactionModel({
    this.id,
    required this.amount,
    this.categoryId,
    required this.categoryName,
    required this.categoryColorValue,
    this.payeeVpa,
    this.payeeName,
    this.note,
    required this.upiApp,
    required this.status,
    required this.createdAt,
  });

  final int? id;
  final double amount;
  final int? categoryId;
  final String categoryName;
  final int categoryColorValue;
  final String? payeeVpa;
  final String? payeeName;
  final String? note;
  final String upiApp;
  final PaymentStatus status;
  final DateTime createdAt;

  Color get categoryColor => Color(categoryColorValue);

  String get displayPayee {
    if (payeeName != null && payeeName!.trim().isNotEmpty) {
      return payeeName!.trim();
    }
    if (payeeVpa != null && payeeVpa!.trim().isNotEmpty) {
      return payeeVpa!.trim();
    }
    return 'UPI Payment';
  }

  TransactionModel copyWith({
    int? id,
    PaymentStatus? status,
  }) {
    return TransactionModel(
      id: id ?? this.id,
      amount: amount,
      categoryId: categoryId,
      categoryName: categoryName,
      categoryColorValue: categoryColorValue,
      payeeVpa: payeeVpa,
      payeeName: payeeName,
      note: note,
      upiApp: upiApp,
      status: status ?? this.status,
      createdAt: createdAt,
    );
  }

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'amount': amount,
        'category_id': categoryId,
        'category_name': categoryName,
        'category_color_value': categoryColorValue,
        'payee_vpa': payeeVpa,
        'payee_name': payeeName,
        'note': note,
        'upi_app': upiApp,
        'status': status.dbValue,
        'created_at': createdAt.millisecondsSinceEpoch,
      };

  factory TransactionModel.fromMap(Map<String, Object?> map) {
    return TransactionModel(
      id: map['id'] as int?,
      amount: (map['amount'] as num).toDouble(),
      categoryId: map['category_id'] as int?,
      categoryName: map['category_name'] as String,
      categoryColorValue: map['category_color_value'] as int,
      payeeVpa: map['payee_vpa'] as String?,
      payeeName: map['payee_name'] as String?,
      note: map['note'] as String?,
      upiApp: map['upi_app'] as String? ?? 'gpay',
      status: PaymentStatus.fromDb(map['status'] as String?),
      createdAt:
          DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
    );
  }
}

class PayeeSummary {
  const PayeeSummary({
    required this.vpa,
    this.name,
    required this.lastUsedAt,
  });

  final String vpa;
  final String? name;
  final DateTime lastUsedAt;

  String get displayLabel =>
      (name != null && name!.trim().isNotEmpty) ? name!.trim() : vpa;
}
