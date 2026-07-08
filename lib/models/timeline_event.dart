import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';

part 'timeline_event.g.dart';

/// Types of timeline events for tickets
@HiveType(typeId: 13)
enum TimelineEventType {
  @HiveField(0) created,
  @HiveField(1) paymentAdded,
  @HiveField(2) cancelled,
  @HiveField(3) refunded,
  @HiveField(4) statusChanged,
}

/// Extension for timeline event type display names
extension TimelineEventTypeExtension on TimelineEventType {
  String get displayName {
    switch (this) {
      case TimelineEventType.created:
        return 'Ticket Created';
      case TimelineEventType.paymentAdded:
        return 'Payment Added';
      case TimelineEventType.cancelled:
        return 'Ticket Cancelled';
      case TimelineEventType.refunded:
        return 'Refund Processed';
      case TimelineEventType.statusChanged:
        return 'Status Changed';
    }
  }

  String get icon {
    switch (this) {
      case TimelineEventType.created:
        return '🎫';
      case TimelineEventType.paymentAdded:
        return '💰';
      case TimelineEventType.cancelled:
        return '❌';
      case TimelineEventType.refunded:
        return '↩️';
      case TimelineEventType.statusChanged:
        return '🔄';
    }
  }
}

/// Timeline event model for ticket history
@HiveType(typeId: 12)
class TimelineEvent extends HiveObject {
  @HiveField(0)
  final String id;
  @HiveField(1)
  final TimelineEventType type;
  @HiveField(2)
  final DateTime timestamp;
  @HiveField(3)
  final String? description;
  @HiveField(4)
  final double? amount; // For payment/refund events
  @HiveField(5)
  final Map<String, dynamic>? metadata; // Additional data

  TimelineEvent({
    String? id,
    required this.type,
    DateTime? timestamp,
    this.description,
    this.amount,
    this.metadata,
  })  : id = id ?? const Uuid().v4(),
        timestamp = timestamp ?? DateTime.now();

  /// Create a copy with updated fields
  TimelineEvent copyWith({
    TimelineEventType? type,
    DateTime? timestamp,
    String? description,
    double? amount,
    Map<String, dynamic>? metadata,
  }) {
    return TimelineEvent(
      id: id,
      type: type ?? this.type,
      timestamp: timestamp ?? this.timestamp,
      description: description ?? this.description,
      amount: amount ?? this.amount,
      metadata: metadata ?? this.metadata,
    );
  }

  /// Convert to map for storage
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type.index,
      'timestamp': timestamp.toIso8601String(),
      'description': description,
      'amount': amount,
      'metadata': metadata,
    };
  }

  /// Create from map
  factory TimelineEvent.fromMap(Map<String, dynamic> map) {
    return TimelineEvent(
      id: map['id'] as String,
      type: TimelineEventType.values[map['type'] as int],
      timestamp: DateTime.parse(map['timestamp'] as String),
      description: map['description'] as String?,
      amount: (map['amount'] as num?)?.toDouble(),
      metadata: map['metadata'] as Map<String, dynamic>?,
    );
  }

  @override
  String toString() {
    return 'TimelineEvent(id: $id, type: $type, timestamp: $timestamp, amount: $amount)';
  }
}