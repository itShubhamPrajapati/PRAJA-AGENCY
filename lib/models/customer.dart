import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';

part 'customer.g.dart';

/// Customer model for IRCTC ticket agent
/// Stores customer information and ledger details
@HiveType(typeId: 0)
class Customer extends HiveObject {
  @HiveField(0)
  final String id;
  @HiveField(1)
  String name;
  @HiveField(2)
  String phoneNumber;
  @HiveField(3)
  String? aadharNumber;
  @HiveField(4)
  DateTime? dateOfBirth;
  @HiveField(5)
  String notes;
  @HiveField(6)
  String? email;
  @HiveField(7)
  String? customerType;
  @HiveField(8)
  double totalPaid;        // Total amount received from customer
  @HiveField(9)
  double totalPending;     // Total pending amount from customer
  @HiveField(10)
  double totalRefund;      // Total refund given to customer
  @HiveField(11)
  double totalTicketAmount; // Total ticket cost for customer
  @HiveField(12)
  double totalProfit;      // Total profit from this customer
  @HiveField(13)
  DateTime createdAt;
  @HiveField(14)
  DateTime updatedAt;
  
  // === OWNER FIELD (for multi-user support) ===
  @HiveField(15)
  String ownerId;

  Customer({
    String? id,
    required this.name,
    required this.phoneNumber,
    this.aadharNumber,
    this.dateOfBirth,
    this.notes = '',
    this.email,
    this.customerType,
    this.totalPaid = 0.0,
    this.totalPending = 0.0,
    this.totalRefund = 0.0,
    this.totalTicketAmount = 0.0,
    this.totalProfit = 0.0,
    DateTime? createdAt,
    DateTime? updatedAt,
    this.ownerId = 'guest_user',
  })  : id = id ?? const Uuid().v4(),
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  /// Get payment status: 0 = Unpaid, 1 = Partial, 2 = Paid
  int get paymentStatus {
    if (totalPending <= 0) return 2; // Paid
    if (totalPaid <= 0) return 0;   // Unpaid
    return 1;                        // Partial
  }

  /// Get payment status text
  String get paymentStatusText {
    switch (paymentStatus) {
      case 0:
        return 'Unpaid';
      case 1:
        return 'Partial';
      case 2:
        return 'Paid';
      default:
        return 'Unknown';
    }
  }

  /// Check if customer is settled (all payments complete)
  /// Settled = Total Paid >= Total Ticket Amount (or pending <= 0)
  bool get isSettled => totalPending <= 0 || totalPaid >= totalTicketAmount;

  /// Check if customer has pending payments
  bool get hasPending => totalPending > 0;

  /// Check if customer has overpaid (profit for agent)
  bool get hasOverpaid => totalPaid > totalTicketAmount;

  /// Get effective pending (never negative)
  double get effectivePending => totalPending < 0 ? 0 : totalPending;

  /// Get effective profit (includes overpayment)
  double get effectiveProfit {
    if (hasOverpaid) {
      return totalProfit + (totalPaid - totalTicketAmount);
    }
    return totalProfit;
  }

  /// Get ledger status text - "Settled" or "Pending"
  String get ledgerStatus => isSettled ? 'Settled' : 'Pending';

  /// Calculate what customer still owes (positive) or agent owes customer (negative)
  double get netBalance => totalPaid - totalTicketAmount;

  /// Convert customer to map for database storage
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'phoneNumber': phoneNumber,
      'aadharNumber': aadharNumber,
      'dateOfBirth': dateOfBirth?.toIso8601String(),
      'notes': notes,
      'email': email,
      'customerType': customerType,
      'totalPaid': totalPaid,
      'totalPending': totalPending,
      'totalRefund': totalRefund,
      'totalTicketAmount': totalTicketAmount,
      'totalProfit': totalProfit,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'ownerId': ownerId,
    };
  }

  /// Create customer from database map
  factory Customer.fromMap(Map<String, dynamic> map) {
    return Customer(
      id: map['id'] as String,
      name: map['name'] as String,
      phoneNumber: map['phoneNumber'] as String,
      aadharNumber: map['aadharNumber'] as String?,
      dateOfBirth: map['dateOfBirth'] != null ? DateTime.tryParse(map['dateOfBirth'] as String) : null,
      notes: map['notes'] as String? ?? '',
      email: map['email'] as String?,
      customerType: map['customerType'] as String?,
      totalPaid: (map['totalPaid'] as num?)?.toDouble() ?? 0.0,
      totalPending: (map['totalPending'] as num?)?.toDouble() ?? 0.0,
      totalRefund: (map['totalRefund'] as num?)?.toDouble() ?? 0.0,
      totalTicketAmount: (map['totalTicketAmount'] as num?)?.toDouble() ?? 0.0,
      totalProfit: (map['totalProfit'] as num?)?.toDouble() ?? 0.0,
      createdAt: DateTime.parse(map['createdAt'] as String),
      updatedAt: DateTime.parse(map['updatedAt'] as String),
      ownerId: map['ownerId'] as String? ?? 'guest_user',
    );
  }

  Map<String, dynamic> toJson() => toMap();

  factory Customer.fromJson(Map<String, dynamic> json) => Customer.fromMap(json);

  /// Create a copy of customer with updated fields
  Customer copyWith({
    String? name,
    String? phoneNumber,
    String? aadharNumber,
    DateTime? dateOfBirth,
    String? notes,
    String? email,
    String? customerType,
    double? totalPaid,
    double? totalPending,
    double? totalRefund,
    double? totalTicketAmount,
    double? totalProfit,
    String? ownerId,
  }) {
    return Customer(
      id: id,
      name: name ?? this.name,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      aadharNumber: aadharNumber ?? this.aadharNumber,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      notes: notes ?? this.notes,
      email: email ?? this.email,
      customerType: customerType ?? this.customerType,
      totalPaid: totalPaid ?? this.totalPaid,
      totalPending: totalPending ?? this.totalPending,
      totalRefund: totalRefund ?? this.totalRefund,
      totalTicketAmount: totalTicketAmount ?? this.totalTicketAmount,
      totalProfit: totalProfit ?? this.totalProfit,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
      ownerId: ownerId ?? this.ownerId,
    );
  }

  @override
  String toString() {
    return 'Customer(id: $id, name: $name, phone: $phoneNumber)';
  }
}
