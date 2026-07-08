// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'customer.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class CustomerAdapter extends TypeAdapter<Customer> {
  @override
  final int typeId = 0;

  @override
  Customer read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Customer(
      id: fields[0] as String?,
      name: fields[1] as String,
      phoneNumber: fields[2] as String,
      aadharNumber: fields[3] as String?,
      dateOfBirth: fields[4] as DateTime?,
      notes: fields[5] as String,
      email: fields[6] as String?,
      customerType: fields[7] as String?,
      totalPaid: fields[8] as double,
      totalPending: fields[9] as double,
      totalRefund: fields[10] as double,
      totalTicketAmount: fields[11] as double,
      totalProfit: fields[12] as double,
      createdAt: fields[13] as DateTime?,
      updatedAt: fields[14] as DateTime?,
      ownerId: fields[15] as String,
    );
  }

  @override
  void write(BinaryWriter writer, Customer obj) {
    writer
      ..writeByte(16)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.name)
      ..writeByte(2)
      ..write(obj.phoneNumber)
      ..writeByte(3)
      ..write(obj.aadharNumber)
      ..writeByte(4)
      ..write(obj.dateOfBirth)
      ..writeByte(5)
      ..write(obj.notes)
      ..writeByte(6)
      ..write(obj.email)
      ..writeByte(7)
      ..write(obj.customerType)
      ..writeByte(8)
      ..write(obj.totalPaid)
      ..writeByte(9)
      ..write(obj.totalPending)
      ..writeByte(10)
      ..write(obj.totalRefund)
      ..writeByte(11)
      ..write(obj.totalTicketAmount)
      ..writeByte(12)
      ..write(obj.totalProfit)
      ..writeByte(13)
      ..write(obj.createdAt)
      ..writeByte(14)
      ..write(obj.updatedAt)
      ..writeByte(15)
      ..write(obj.ownerId);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CustomerAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
