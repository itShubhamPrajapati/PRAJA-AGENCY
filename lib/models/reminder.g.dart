// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'reminder.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class ReminderAdapter extends TypeAdapter<Reminder> {
  @override
  final int typeId = 20;

  @override
  Reminder read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Reminder(
      id: fields[0] as String?,
      ticketId: fields[1] as String,
      customerName: fields[2] as String,
      type: fields[3] as ReminderType,
      title: fields[4] as String,
      body: fields[5] as String,
      reminderTime: fields[6] as DateTime,
      isTriggered: fields[7] as bool,
      createdAt: fields[8] as DateTime?,
    );
  }

  @override
  void write(BinaryWriter writer, Reminder obj) {
    writer
      ..writeByte(9)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.ticketId)
      ..writeByte(2)
      ..write(obj.customerName)
      ..writeByte(3)
      ..write(obj.type)
      ..writeByte(4)
      ..write(obj.title)
      ..writeByte(5)
      ..write(obj.body)
      ..writeByte(6)
      ..write(obj.reminderTime)
      ..writeByte(7)
      ..write(obj.isTriggered)
      ..writeByte(8)
      ..write(obj.createdAt);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ReminderAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class ReminderTypeAdapter extends TypeAdapter<ReminderType> {
  @override
  final int typeId = 18;

  @override
  ReminderType read(BinaryReader reader) {
    switch (reader.readByte()) {
      case 0:
        return ReminderType.trainTime;
      case 1:
        return ReminderType.paymentPending;
      case 2:
        return ReminderType.refundPending;
      case 3:
        return ReminderType.custom;
      default:
        return ReminderType.trainTime;
    }
  }

  @override
  void write(BinaryWriter writer, ReminderType obj) {
    switch (obj) {
      case ReminderType.trainTime:
        writer.writeByte(0);
        break;
      case ReminderType.paymentPending:
        writer.writeByte(1);
        break;
      case ReminderType.refundPending:
        writer.writeByte(2);
        break;
      case ReminderType.custom:
        writer.writeByte(3);
        break;
    }
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ReminderTypeAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class ReminderTimeAdapter extends TypeAdapter<ReminderTime> {
  @override
  final int typeId = 19;

  @override
  ReminderTime read(BinaryReader reader) {
    switch (reader.readByte()) {
      case 0:
        return ReminderTime.oneHour;
      case 1:
        return ReminderTime.sixHours;
      case 2:
        return ReminderTime.oneDay;
      default:
        return ReminderTime.oneHour;
    }
  }

  @override
  void write(BinaryWriter writer, ReminderTime obj) {
    switch (obj) {
      case ReminderTime.oneHour:
        writer.writeByte(0);
        break;
      case ReminderTime.sixHours:
        writer.writeByte(1);
        break;
      case ReminderTime.oneDay:
        writer.writeByte(2);
        break;
    }
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ReminderTimeAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
