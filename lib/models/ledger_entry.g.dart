// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ledger_entry.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class LedgerEntryAdapter extends TypeAdapter<LedgerEntry> {
  @override
  final int typeId = 24;

  @override
  LedgerEntry read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return LedgerEntry(
      id: fields[0] as String?,
      customerId: fields[1] as String,
      ticketId: fields[2] as String?,
      amount: fields[3] as double,
      type: fields[4] as LedgerType,
      date: fields[5] as DateTime,
      description: fields[6] as String?,
      ownerId: fields[7] as String,
      createdAt: fields[8] as DateTime?,
    );
  }

  @override
  void write(BinaryWriter writer, LedgerEntry obj) {
    writer
      ..writeByte(9)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.customerId)
      ..writeByte(2)
      ..write(obj.ticketId)
      ..writeByte(3)
      ..write(obj.amount)
      ..writeByte(4)
      ..write(obj.type)
      ..writeByte(5)
      ..write(obj.date)
      ..writeByte(6)
      ..write(obj.description)
      ..writeByte(7)
      ..write(obj.ownerId)
      ..writeByte(8)
      ..write(obj.createdAt);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LedgerEntryAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class LedgerTypeAdapter extends TypeAdapter<LedgerType> {
  @override
  final int typeId = 23;

  @override
  LedgerType read(BinaryReader reader) {
    switch (reader.readByte()) {
      case 0:
        return LedgerType.credit;
      case 1:
        return LedgerType.debit;
      default:
        return LedgerType.credit;
    }
  }

  @override
  void write(BinaryWriter writer, LedgerType obj) {
    switch (obj) {
      case LedgerType.credit:
        writer.writeByte(0);
        break;
      case LedgerType.debit:
        writer.writeByte(1);
        break;
    }
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LedgerTypeAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
