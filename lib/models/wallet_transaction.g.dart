// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'wallet_transaction.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class WalletTransactionAdapter extends TypeAdapter<WalletTransaction> {
  @override
  final int typeId = 10;

  @override
  WalletTransaction read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return WalletTransaction(
      id: fields[0] as String?,
      bookingId: fields[1] as String,
      type: fields[2] as WalletTransactionType,
      amount: fields[3] as double,
      balanceBefore: fields[4] as double,
      balanceAfter: fields[5] as double,
      relatedTicketId: fields[6] as String?,
      description: fields[7] as String?,
      reference: fields[8] as String?,
      transactionDate: fields[9] as DateTime?,
      createdAt: fields[10] as DateTime?,
      ownerId: fields[11] as String,
    );
  }

  @override
  void write(BinaryWriter writer, WalletTransaction obj) {
    writer
      ..writeByte(12)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.bookingId)
      ..writeByte(2)
      ..write(obj.type)
      ..writeByte(3)
      ..write(obj.amount)
      ..writeByte(4)
      ..write(obj.balanceBefore)
      ..writeByte(5)
      ..write(obj.balanceAfter)
      ..writeByte(6)
      ..write(obj.relatedTicketId)
      ..writeByte(7)
      ..write(obj.description)
      ..writeByte(8)
      ..write(obj.reference)
      ..writeByte(9)
      ..write(obj.transactionDate)
      ..writeByte(10)
      ..write(obj.createdAt)
      ..writeByte(11)
      ..write(obj.ownerId);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WalletTransactionAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class WalletTransactionTypeAdapter extends TypeAdapter<WalletTransactionType> {
  @override
  final int typeId = 11;

  @override
  WalletTransactionType read(BinaryReader reader) {
    switch (reader.readByte()) {
      case 0:
        return WalletTransactionType.credit;
      case 1:
        return WalletTransactionType.debit;
      case 2:
        return WalletTransactionType.refund;
      case 3:
        return WalletTransactionType.adjustment;
      case 4:
        return WalletTransactionType.withdraw;
      case 5:
        return WalletTransactionType.transfer;
      default:
        return WalletTransactionType.credit;
    }
  }

  @override
  void write(BinaryWriter writer, WalletTransactionType obj) {
    switch (obj) {
      case WalletTransactionType.credit:
        writer.writeByte(0);
        break;
      case WalletTransactionType.debit:
        writer.writeByte(1);
        break;
      case WalletTransactionType.refund:
        writer.writeByte(2);
        break;
      case WalletTransactionType.adjustment:
        writer.writeByte(3);
        break;
      case WalletTransactionType.withdraw:
        writer.writeByte(4);
        break;
      case WalletTransactionType.transfer:
        writer.writeByte(5);
        break;
    }
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WalletTransactionTypeAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
