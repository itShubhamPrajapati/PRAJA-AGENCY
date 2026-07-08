import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';

part 'wallet_transaction.g.dart';

/// Wallet transaction type enum
@HiveType(typeId: 11)
enum WalletTransactionType {
  @HiveField(0) credit,      // Money added to wallet
  @HiveField(1) debit,       // Money deducted from wallet
  @HiveField(2) refund,      // Refund from cancellation
  @HiveField(3) adjustment,  // Manual adjustment
  @HiveField(4) withdraw,    // Withdraw to bank
  @HiveField(5) transfer,    // Transfer to another wallet
}

/// Extension for wallet transaction type display names
extension WalletTransactionTypeExtension on WalletTransactionType {
  String get displayName {
    switch (this) {
      case WalletTransactionType.credit:
        return 'Credit';
      case WalletTransactionType.debit:
        return 'Debit';
      case WalletTransactionType.refund:
        return 'Refund';
      case WalletTransactionType.adjustment:
        return 'Adjustment';
      case WalletTransactionType.withdraw:
        return 'Withdraw';
      case WalletTransactionType.transfer:
        return 'Transfer';
    }
  }
  
  /// Get icon name for the transaction type
  String get iconName {
    switch (this) {
      case WalletTransactionType.credit:
        return 'add_circle';
      case WalletTransactionType.debit:
        return 'remove_circle';
      case WalletTransactionType.refund:
        return 'replay';
      case WalletTransactionType.adjustment:
        return 'tune';
      case WalletTransactionType.withdraw:
        return 'account_balance';
      case WalletTransactionType.transfer:
        return 'swap_horiz';
    }
  }
  
  /// Check if transaction increases balance
  bool get isCredit => this == WalletTransactionType.credit || this == WalletTransactionType.refund;
  
  /// Check if transaction decreases balance
  bool get isDebit => this == WalletTransactionType.debit || this == WalletTransactionType.withdraw || this == WalletTransactionType.transfer;
  
  /// Check if transaction is a ticket booking (debit)
  bool get isTicketBooking => this == WalletTransactionType.debit;
}

/// Wallet transaction model for tracking all wallet changes
/// 
/// Each transaction includes:
/// - type: credit / debit / refund / adjustment
/// - amount: transaction amount
/// - date: when transaction occurred
/// - relatedTicket: optional link to ticket
/// 
/// The balance can always be calculated from these transactions
@HiveType(typeId: 10)
class WalletTransaction extends HiveObject {
  @HiveField(0)
  final String id;
  @HiveField(1)
  String bookingId;           // The wallet/booking ID this transaction belongs to
  @HiveField(2)
  WalletTransactionType type;
  @HiveField(3)
  double amount;
  @HiveField(4)
  double balanceBefore;       // Balance before this transaction
  @HiveField(5)
  double balanceAfter;        // Balance after this transaction
  @HiveField(6)
  String? relatedTicketId;    // Optional ticket ID for ticket-related transactions
  @HiveField(7)
  String? description;        // Description or notes about the transaction
  @HiveField(8)
  String? reference;         // External reference number if any
  @HiveField(9)
  DateTime transactionDate;
  @HiveField(10)
  DateTime createdAt;
  
  // === OWNER FIELD (for multi-user support) ===
  @HiveField(11)
  String ownerId;
  
  WalletTransaction({
    String? id,
    required this.bookingId,
    required this.type,
    required this.amount,
    required this.balanceBefore,
    required this.balanceAfter,
    this.relatedTicketId,
    this.description,
    this.reference,
    DateTime? transactionDate,
    DateTime? createdAt,
    this.ownerId = 'guest_user',
  })  : id = id ?? const Uuid().v4(),
        transactionDate = transactionDate ?? DateTime.now(),
        createdAt = createdAt ?? DateTime.now();
  
  // ==================== HELPERS ====================
  
  /// Check if this is a credit transaction (increases balance)
  bool get isCredit => type.isCredit;
  
  /// Check if this is a debit transaction (decreases balance)
  bool get isDebit => type.isDebit;
  
  /// Get formatted amount with sign
  String get formattedAmount {
    final sign = isCredit ? '+' : '-';
    return '$sign₹${amount.toStringAsFixed(2)}';
  }
  
  /// Get formatted date
  String get formattedDate {
    return '${transactionDate.day}/${transactionDate.month}/${transactionDate.year}';
  }
  
  /// Get formatted date with time
  String get formattedDateTime {
    final date = formattedDate;
    final time = '${transactionDate.hour.toString().padLeft(2, '0')}:${transactionDate.minute.toString().padLeft(2, '0')}';
    return '$date $time';
  }
  
  /// Get description or auto-generated description
  String get displayDescription {
    if (description != null && description!.isNotEmpty) {
      return description!;
    }
    
    switch (type) {
      case WalletTransactionType.credit:
        return 'Money added to wallet';
      case WalletTransactionType.debit:
        return 'Ticket booking deduction';
      case WalletTransactionType.refund:
        return 'Cancellation refund';
      case WalletTransactionType.adjustment:
        return 'Manual adjustment';
      case WalletTransactionType.withdraw:
        return 'Bank withdrawal';
      case WalletTransactionType.transfer:
        return 'Wallet transfer';
    }
  }
  
  // ==================== FACTORY METHODS ====================
  
  /// Create a credit transaction (add money to wallet)
  factory WalletTransaction.credit({
    required String bookingId,
    required double amount,
    required double balanceBefore,
    String? description,
    String? reference,
  }) {
    return WalletTransaction(
      bookingId: bookingId,
      type: WalletTransactionType.credit,
      amount: amount.abs(),
      balanceBefore: balanceBefore,
      balanceAfter: balanceBefore + amount.abs(),
      description: description ?? 'Money added to wallet',
      reference: reference,
    );
  }
  
  /// Create a debit transaction (deduct from wallet for ticket booking)
  factory WalletTransaction.debit({
    required String bookingId,
    required double amount,
    required double balanceBefore,
    String? relatedTicketId,
    String? description,
  }) {
    return WalletTransaction(
      bookingId: bookingId,
      type: WalletTransactionType.debit,
      amount: amount.abs(),
      balanceBefore: balanceBefore,
      balanceAfter: balanceBefore - amount.abs(),
      relatedTicketId: relatedTicketId,
      description: description ?? 'Ticket booking deduction',
    );
  }
  
  /// Create a refund transaction (cancellation refund)
  factory WalletTransaction.refund({
    required String bookingId,
    required double amount,
    required double balanceBefore,
    required String relatedTicketId,
    String? description,
  }) {
    return WalletTransaction(
      bookingId: bookingId,
      type: WalletTransactionType.refund,
      amount: amount.abs(),
      balanceBefore: balanceBefore,
      balanceAfter: balanceBefore + amount.abs(),
      relatedTicketId: relatedTicketId,
      description: description ?? 'Cancellation refund',
    );
  }
  
  /// Create a withdrawal transaction (bank withdrawal)
  factory WalletTransaction.withdraw({
    required String bookingId,
    required double amount,
    required double balanceBefore,
    String? description,
    String? reference,
  }) {
    return WalletTransaction(
      bookingId: bookingId,
      type: WalletTransactionType.withdraw,
      amount: amount.abs(),
      balanceBefore: balanceBefore,
      balanceAfter: balanceBefore - amount.abs(),
      description: description ?? 'Withdrawal to bank account',
      reference: reference,
    );
  }

  /// Create a transfer transaction (wallet to wallet)
  factory WalletTransaction.transfer({
    required String bookingId,
    required double amount,
    required double balanceBefore,
    required bool isOutgoing,
    String? description,
    String? reference,
  }) {
    final type = isOutgoing ? WalletTransactionType.transfer : WalletTransactionType.credit;
    return WalletTransaction(
      bookingId: bookingId,
      type: type,
      amount: amount.abs(),
      balanceBefore: balanceBefore,
      balanceAfter: isOutgoing ? balanceBefore - amount.abs() : balanceBefore + amount.abs(),
      description: description ?? (isOutgoing ? 'Wallet transfer out' : 'Wallet transfer in'),
      reference: reference,
    );
  }

  /// Create a manual adjustment transaction
  factory WalletTransaction.adjustment({
    required String bookingId,
    required double amount,
    required double balanceBefore,
    required String description,
  }) {
    // For adjustment, amount can be positive (increase) or negative (decrease)
    final absAmount = amount.abs();
    final isCredit = amount >= 0;
    
    return WalletTransaction(
      bookingId: bookingId,
      type: WalletTransactionType.adjustment,
      amount: absAmount,
      balanceBefore: balanceBefore,
      balanceAfter: isCredit ? balanceBefore + absAmount : balanceBefore - absAmount,
      description: description,
    );
  }
  
  // ==================== SERIALIZATION ====================
  
  /// Convert transaction to map for database storage
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'bookingId': bookingId,
      'type': type.index,
      'amount': amount,
      'balanceBefore': balanceBefore,
      'balanceAfter': balanceAfter,
      'relatedTicketId': relatedTicketId,
      'description': description,
      'reference': reference,
      'transactionDate': transactionDate.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
    };
  }
  
  /// Create transaction from database map
  factory WalletTransaction.fromMap(Map<String, dynamic> map) {
    return WalletTransaction(
      id: map['id'] as String,
      bookingId: map['bookingId'] as String,
      type: WalletTransactionType.values[map['type'] as int],
      amount: (map['amount'] as num).toDouble(),
      balanceBefore: (map['balanceBefore'] as num).toDouble(),
      balanceAfter: (map['balanceAfter'] as num).toDouble(),
      relatedTicketId: map['relatedTicketId'] as String?,
      description: map['description'] as String?,
      reference: map['reference'] as String?,
      transactionDate: DateTime.parse(map['transactionDate'] as String),
      createdAt: DateTime.parse(map['createdAt'] as String),
    );
  }
  
  /// Create a copy of transaction with updated fields
  WalletTransaction copyWith({
    String? bookingId,
    WalletTransactionType? type,
    double? amount,
    double? balanceBefore,
    double? balanceAfter,
    String? relatedTicketId,
    String? description,
    String? reference,
    DateTime? transactionDate,
  }) {
    return WalletTransaction(
      id: id,
      bookingId: bookingId ?? this.bookingId,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      balanceBefore: balanceBefore ?? this.balanceBefore,
      balanceAfter: balanceAfter ?? this.balanceAfter,
      relatedTicketId: relatedTicketId ?? this.relatedTicketId,
      description: description ?? this.description,
      reference: reference ?? this.reference,
      transactionDate: transactionDate ?? this.transactionDate,
      createdAt: createdAt,
    );
  }
  
  @override
  String toString() {
    return 'WalletTransaction(id: $id, type: ${type.displayName}, amount: $amount, balanceAfter: $balanceAfter)';
  }
}

/// Wallet summary for a booking ID
class WalletSummary {
  final String bookingId;
  final double currentBalance;
  final double totalCredits;
  final double totalDebits;
  final double totalRefunds;
  final int transactionCount;
  final DateTime? lastTransactionDate;
  
  WalletSummary({
    required this.bookingId,
    required this.currentBalance,
    required this.totalCredits,
    required this.totalDebits,
    required this.totalRefunds,
    required this.transactionCount,
    this.lastTransactionDate,
  });
  
  /// Calculate from a list of transactions
  factory WalletSummary.fromTransactions({
    required String bookingId,
    required List<WalletTransaction> transactions,
  }) {
    double totalCredits = 0;
    double totalDebits = 0;
    double totalRefunds = 0;
    
    for (final tx in transactions) {
      if (tx.type == WalletTransactionType.credit) {
        totalCredits += tx.amount;
      } else if (tx.type == WalletTransactionType.debit) {
        totalDebits += tx.amount;
      } else if (tx.type == WalletTransactionType.refund) {
        totalRefunds += tx.amount;
      }
    }
    
    // Current balance is the last transaction's balanceAfter
    final currentBalance = transactions.isNotEmpty 
        ? transactions.last.balanceAfter 
        : 0.0;
    
    return WalletSummary(
      bookingId: bookingId,
      currentBalance: currentBalance,
      totalCredits: totalCredits,
      totalDebits: totalDebits,
      totalRefunds: totalRefunds,
      transactionCount: transactions.length,
      lastTransactionDate: transactions.isNotEmpty ? transactions.last.transactionDate : null,
    );
  }
  
  /// Get net change (credits - debits)
  double get netChange => totalCredits - totalDebits;
  
  /// Check if balance is positive
  bool get hasPositiveBalance => currentBalance > 0;
  
  /// Get formatted balance
  String get formattedBalance => '₹${currentBalance.toStringAsFixed(2)}';
}