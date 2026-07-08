// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ticket.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class CancellationDataAdapter extends TypeAdapter<CancellationData> {
  @override
  final int typeId = 5;

  @override
  CancellationData read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return CancellationData(
      refundToCustomer: fields[0] as double,
      refundFromIRCTC: fields[1] as double,
      cancelledAt: fields[2] as DateTime,
      reason: fields[3] as String?,
      cancelledBy: fields[4] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, CancellationData obj) {
    writer
      ..writeByte(5)
      ..writeByte(0)
      ..write(obj.refundToCustomer)
      ..writeByte(1)
      ..write(obj.refundFromIRCTC)
      ..writeByte(2)
      ..write(obj.cancelledAt)
      ..writeByte(3)
      ..write(obj.reason)
      ..writeByte(4)
      ..write(obj.cancelledBy);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CancellationDataAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class TicketAdapter extends TypeAdapter<Ticket> {
  @override
  final int typeId = 1;

  @override
  Ticket read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Ticket(
      id: fields[0] as String?,
      customerId: fields[1] as String,
      customerName: fields[2] as String,
      bookingId: fields[3] as String,
      travelDate: fields[4] as DateTime,
      travelTime: fields[5] as String,
      fromStation: fields[6] as String,
      toStation: fields[7] as String,
      pnrNumber: fields[8] as String,
      ticketType: fields[9] as TicketType,
      status: fields[10] as TicketStatus,
      irctcStatus: fields[11] as IrctcStatus,
      costPrice: fields[12] as double,
      sellingPrice: fields[13] as double,
      amountPaid: fields[14] as double,
      refundAmount: fields[15] as double,
      refundPending: fields[16] as double,
      refundReceived: fields[17] as double,
      notes: fields[20] as String,
      passengers: (fields[21] as List?)?.cast<Passenger>(),
      createdAt: fields[22] as DateTime?,
      updatedAt: fields[23] as DateTime?,
      cancellationData: fields[18] as CancellationData?,
      timelineEvents: (fields[19] as List?)?.cast<TimelineEvent>(),
      ownerId: fields[24] as String,
    );
  }

  @override
  void write(BinaryWriter writer, Ticket obj) {
    writer
      ..writeByte(25)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.customerId)
      ..writeByte(2)
      ..write(obj.customerName)
      ..writeByte(3)
      ..write(obj.bookingId)
      ..writeByte(4)
      ..write(obj.travelDate)
      ..writeByte(5)
      ..write(obj.travelTime)
      ..writeByte(6)
      ..write(obj.fromStation)
      ..writeByte(7)
      ..write(obj.toStation)
      ..writeByte(8)
      ..write(obj.pnrNumber)
      ..writeByte(9)
      ..write(obj.ticketType)
      ..writeByte(10)
      ..write(obj.status)
      ..writeByte(11)
      ..write(obj.irctcStatus)
      ..writeByte(12)
      ..write(obj.costPrice)
      ..writeByte(13)
      ..write(obj.sellingPrice)
      ..writeByte(14)
      ..write(obj.amountPaid)
      ..writeByte(15)
      ..write(obj.refundAmount)
      ..writeByte(16)
      ..write(obj.refundPending)
      ..writeByte(17)
      ..write(obj.refundReceived)
      ..writeByte(18)
      ..write(obj.cancellationData)
      ..writeByte(19)
      ..write(obj.timelineEvents)
      ..writeByte(20)
      ..write(obj.notes)
      ..writeByte(21)
      ..write(obj.passengers)
      ..writeByte(22)
      ..write(obj.createdAt)
      ..writeByte(23)
      ..write(obj.updatedAt)
      ..writeByte(24)
      ..write(obj.ownerId);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TicketAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class TicketStatusAdapter extends TypeAdapter<TicketStatus> {
  @override
  final int typeId = 2;

  @override
  TicketStatus read(BinaryReader reader) {
    switch (reader.readByte()) {
      case 0:
        return TicketStatus.booked;
      case 1:
        return TicketStatus.pendingPayment;
      case 2:
        return TicketStatus.partialPaid;
      case 3:
        return TicketStatus.completed;
      case 4:
        return TicketStatus.cancelled;
      default:
        return TicketStatus.booked;
    }
  }

  @override
  void write(BinaryWriter writer, TicketStatus obj) {
    switch (obj) {
      case TicketStatus.booked:
        writer.writeByte(0);
        break;
      case TicketStatus.pendingPayment:
        writer.writeByte(1);
        break;
      case TicketStatus.partialPaid:
        writer.writeByte(2);
        break;
      case TicketStatus.completed:
        writer.writeByte(3);
        break;
      case TicketStatus.cancelled:
        writer.writeByte(4);
        break;
    }
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TicketStatusAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class IrctcStatusAdapter extends TypeAdapter<IrctcStatus> {
  @override
  final int typeId = 3;

  @override
  IrctcStatus read(BinaryReader reader) {
    switch (reader.readByte()) {
      case 0:
        return IrctcStatus.cnf;
      case 1:
        return IrctcStatus.rac;
      case 2:
        return IrctcStatus.wl;
      case 3:
        return IrctcStatus.notAvailable;
      default:
        return IrctcStatus.cnf;
    }
  }

  @override
  void write(BinaryWriter writer, IrctcStatus obj) {
    switch (obj) {
      case IrctcStatus.cnf:
        writer.writeByte(0);
        break;
      case IrctcStatus.rac:
        writer.writeByte(1);
        break;
      case IrctcStatus.wl:
        writer.writeByte(2);
        break;
      case IrctcStatus.notAvailable:
        writer.writeByte(3);
        break;
    }
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is IrctcStatusAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class TicketTypeAdapter extends TypeAdapter<TicketType> {
  @override
  final int typeId = 4;

  @override
  TicketType read(BinaryReader reader) {
    switch (reader.readByte()) {
      case 0:
        return TicketType.sleeper;
      case 1:
        return TicketType.ac1Tier;
      case 2:
        return TicketType.ac2Tier;
      case 3:
        return TicketType.ac3Tier;
      case 4:
        return TicketType.acChairCar;
      case 5:
        return TicketType.sleeperChair;
      case 6:
        return TicketType.secondSitting;
      case 7:
        return TicketType.general;
      default:
        return TicketType.sleeper;
    }
  }

  @override
  void write(BinaryWriter writer, TicketType obj) {
    switch (obj) {
      case TicketType.sleeper:
        writer.writeByte(0);
        break;
      case TicketType.ac1Tier:
        writer.writeByte(1);
        break;
      case TicketType.ac2Tier:
        writer.writeByte(2);
        break;
      case TicketType.ac3Tier:
        writer.writeByte(3);
        break;
      case TicketType.acChairCar:
        writer.writeByte(4);
        break;
      case TicketType.sleeperChair:
        writer.writeByte(5);
        break;
      case TicketType.secondSitting:
        writer.writeByte(6);
        break;
      case TicketType.general:
        writer.writeByte(7);
        break;
    }
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TicketTypeAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
