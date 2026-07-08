// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'timeline_event.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class TimelineEventAdapter extends TypeAdapter<TimelineEvent> {
  @override
  final int typeId = 12;

  @override
  TimelineEvent read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return TimelineEvent(
      id: fields[0] as String?,
      type: fields[1] as TimelineEventType,
      timestamp: fields[2] as DateTime?,
      description: fields[3] as String?,
      amount: fields[4] as double?,
      metadata: (fields[5] as Map?)?.cast<String, dynamic>(),
    );
  }

  @override
  void write(BinaryWriter writer, TimelineEvent obj) {
    writer
      ..writeByte(6)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.type)
      ..writeByte(2)
      ..write(obj.timestamp)
      ..writeByte(3)
      ..write(obj.description)
      ..writeByte(4)
      ..write(obj.amount)
      ..writeByte(5)
      ..write(obj.metadata);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TimelineEventAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class TimelineEventTypeAdapter extends TypeAdapter<TimelineEventType> {
  @override
  final int typeId = 13;

  @override
  TimelineEventType read(BinaryReader reader) {
    switch (reader.readByte()) {
      case 0:
        return TimelineEventType.created;
      case 1:
        return TimelineEventType.paymentAdded;
      case 2:
        return TimelineEventType.cancelled;
      case 3:
        return TimelineEventType.refunded;
      case 4:
        return TimelineEventType.statusChanged;
      default:
        return TimelineEventType.created;
    }
  }

  @override
  void write(BinaryWriter writer, TimelineEventType obj) {
    switch (obj) {
      case TimelineEventType.created:
        writer.writeByte(0);
        break;
      case TimelineEventType.paymentAdded:
        writer.writeByte(1);
        break;
      case TimelineEventType.cancelled:
        writer.writeByte(2);
        break;
      case TimelineEventType.refunded:
        writer.writeByte(3);
        break;
      case TimelineEventType.statusChanged:
        writer.writeByte(4);
        break;
    }
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TimelineEventTypeAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
