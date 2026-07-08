import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';

part 'booking_id.g.dart';

/// Booking ID model for managing multiple IRCTC booking accounts
/// Extended with wallet functionality for balance tracking
@HiveType(typeId: 9)
class BookingId extends HiveObject {
  @HiveField(0)
  final String id;
  @HiveField(1)
  String name;
  @HiveField(2)
  String bookingId;
  @HiveField(3)
  String password;
  @HiveField(4)
  bool isActive;
  @HiveField(5)
  int ticketCount;
  @HiveField(6)
  double totalEarnings;
  
  // Wallet fields
  @HiveField(7)
  double balance;
  @HiveField(8)
  double totalSpent;
  @HiveField(9)
  double totalRefund;
  @HiveField(10)
  double totalLoss;
  @HiveField(11)
  double threshold;
  @HiveField(12)
  String walletType;
  
  @HiveField(13)
  DateTime createdAt;
  @HiveField(14)
  DateTime updatedAt;

  BookingId({
    String? id,
    required this.name,
    required this.bookingId,
    this.password = '',
    this.isActive = true,
    this.ticketCount = 0,
    this.totalEarnings = 0.0,
    this.balance = 0.0,
    this.totalSpent = 0.0,
    this.totalRefund = 0.0,
    this.totalLoss = 0.0,
    this.threshold = 1000.0,
    this.walletType = 'Main',
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : id = id ?? const Uuid().v4(),
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  // ==================== WALLET HELPERS ====================
  
  /// Check if balance is below threshold
  bool get isLowBalance => balance < threshold;
  
  /// Check if wallet has sufficient balance
  bool hasSufficientBalance(double amount) => balance >= amount;
  
  /// Get formatted balance
  String get formattedBalance => '₹${balance.toStringAsFixed(2)}';
  
  /// Get formatted threshold
  String get formattedThreshold => '₹${threshold.toStringAsFixed(2)}';
  
  /// Calculate available balance (balance minus threshold)
  double get availableBalance => (balance - threshold).clamp(0, double.infinity);
  
  /// Check if wallet can be used for a ticket
  bool get canBookTicket => isActive && balance > 0;
  
  /// Get wallet utilization percentage
  double get utilizationPercentage {
    if (threshold == 0) return 0;
    return ((balance / threshold) * 100).clamp(0, 100);
  }
  
  /// Get status text based on balance
  String get walletStatus {
    if (balance == 0) return 'Empty';
    if (balance < threshold) return 'Low Balance';
    if (balance >= threshold * 2) return 'Healthy';
    return 'Normal';
  }

  /// Get color for status badge based on balance tier
  /// Returns neutral color for 'Normal' status to differentiate from 'Healthy'
  String get statusColorHex {
    if (balance == 0) return '#EF4444';  // Red for Empty
    if (balance < threshold) return '#F59E0B';  // Amber for Low Balance
    if (balance >= threshold * 2) return '#10B981';  // Neon Mint for Healthy
    return '#6B7280';  // Neutral Grey for Normal
  }

  // ==================== SERIALIZATION ====================

  /// Convert booking ID to map for database storage
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'bookingId': bookingId,
      'password': password,
      'isActive': isActive ? 1 : 0,
      'ticketCount': ticketCount,
      'totalEarnings': totalEarnings,
      'balance': balance,
      'totalSpent': totalSpent,
      'totalRefund': totalRefund,
      'totalLoss': totalLoss,
      'threshold': threshold,
      'walletType': walletType,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  /// Create booking ID from database map
  factory BookingId.fromMap(Map<String, dynamic> map) {
    return BookingId(
      id: map['id'] as String,
      name: map['name'] as String,
      bookingId: map['bookingId'] as String,
      password: map['password'] as String? ?? '',
      isActive: (map['isActive'] as int) == 1,
      ticketCount: map['ticketCount'] as int? ?? 0,
      totalEarnings: (map['totalEarnings'] as num?)?.toDouble() ?? 0.0,
      balance: (map['balance'] as num?)?.toDouble() ?? 0.0,
      totalSpent: (map['totalSpent'] as num?)?.toDouble() ?? 0.0,
      totalRefund: (map['totalRefund'] as num?)?.toDouble() ?? 0.0,
      totalLoss: (map['totalLoss'] as num?)?.toDouble() ?? 0.0,
      threshold: (map['threshold'] as num?)?.toDouble() ?? 1000.0,
      walletType: map['walletType'] as String? ?? 'Main',
      createdAt: DateTime.parse(map['createdAt'] as String),
      updatedAt: DateTime.parse(map['updatedAt'] as String),
    );
  }

  /// Create a copy of booking ID with updated fields
  BookingId copyWith({
    String? name,
    String? bookingId,
    String? password,
    bool? isActive,
    int? ticketCount,
    double? totalEarnings,
    double? balance,
    double? totalSpent,
    double? totalRefund,
    double? totalLoss,
    double? threshold,
    String? walletType,
  }) {
    return BookingId(
      id: id,
      name: name ?? this.name,
      bookingId: bookingId ?? this.bookingId,
      password: password ?? this.password,
      isActive: isActive ?? this.isActive,
      ticketCount: ticketCount ?? this.ticketCount,
      totalEarnings: totalEarnings ?? this.totalEarnings,
      balance: balance ?? this.balance,
      totalSpent: totalSpent ?? this.totalSpent,
      totalRefund: totalRefund ?? this.totalRefund,
      totalLoss: totalLoss ?? this.totalLoss,
      threshold: threshold ?? this.threshold,
      walletType: walletType ?? this.walletType,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }
  
  // ==================== WALLET OPERATIONS ====================
  
  /// Create a copy with credit (add money)
  BookingId addMoney(double amount, {String? description}) {
    return copyWith(
      balance: balance + amount.abs(),
      // Update related stats if needed
    );
  }
  
  /// Create a copy with debit (deduct money for ticket booking)
  /// Throws if insufficient balance
  BookingId deductMoney(double amount, {String? ticketId}) {
    if (!hasSufficientBalance(amount)) {
      throw WalletException(
        'Insufficient balance. Required: ₹${amount.toStringAsFixed(2)}, Available: ₹${balance.toStringAsFixed(2)}',
        requiredAmount: amount,
        availableBalance: balance,
      );
    }
    
    return copyWith(
      balance: balance - amount.abs(),
      totalSpent: totalSpent + amount.abs(),
      ticketCount: ticketCount + 1,
    );
  }
  
  /// Create a copy with refund (cancellation)
  BookingId addRefund(double amount, {String? ticketId}) {
    return copyWith(
      balance: balance + amount.abs(),
      totalRefund: totalRefund + amount.abs(),
    );
  }
  
  /// Create a copy with manual adjustment
  /// Positive amount = credit, Negative amount = debit
  BookingId adjust(double amount, {String? description}) {
    final newBalance = balance + amount;
    if (newBalance < 0) {
      throw WalletException(
        'Adjustment would result in negative balance. Adjustment: ₹${amount.toStringAsFixed(2)}, Current: ₹${balance.toStringAsFixed(2)}',
        requiredAmount: amount.abs(),
        availableBalance: balance,
      );
    }
    
    return copyWith(
      balance: newBalance,
    );
  }

  @override
  String toString() {
    return 'BookingId(id: $id, name: $name, bookingId: $bookingId, balance: $balance, status: $walletStatus)';
  }
}

/// Wallet exception for handling errors
class WalletException implements Exception {
  final String message;
  final double? requiredAmount;
  final double? availableBalance;
  
  WalletException(this.message, {this.requiredAmount, this.availableBalance});
  
  @override
  String toString() => 'WalletException: $message';
}
