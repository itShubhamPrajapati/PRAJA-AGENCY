part of 'irctc_model.dart';

/// IRCTC Account model representing a wallet account
/// Immutable class with copyWith method for safe data manipulation
class IRCTCAccount {
  final String id;
  final String name;
  final String? bookingId; // IRCTC booking ID
  final String? password; // Encrypted password
  final double balance;
  final double totalSpent;
  final double totalRefund;
  final double totalLoss;
  final double threshold;
  final String currency;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isActive;

  const IRCTCAccount({
    required this.id,
    required this.name,
    this.bookingId,
    this.password,
    this.balance = 0.0,
    this.totalSpent = 0.0,
    this.totalRefund = 0.0,
    this.totalLoss = 0.0,
    this.threshold = 1000.0,
    this.currency = 'INR',
    required this.createdAt,
    required this.updatedAt,
    this.isActive = true,
  });

  /// Create a copy with modified fields
  IRCTCAccount copyWith({
    String? id,
    String? name,
    String? bookingId,
    String? password,
    double? balance,
    double? totalSpent,
    double? totalRefund,
    double? totalLoss,
    double? threshold,
    String? currency,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isActive,
  }) {
    return IRCTCAccount(
      id: id ?? this.id,
      name: name ?? this.name,
      bookingId: bookingId ?? this.bookingId,
      password: password ?? this.password,
      balance: balance ?? this.balance,
      totalSpent: totalSpent ?? this.totalSpent,
      totalRefund: totalRefund ?? this.totalRefund,
      totalLoss: totalLoss ?? this.totalLoss,
      threshold: threshold ?? this.threshold,
      currency: currency ?? this.currency,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isActive: isActive ?? this.isActive,
    );
  }

  /// Create from database map
  factory IRCTCAccount.fromMap(Map<String, dynamic> map) {
    return IRCTCAccount(
      id: map['id'] as String,
      name: map['name'] as String,
      bookingId: map['booking_id'] as String?,
      password: map['password'] as String?,
      balance: (map['balance'] as num).toDouble(),
      totalSpent: (map['total_spent'] as num).toDouble(),
      totalRefund: (map['total_refund'] as num).toDouble(),
      totalLoss: (map['total_loss'] as num).toDouble(),
      threshold: (map['threshold'] as num).toDouble(),
      currency: map['currency'] as String,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(map['updated_at'] as int),
      isActive: (map['is_active'] as int) == 1,
    );
  }

  /// Convert to database map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'booking_id': bookingId,
      'password': password,
      'balance': balance,
      'total_spent': totalSpent,
      'total_refund': totalRefund,
      'total_loss': totalLoss,
      'threshold': threshold,
      'currency': currency,
      'created_at': createdAt.millisecondsSinceEpoch,
      'updated_at': updatedAt.millisecondsSinceEpoch,
      'is_active': isActive ? 1 : 0,
    };
  }

  /// Check if balance is below threshold
  bool get isLowBalance => balance < threshold;

  /// Get formatted balance string
  String get formattedBalance => '₹${balance.toStringAsFixed(2)}';

  /// Get net profit/loss (refunds - losses)
  double get netProfit => totalRefund - totalLoss;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is IRCTCAccount && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    return 'IRCTCAccount(id: $id, name: $name, balance: $balance, currency: $currency)';
  }
}