import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';

part 'transaction.g.dart';

/// Transaction type enum
@HiveType(typeId: 17)
enum TransactionType {
  @HiveField(0) ticket,   // Ticket booking - expense (agent pays for ticket)
  @HiveField(1) payment,  // Payment received - income
  @HiveField(2) refund,   // Refund given - expense
}

/// Transaction model for unified accounting
@HiveType(typeId: 16)
class AppTransaction extends HiveObject {
  @HiveField(0)
  final String id;
  @HiveField(1)
  final TransactionType type;
  @HiveField(2)
  final double amount;
  @HiveField(3)
  final DateTime date;
  @HiveField(4)
  final String customerId;
  @HiveField(5)
  final String? customerName;
  @HiveField(6)
  final String? ticketId;
  @HiveField(7)
  final String? note;
  @HiveField(8)
  final DateTime createdAt;

  AppTransaction({
    String? id,
    required this.type,
    required this.amount,
    required this.date,
    required this.customerId,
    this.customerName,
    this.ticketId,
    this.note,
    DateTime? createdAt,
  })  : id = id ?? const Uuid().v4(),
        createdAt = createdAt ?? DateTime.now();

  /// Get display name for transaction type
  String get typeDisplayName {
    switch (type) {
      case TransactionType.ticket:
        return 'Ticket';
      case TransactionType.payment:
        return 'Payment';
      case TransactionType.refund:
        return 'Refund';
    }
  }

  /// Check if transaction is income (payment)
  bool get isIncome => type == TransactionType.payment;

  /// Check if transaction is expense (ticket or refund)
  bool get isExpense => type == TransactionType.ticket || type == TransactionType.refund;

  /// Convert transaction to map for database storage
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type.index,
      'amount': amount,
      'date': date.toIso8601String(),
      'customerId': customerId,
      'customerName': customerName,
      'ticketId': ticketId,
      'note': note,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  /// Create transaction from database map
  factory AppTransaction.fromMap(Map<String, dynamic> map) {
    return AppTransaction(
      id: map['id'] as String,
      type: TransactionType.values[map['type'] as int],
      amount: (map['amount'] as num).toDouble(),
      date: DateTime.parse(map['date'] as String),
      customerId: map['customerId'] as String,
      customerName: map['customerName'] as String?,
      ticketId: map['ticketId'] as String?,
      note: map['note'] as String?,
      createdAt: DateTime.parse(map['createdAt'] as String),
    );
  }

  /// Create a copy with updated fields
  AppTransaction copyWith({
    TransactionType? type,
    double? amount,
    DateTime? date,
    String? customerId,
    String? customerName,
    String? ticketId,
    String? note,
  }) {
    return AppTransaction(
      id: id,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      date: date ?? this.date,
      customerId: customerId ?? this.customerId,
      customerName: customerName ?? this.customerName,
      ticketId: ticketId ?? this.ticketId,
      note: note ?? this.note,
      createdAt: createdAt,
    );
  }

  @override
  String toString() {
    return 'AppTransaction(id: $id, type: $typeDisplayName, amount: $amount, customer: $customerName)';
  }
}
