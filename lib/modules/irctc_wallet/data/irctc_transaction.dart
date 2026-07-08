part of 'irctc_model.dart';

/// IRCTC Transaction model representing a wallet transaction
/// Immutable class with copyWith method for safe data manipulation
class IRCTCTransaction {
  final String id;
  final String accountId;
  final IRCTCTransactionType type;
  final double amount;
  final String reason;
  final DateTime date;
  final String? ticketId;
  final double previousBalance;
  final double newBalance;
  final String? referenceNumber;
  final String? notes;
  final bool isReversed;
  final String? reversedByTransactionId;
  final DateTime createdAt;

  const IRCTCTransaction({
    required this.id,
    required this.accountId,
    required this.type,
    required this.amount,
    required this.reason,
    required this.date,
    this.ticketId,
    required this.previousBalance,
    required this.newBalance,
    this.referenceNumber,
    this.notes,
    this.isReversed = false,
    this.reversedByTransactionId,
    required this.createdAt,
  });

  /// Create a copy with modified fields
  IRCTCTransaction copyWith({
    String? id,
    String? accountId,
    IRCTCTransactionType? type,
    double? amount,
    String? reason,
    DateTime? date,
    String? ticketId,
    double? previousBalance,
    double? newBalance,
    String? referenceNumber,
    String? notes,
    bool? isReversed,
    String? reversedByTransactionId,
    DateTime? createdAt,
  }) {
    return IRCTCTransaction(
      id: id ?? this.id,
      accountId: accountId ?? this.accountId,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      reason: reason ?? this.reason,
      date: date ?? this.date,
      ticketId: ticketId ?? this.ticketId,
      previousBalance: previousBalance ?? this.previousBalance,
      newBalance: newBalance ?? this.newBalance,
      referenceNumber: referenceNumber ?? this.referenceNumber,
      notes: notes ?? this.notes,
      isReversed: isReversed ?? this.isReversed,
      reversedByTransactionId: reversedByTransactionId ?? this.reversedByTransactionId,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  /// Create from database map
  factory IRCTCTransaction.fromMap(Map<String, dynamic> map) {
    return IRCTCTransaction(
      id: map['id'] as String,
      accountId: map['account_id'] as String,
      type: IRCTCTransactionTypeExtension.fromString(map['type'] as String),
      amount: (map['amount'] as num).toDouble(),
      reason: map['reason'] as String,
      date: DateTime.fromMillisecondsSinceEpoch(map['date'] as int),
      ticketId: map['ticket_id'] as String?,
      previousBalance: (map['previous_balance'] as num).toDouble(),
      newBalance: (map['new_balance'] as num).toDouble(),
      referenceNumber: map['reference_number'] as String?,
      notes: map['notes'] as String?,
      isReversed: (map['is_reversed'] as int) == 1,
      reversedByTransactionId: map['reversed_by_transaction_id'] as String?,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
    );
  }

  /// Convert to database map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'account_id': accountId,
      'type': type.value,
      'amount': amount,
      'reason': reason,
      'date': date.millisecondsSinceEpoch,
      'ticket_id': ticketId,
      'previous_balance': previousBalance,
      'new_balance': newBalance,
      'reference_number': referenceNumber,
      'notes': notes,
      'is_reversed': isReversed ? 1 : 0,
      'reversed_by_transaction_id': reversedByTransactionId,
      'created_at': createdAt.millisecondsSinceEpoch,
    };
  }

  /// Get formatted amount string
  String get formattedAmount => '₹${amount.toStringAsFixed(2)}';

  /// Get transaction type display name
  String get typeDisplayName {
    switch (type) {
      case IRCTCTransactionType.credit:
        return 'Credit';
      case IRCTCTransactionType.debit:
        return 'Debit';
      case IRCTCTransactionType.loss:
        return 'Loss';
      case IRCTCTransactionType.reverse:
        return 'Reversal';
    }
  }

  /// Get icon for transaction type
  String get typeIcon {
    switch (type) {
      case IRCTCTransactionType.credit:
        return '+';
      case IRCTCTransactionType.debit:
        return '-';
      case IRCTCTransactionType.loss:
        return '!';
      case IRCTCTransactionType.reverse:
        return '↩';
    }
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is IRCTCTransaction && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    return 'IRCTCTransaction(id: $id, type: $type, amount: $amount, reason: $reason)';
  }
}