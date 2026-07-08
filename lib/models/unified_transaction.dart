import 'package:uuid/uuid.dart';

/// Unified Transaction Type enum for comprehensive financial tracking
/// Replaces the old AppTransaction types with more detailed categorization
enum UnifiedTransactionType {
  /// Customer pays for a ticket (income)
  booking,

  /// Customer payment received (income)
  payment,

  /// Ticket cancellation - refund to customer (expense)
  cancellation,

  /// Refund given to customer (expense)
  refund,

  /// Money added to agent wallet (credit)
  credit,

  /// Money deducted from agent wallet (debit)
  debit,

  /// Operational expense (expense)
  expense,
}

/// Transaction category for grouping
enum TransactionCategory {
  ticket,
  wallet,
  operational,
  adjustment,
}

/// Unified Transaction model for comprehensive financial tracking
/// This serves as the single source of truth for all financial calculations
class UnifiedTransaction {
  final String id;
  final UnifiedTransactionType type;
  final TransactionCategory category;
  final double amount;
  final String? relatedTicketId;
  final String? customerId;
  final String? customerName;
  final DateTime date;
  final String? notes;
  final String? referenceId;
  final DateTime createdAt;
  final double? balanceAfter;
  final String? bookingId;

  UnifiedTransaction({
    String? id,
    required this.type,
    required this.category,
    required this.amount,
    this.relatedTicketId,
    this.customerId,
    this.customerName,
    required this.date,
    this.notes,
    this.referenceId,
    DateTime? createdAt,
    this.balanceAfter,
    this.bookingId,
  })  : id = id ?? const Uuid().v4(),
        createdAt = createdAt ?? DateTime.now();

  /// Check if transaction is income (positive)
  bool get isIncome => type == UnifiedTransactionType.payment ||
                        type == UnifiedTransactionType.booking ||
                        type == UnifiedTransactionType.credit ||
                        type == UnifiedTransactionType.cancellation;

  /// Check if transaction is expense (negative impact)
  bool get isExpense => type == UnifiedTransactionType.refund ||
                       type == UnifiedTransactionType.debit ||
                       type == UnifiedTransactionType.expense;

  /// Get display name for transaction type
  String get typeDisplayName {
    switch (type) {
      case UnifiedTransactionType.booking:
        return 'Ticket Booking';
      case UnifiedTransactionType.payment:
        return 'Payment';
      case UnifiedTransactionType.cancellation:
        return 'Cancellation';
      case UnifiedTransactionType.refund:
        return 'Refund';
      case UnifiedTransactionType.credit:
        return 'Credit';
      case UnifiedTransactionType.debit:
        return 'Debit';
      case UnifiedTransactionType.expense:
        return 'Expense';
    }
  }

  /// Get signed amount (positive for income, negative for expense)
  double get signedAmount {
    if (isIncome) return amount;
    return -amount.abs();
  }

  /// Convert to map for database storage
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type.index,
      'category': category.index,
      'amount': amount,
      'relatedTicketId': relatedTicketId,
      'customerId': customerId,
      'customerName': customerName,
      'date': date.toIso8601String(),
      'notes': notes,
      'referenceId': referenceId,
      'createdAt': createdAt.toIso8601String(),
      'balanceAfter': balanceAfter,
      'bookingId': bookingId,
    };
  }

  /// Create from database map
  factory UnifiedTransaction.fromMap(Map<String, dynamic> map) {
    return UnifiedTransaction(
      id: map['id'] as String,
      type: UnifiedTransactionType.values[map['type'] as int],
      category: TransactionCategory.values[map['category'] as int],
      amount: (map['amount'] as num).toDouble(),
      relatedTicketId: map['relatedTicketId'] as String?,
      customerId: map['customerId'] as String?,
      customerName: map['customerName'] as String?,
      date: DateTime.parse(map['date'] as String),
      notes: map['notes'] as String?,
      referenceId: map['referenceId'] as String?,
      createdAt: DateTime.parse(map['createdAt'] as String),
      balanceAfter: (map['balanceAfter'] as num?)?.toDouble(),
      bookingId: map['bookingId'] as String?,
    );
  }

  /// Create a copy with updated fields
  UnifiedTransaction copyWith({
    UnifiedTransactionType? type,
    TransactionCategory? category,
    double? amount,
    String? relatedTicketId,
    String? customerId,
    String? customerName,
    DateTime? date,
    String? notes,
    String? referenceId,
    double? balanceAfter,
    String? bookingId,
  }) {
    return UnifiedTransaction(
      id: id,
      type: type ?? this.type,
      category: category ?? this.category,
      amount: amount ?? this.amount,
      relatedTicketId: relatedTicketId ?? this.relatedTicketId,
      customerId: customerId ?? this.customerId,
      customerName: customerName ?? this.customerName,
      date: date ?? this.date,
      notes: notes ?? this.notes,
      referenceId: referenceId ?? this.referenceId,
      createdAt: createdAt,
      balanceAfter: balanceAfter ?? this.balanceAfter,
      bookingId: bookingId ?? this.bookingId,
    );
  }

  @override
  String toString() {
    return 'UnifiedTransaction(id: $id, type: $typeDisplayName, amount: $amount, customer: $customerName)';
  }
}

/// Factory helpers for creating common transaction types
class TransactionFactory {
  /// Create a booking transaction (ticket sold)
  static UnifiedTransaction createBooking({
    required double amount,
    required String ticketId,
    required String customerId,
    String? customerName,
    DateTime? date,
    String? notes,
  }) {
    return UnifiedTransaction(
      type: UnifiedTransactionType.booking,
      category: TransactionCategory.ticket,
      amount: amount,
      relatedTicketId: ticketId,
      customerId: customerId,
      customerName: customerName,
      date: date ?? DateTime.now(),
      notes: notes ?? 'Ticket booking',
    );
  }

  /// Create a payment transaction
  static UnifiedTransaction createPayment({
    required double amount,
    required String ticketId,
    required String customerId,
    String? customerName,
    DateTime? date,
    String? notes,
  }) {
    return UnifiedTransaction(
      type: UnifiedTransactionType.payment,
      category: TransactionCategory.ticket,
      amount: amount,
      relatedTicketId: ticketId,
      customerId: customerId,
      customerName: customerName,
      date: date ?? DateTime.now(),
      notes: notes ?? 'Payment received',
    );
  }

  /// Create a cancellation transaction
  static UnifiedTransaction createCancellation({
    required double amount,
    required String ticketId,
    required String customerId,
    String? customerName,
    required double cancellationFee,
    DateTime? date,
    String? notes,
  }) {
    final netAmount = amount - cancellationFee;
    return UnifiedTransaction(
      type: UnifiedTransactionType.cancellation,
      category: TransactionCategory.ticket,
      amount: netAmount > 0 ? netAmount : 0,
      relatedTicketId: ticketId,
      customerId: customerId,
      customerName: customerName,
      date: date ?? DateTime.now(),
      notes: notes ?? 'Ticket cancelled. Fee: ₹${cancellationFee.toStringAsFixed(2)}',
    );
  }

  /// Create a credit transaction (wallet add)
  static UnifiedTransaction createCredit({
    required double amount,
    required String bookingId,
    double? balanceAfter,
    DateTime? date,
    String? notes,
    String? reference,
  }) {
    return UnifiedTransaction(
      type: UnifiedTransactionType.credit,
      category: TransactionCategory.wallet,
      amount: amount,
      date: date ?? DateTime.now(),
      bookingId: bookingId,
      balanceAfter: balanceAfter,
      notes: notes ?? 'Wallet credit',
      referenceId: reference,
    );
  }

  /// Create a debit transaction (wallet deduct)
  static UnifiedTransaction createDebit({
    required double amount,
    required String bookingId,
    String? ticketId,
    double? balanceAfter,
    DateTime? date,
    String? notes,
  }) {
    return UnifiedTransaction(
      type: UnifiedTransactionType.debit,
      category: TransactionCategory.wallet,
      amount: amount,
      relatedTicketId: ticketId,
      date: date ?? DateTime.now(),
      bookingId: bookingId,
      balanceAfter: balanceAfter,
      notes: notes ?? 'Wallet debit',
    );
  }

  /// Create an expense transaction
  static UnifiedTransaction createExpense({
    required double amount,
    required String category,
    DateTime? date,
    String? notes,
  }) {
    return UnifiedTransaction(
      type: UnifiedTransactionType.expense,
      category: TransactionCategory.operational,
      amount: amount,
      date: date ?? DateTime.now(),
      notes: notes ?? 'Expense: $category',
    );
  }
}