// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'booking_id.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class BookingIdAdapter extends TypeAdapter<BookingId> {
  @override
  final int typeId = 9;

  @override
  BookingId read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return BookingId(
      id: fields[0] as String?,
      name: fields[1] as String,
      bookingId: fields[2] as String,
      password: fields[3] as String,
      isActive: fields[4] as bool,
      ticketCount: fields[5] as int,
      totalEarnings: fields[6] as double,
      balance: fields[7] as double,
      totalSpent: fields[8] as double,
      totalRefund: fields[9] as double,
      totalLoss: fields[10] as double,
      threshold: fields[11] as double,
      walletType: fields[12] as String,
      createdAt: fields[13] as DateTime?,
      updatedAt: fields[14] as DateTime?,
    );
  }

  @override
  void write(BinaryWriter writer, BookingId obj) {
    writer
      ..writeByte(15)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.name)
      ..writeByte(2)
      ..write(obj.bookingId)
      ..writeByte(3)
      ..write(obj.password)
      ..writeByte(4)
      ..write(obj.isActive)
      ..writeByte(5)
      ..write(obj.ticketCount)
      ..writeByte(6)
      ..write(obj.totalEarnings)
      ..writeByte(7)
      ..write(obj.balance)
      ..writeByte(8)
      ..write(obj.totalSpent)
      ..writeByte(9)
      ..write(obj.totalRefund)
      ..writeByte(10)
      ..write(obj.totalLoss)
      ..writeByte(11)
      ..write(obj.threshold)
      ..writeByte(12)
      ..write(obj.walletType)
      ..writeByte(13)
      ..write(obj.createdAt)
      ..writeByte(14)
      ..write(obj.updatedAt);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BookingIdAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
