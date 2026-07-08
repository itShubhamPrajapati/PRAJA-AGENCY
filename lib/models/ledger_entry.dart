import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';

part 'ledger_entry.g.dart';

@HiveType(typeId: 23)
enum LedgerType {
  @HiveField(0) credit,
  @HiveField(1) debit,
}

extension LedgerTypeExtension on LedgerType {
  String get displayName {
    switch (this) {
      case LedgerType.credit:
        return 'Credit';
      case LedgerType.debit:
        return 'Debit';
    }
  }
}

@HiveType(typeId: 24)
class LedgerEntry extends HiveObject {
  @HiveField(0)
  final String id;
  @HiveField(1)
  String customerId;
  @HiveField(2)
  String? ticketId;
  @HiveField(3)
  double amount;
  @HiveField(4)
  LedgerType type;
  @HiveField(5)
  DateTime date;
  @HiveField(6)
  String? description;
  @HiveField(7)
  String ownerId;
  @HiveField(8)
  DateTime createdAt;

  LedgerEntry({
    String? id,
    required this.customerId,
    this.ticketId,
    required this.amount,
    required this.type,
    required this.date,
    this.description,
    this.ownerId = 'guest_user',
    DateTime? createdAt,
  })  : id = id ?? const Uuid().v4(),
        createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'customerId': customerId,
      'ticketId': ticketId,
      'amount': amount,
      'type': type.index,
      'date': date.toIso8601String(),
      'description': description,
      'ownerId': ownerId,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory LedgerEntry.fromMap(Map<String, dynamic> map) {
    return LedgerEntry(
      id: map['id'] as String,
      customerId: map['customerId'] as String,
      ticketId: map['ticketId'] as String?,
      amount: (map['amount'] as num).toDouble(),
      type: LedgerType.values[map['type'] as int],
      date: DateTime.parse(map['date'] as String),
      description: map['description'] as String?,
      ownerId: map['ownerId'] as String? ?? 'guest_user',
      createdAt: map['createdAt'] != null ? DateTime.parse(map['createdAt'] as String) : null,
    );
  }

  Map<String, dynamic> toJson() => toMap();

  factory LedgerEntry.fromJson(Map<String, dynamic> json) => LedgerEntry.fromMap(json);

  LedgerEntry copyWith({
    String? customerId,
    String? ticketId,
    double? amount,
    LedgerType? type,
    DateTime? date,
    String? description,
    String? ownerId,
  }) {
    return LedgerEntry(
      id: id,
      customerId: customerId ?? this.customerId,
      ticketId: ticketId ?? this.ticketId,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      date: date ?? this.date,
      description: description ?? this.description,
      ownerId: ownerId ?? this.ownerId,
      createdAt: createdAt,
    );
  }

  @override
  String toString() {
    return 'LedgerEntry(id: $id, customerId: $customerId, type: ${type.displayName}, amount: $amount, date: $date)';
  }
}