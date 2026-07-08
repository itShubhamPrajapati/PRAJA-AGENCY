import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';

part 'payment.g.dart';

/// Payment method enum
@HiveType(typeId: 7)
enum PaymentMethod {
  @HiveField(0) cash,
  @HiveField(1) upi,
  @HiveField(2) bank,
}

/// Extension to get display name for payment method
extension PaymentMethodExtension on PaymentMethod {
  String get displayName {
    switch (this) {
      case PaymentMethod.cash:
        return 'Cash';
      case PaymentMethod.upi:
        return 'UPI';
      case PaymentMethod.bank:
        return 'Bank Transfer';
    }
  }
  
  /// Get icon for payment method
  String get iconName {
    switch (this) {
      case PaymentMethod.cash:
        return 'account_balance_wallet';
      case PaymentMethod.upi:
        return 'qr_code';
      case PaymentMethod.bank:
        return 'account_balance';
    }
  }
}

/// Payment type enum
@HiveType(typeId: 8)
enum PaymentType {
  @HiveField(0) payment,
  @HiveField(1) refund,
}

/// Extension for payment type display
extension PaymentTypeExtension on PaymentType {
  String get displayName {
    switch (this) {
      case PaymentType.payment:
        return 'Payment';
      case PaymentType.refund:
        return 'Refund';
    }
  }
}

/// Payment validation result
class PaymentValidationResult {
  final bool isValid;
  final bool isOverpayment;
  final bool exceedsPending;
  final double overpaymentAmount;
  final double remainingAmount;
  final double pendingAmount;
  final String? warning;
  final String? error;
  
  PaymentValidationResult({
    required this.isValid,
    this.isOverpayment = false,
    this.exceedsPending = false,
    this.overpaymentAmount = 0,
    this.remainingAmount = 0,
    this.pendingAmount = 0,
    this.warning,
    this.error,
  });
  
  /// Check if payment has a warning that needs user confirmation
  bool get hasWarning => warning != null;
  
  /// Check if payment has an error that blocks submission
  bool get hasError => error != null || !isValid;
  
  /// Create a successful result with warning
  factory PaymentValidationResult.withWarning({
    required double remainingAmount,
    required double overpaymentAmount,
    required String warning,
  }) {
    return PaymentValidationResult(
      isValid: true,
      isOverpayment: overpaymentAmount > 0,
      exceedsPending: overpaymentAmount > 0,
      overpaymentAmount: overpaymentAmount,
      remainingAmount: remainingAmount,
      pendingAmount: remainingAmount + overpaymentAmount,
      warning: warning,
    );
  }
  
  /// Create an error result
  factory PaymentValidationResult.error(String error) {
    return PaymentValidationResult(
      isValid: false,
      error: error,
    );
  }
  
  /// Create a successful result without warning
  factory PaymentValidationResult.success() {
    return PaymentValidationResult(isValid: true);
  }
}

/// Payment model for tracking payments and refunds
/// 
/// Each payment includes:
/// - amount: The payment amount
/// - date: When payment was made
/// - paymentMode: Cash, UPI, or Bank Transfer
@HiveType(typeId: 6)
class Payment extends HiveObject {
  @HiveField(0)
  final String id;
  @HiveField(1)
  String ticketId;
  @HiveField(2)
  String customerId;
  @HiveField(3)
  PaymentType paymentType;
  @HiveField(4)
  PaymentMethod method;
  @HiveField(5)
  double amount;
  @HiveField(6)
  String notes;
  @HiveField(7)
  DateTime paymentDate;
  @HiveField(8)
  DateTime createdAt;
  
  Payment({
    String? id,
    required this.ticketId,
    required this.customerId,
    required this.paymentType,
    required this.method,
    required this.amount,
    this.notes = '',
    DateTime? paymentDate,
    DateTime? createdAt,
  })  : id = id ?? const Uuid().v4(),
        paymentDate = paymentDate ?? DateTime.now(),
        createdAt = createdAt ?? DateTime.now();
  
  // ==================== HELPERS ====================
  
  /// Check if this is a payment (not a refund)
  bool get isPayment => paymentType == PaymentType.payment;
  
  /// Check if this is a refund
  bool get isRefund => paymentType == PaymentType.refund;
  
  /// Get display name for the payment method
  String get methodDisplayName => method.displayName;
  
  /// Get formatted amount with currency symbol
  String get formattedAmount => '₹${amount.toStringAsFixed(2)}';
  
  /// Get formatted date
  String get formattedDate {
    return '${paymentDate.day}/${paymentDate.month}/${paymentDate.year}';
  }
  
  /// Get formatted date with time
  String get formattedDateTime {
    final date = formattedDate;
    final time = '${paymentDate.hour.toString().padLeft(2, '0')}:${paymentDate.minute.toString().padLeft(2, '0')}';
    return '$date $time';
  }
  
  // ==================== VALIDATION ====================
  
  /// Validate payment amount
  /// 
  /// [pendingAmount] - The amount still pending on the ticket
  /// [allowOverpayment] - Whether to allow payment exceeding pending amount
  /// 
  /// Returns a [PaymentValidationResult] with validation status and any warnings
  static PaymentValidationResult validate({
    required double amount,
    required double pendingAmount,
    bool allowOverpayment = true,
    double maxOverpaymentThreshold = 100, // Allow ₹100 overpayment by default
  }) {
    // Validate amount is positive
    if (amount <= 0) {
      return PaymentValidationResult.error('Payment amount must be greater than zero');
    }
    
    // Calculate overpayment amount
    final overpaymentAmount = amount - pendingAmount;
    
    // Check if payment exceeds pending amount
    if (amount > pendingAmount) {
      // If overpayment exceeds threshold, require confirmation
      if (overpaymentAmount > maxOverpaymentThreshold) {
        if (!allowOverpayment) {
          return PaymentValidationResult.error(
            'Payment amount (₹${amount.toStringAsFixed(2)}) exceeds pending amount (₹${pendingAmount.toStringAsFixed(2)})'
          );
        }
        
        // Return warning for overpayment
        return PaymentValidationResult.withWarning(
          remainingAmount: pendingAmount,
          overpaymentAmount: overpaymentAmount,
          warning: 'Payment exceeds pending amount by ₹${overpaymentAmount.toStringAsFixed(2)}. This amount will be recorded as profit.',
        );
      }
    }
    
    // Payment is valid
    return PaymentValidationResult.success();
  }
  
  // ==================== SERIALIZATION ====================
  
  /// Convert payment to map for database storage
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'ticketId': ticketId,
      'customerId': customerId,
      'paymentType': paymentType.index,
      'method': method.index,
      'amount': amount,
      'notes': notes,
      'paymentDate': paymentDate.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
    };
  }
  
  /// Create payment from database map
  factory Payment.fromMap(Map<String, dynamic> map) {
    return Payment(
      id: map['id'] as String,
      ticketId: map['ticketId'] as String,
      customerId: map['customerId'] as String,
      paymentType: PaymentType.values[map['paymentType'] as int],
      method: PaymentMethod.values[map['method'] as int],
      amount: (map['amount'] as num).toDouble(),
      notes: map['notes'] as String? ?? '',
      paymentDate: DateTime.parse(map['paymentDate'] as String),
      createdAt: DateTime.parse(map['createdAt'] as String),
    );
  }
  
  /// Create a copy of payment with updated fields
  Payment copyWith({
    String? ticketId,
    String? customerId,
    PaymentType? paymentType,
    PaymentMethod? method,
    double? amount,
    String? notes,
    DateTime? paymentDate,
  }) {
    return Payment(
      id: id,
      ticketId: ticketId ?? this.ticketId,
      customerId: customerId ?? this.customerId,
      paymentType: paymentType ?? this.paymentType,
      method: method ?? this.method,
      amount: amount ?? this.amount,
      notes: notes ?? this.notes,
      paymentDate: paymentDate ?? this.paymentDate,
      createdAt: createdAt,
    );
  }
  
  @override
  String toString() {
    return 'Payment(id: $id, ticketId: $ticketId, amount: $amount, method: ${methodDisplayName}, type: ${paymentType.displayName})';
  }
}

/// Payment summary for a ticket
class PaymentSummary {
  final List<Payment> payments;
  final double totalPaid;
  final double pendingAmount;
  final double profit;
  final int paymentCount;
  
  PaymentSummary({
    required this.payments,
    required this.totalPaid,
    required this.pendingAmount,
    required this.profit,
    required this.paymentCount,
  });
  
  /// Calculate payment summary from a list of payments
  /// 
  /// [payments] - List of all payments for a ticket
  /// [ticketPrice] - The total ticket price
  factory PaymentSummary.calculate({
    required List<Payment> payments,
    required double ticketPrice,
  }) {
    // Filter only payments (not refunds)
    final onlyPayments = payments.where((p) => p.isPayment).toList();
    
    // Calculate total paid
    final totalPaid = onlyPayments.fold(0.0, (sum, p) => sum + p.amount);
    
    // Calculate pending
    final pendingAmount = (ticketPrice - totalPaid).clamp(0.0, double.infinity);
    
    // Calculate profit (when customer paid more than ticket price)
    final profit = (totalPaid - ticketPrice).clamp(0.0, double.infinity);
    
    return PaymentSummary(
      payments: onlyPayments,
      totalPaid: totalPaid,
      pendingAmount: pendingAmount,
      profit: profit,
      paymentCount: onlyPayments.length,
    );
  }
  
  /// Get payments grouped by method
  Map<PaymentMethod, List<Payment>> get paymentsByMethod {
    final grouped = <PaymentMethod, List<Payment>>{};
    for (final payment in payments) {
      grouped.putIfAbsent(payment.method, () => []).add(payment);
    }
    return grouped;
  }
  
  /// Get total amount by payment method
  Map<PaymentMethod, double> get totalByMethod {
    final totals = <PaymentMethod, double>{};
    for (final payment in payments) {
      totals[payment.method] = (totals[payment.method] ?? 0) + payment.amount;
    }
    return totals;
  }
  
  /// Check if ticket is fully paid
  bool get isFullyPaid => pendingAmount == 0;
  
  /// Check if ticket has profit (overpaid)
  bool get hasProfit => profit > 0;
}
