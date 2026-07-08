import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';

part 'reminder.g.dart';

/// Reminder type enum
@HiveType(typeId: 18)
enum ReminderType {
  @HiveField(0) trainTime,
  @HiveField(1) paymentPending,
  @HiveField(2) refundPending,
  @HiveField(3) custom,
}

/// Reminder time options
@HiveType(typeId: 19)
enum ReminderTime {
  @HiveField(0) oneHour,
  @HiveField(1) sixHours,
  @HiveField(2) oneDay,
}

/// Extension to get display name for reminder time
extension ReminderTimeExtension on ReminderTime {
  String get displayName {
    switch (this) {
      case ReminderTime.oneHour:
        return '1 Hour before';
      case ReminderTime.sixHours:
        return '6 Hours before';
      case ReminderTime.oneDay:
        return '1 Day before';
    }
  }

  Duration get duration {
    switch (this) {
      case ReminderTime.oneHour:
        return const Duration(hours: 1);
      case ReminderTime.sixHours:
        return const Duration(hours: 6);
      case ReminderTime.oneDay:
        return const Duration(days: 1);
    }
  }
}

/// Reminder model for smart notifications
@HiveType(typeId: 20)
class Reminder extends HiveObject {
  @HiveField(0)
  final String id;
  @HiveField(1)
  String ticketId;
  @HiveField(2)
  String customerName;
  @HiveField(3)
  ReminderType type;
  @HiveField(4)
  String title;
  @HiveField(5)
  String body;
  @HiveField(6)
  DateTime reminderTime;
  @HiveField(7)
  bool isTriggered;
  @HiveField(8)
  DateTime createdAt;

  Reminder({
    String? id,
    required this.ticketId,
    required this.customerName,
    required this.type,
    required this.title,
    required this.body,
    required this.reminderTime,
    this.isTriggered = false,
    DateTime? createdAt,
  })  : id = id ?? const Uuid().v4(),
        createdAt = createdAt ?? DateTime.now();

  /// Convert reminder to map for database storage
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'ticketId': ticketId,
      'customerName': customerName,
      'type': type.index,
      'title': title,
      'body': body,
      'reminderTime': reminderTime.toIso8601String(),
      'isTriggered': isTriggered ? 1 : 0,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  /// Create reminder from database map
  factory Reminder.fromMap(Map<String, dynamic> map) {
    return Reminder(
      id: map['id'] as String,
      ticketId: map['ticketId'] as String,
      customerName: map['customerName'] as String,
      type: ReminderType.values[map['type'] as int],
      title: map['title'] as String,
      body: map['body'] as String,
      reminderTime: DateTime.parse(map['reminderTime'] as String),
      isTriggered: (map['isTriggered'] as int) == 1,
      createdAt: DateTime.parse(map['createdAt'] as String),
    );
  }

  /// Create a copy of reminder with updated fields
  Reminder copyWith({
    String? ticketId,
    String? customerName,
    ReminderType? type,
    String? title,
    String? body,
    DateTime? reminderTime,
    bool? isTriggered,
  }) {
    return Reminder(
      id: id,
      ticketId: ticketId ?? this.ticketId,
      customerName: customerName ?? this.customerName,
      type: type ?? this.type,
      title: title ?? this.title,
      body: body ?? this.body,
      reminderTime: reminderTime ?? this.reminderTime,
      isTriggered: isTriggered ?? this.isTriggered,
      createdAt: createdAt,
    );
  }

  @override
  String toString() {
    return 'Reminder(id: $id, title: $title, time: $reminderTime)';
  }
}
