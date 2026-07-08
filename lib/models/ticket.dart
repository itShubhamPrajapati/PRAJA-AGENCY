import 'dart:convert';
import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';
import 'passenger.dart';
import 'timeline_event.dart';

part 'ticket.g.dart';

@HiveType(typeId: 2)
enum TicketStatus {
  @HiveField(0) booked,
  @HiveField(1) pendingPayment,
  @HiveField(2) partialPaid,
  @HiveField(3) completed,
  @HiveField(4) cancelled,
}

@HiveType(typeId: 3)
enum IrctcStatus {
  @HiveField(0) cnf,
  @HiveField(1) rac,
  @HiveField(2) wl,
  @HiveField(3) notAvailable,
}

extension IrctcStatusExtension on IrctcStatus {
  String get displayName {
    switch (this) {
      case IrctcStatus.cnf:
        return 'CNF (Confirmed)';
      case IrctcStatus.rac:
        return 'RAC';
      case IrctcStatus.wl:
        return 'WL (Waitlisted)';
      case IrctcStatus.notAvailable:
        return 'N/A';
    }
  }
}

@HiveType(typeId: 4)
enum TicketType {
  @HiveField(0) sleeper,
  @HiveField(1) ac1Tier,
  @HiveField(2) ac2Tier,
  @HiveField(3) ac3Tier,
  @HiveField(4) acChairCar,
  @HiveField(5) sleeperChair,
  @HiveField(6) secondSitting,
  @HiveField(7) general,
}

extension TicketTypeExtension on TicketType {
  String get displayName {
    switch (this) {
      case TicketType.sleeper:
        return 'Sleeper (SL)';
      case TicketType.ac1Tier:
        return 'AC 1 Tier (1A)';
      case TicketType.ac2Tier:
        return 'AC 2 Tier (2A)';
      case TicketType.ac3Tier:
        return 'AC 3 Tier (3A)';
      case TicketType.acChairCar:
        return 'AC Chair Car (CC)';
      case TicketType.sleeperChair:
        return 'Sleeper Chair (SC)';
      case TicketType.secondSitting:
        return 'Second Sitting (2S)';
      case TicketType.general:
        return 'General (GN)';
    }
  }
}

extension TicketStatusExtension on TicketStatus {
  String get displayName {
    switch (this) {
      case TicketStatus.booked:
        return 'Booked';
      case TicketStatus.pendingPayment:
        return 'Pending Payment';
      case TicketStatus.partialPaid:
        return 'Partial Paid';
      case TicketStatus.completed:
        return 'Completed';
      case TicketStatus.cancelled:
        return 'Cancelled';
    }
  }
}

@HiveType(typeId: 5)
class CancellationData {
  @HiveField(0)
  final double refundToCustomer;
  @HiveField(1)
  final double refundFromIRCTC;
  @HiveField(2)
  final DateTime cancelledAt;
  @HiveField(3)
  final String? reason;
  @HiveField(4)
  final String? cancelledBy;
  
  CancellationData({
    required this.refundToCustomer,
    required this.refundFromIRCTC,
    required this.cancelledAt,
    this.reason,
    this.cancelledBy,
  });
  
  Map<String, dynamic> toMap() {
    return {
      'refundToCustomer': refundToCustomer,
      'refundFromIRCTC': refundFromIRCTC,
      'cancelledAt': cancelledAt.toIso8601String(),
      'reason': reason,
      'cancelledBy': cancelledBy,
    };
  }
  
  factory CancellationData.fromMap(Map<String, dynamic> map) {
    return CancellationData(
      refundToCustomer: (map['refundToCustomer'] as num?)?.toDouble() ?? 0.0,
      refundFromIRCTC: (map['refundFromIRCTC'] as num?)?.toDouble() ?? 0.0,
      cancelledAt: DateTime.parse(map['cancelledAt'] as String),
      reason: map['reason'] as String?,
      cancelledBy: map['cancelledBy'] as String?,
    );
  }
  
  CancellationData copyWith({
    double? refundToCustomer,
    double? refundFromIRCTC,
    DateTime? cancelledAt,
    String? reason,
    String? cancelledBy,
  }) {
    return CancellationData(
      refundToCustomer: refundToCustomer ?? this.refundToCustomer,
      refundFromIRCTC: refundFromIRCTC ?? this.refundFromIRCTC,
      cancelledAt: cancelledAt ?? this.cancelledAt,
      reason: reason ?? this.reason,
      cancelledBy: cancelledBy ?? this.cancelledBy,
    );
  }
}

@HiveType(typeId: 1)
class Ticket extends HiveObject {
  @HiveField(0)
  final String id;
  @HiveField(1)
  String customerId;
  @HiveField(2)
  String customerName;
  @HiveField(3)
  String bookingId;
  @HiveField(4)
  DateTime travelDate;
  @HiveField(5)
  String travelTime;
  @HiveField(6)
  String fromStation;
  @HiveField(7)
  String toStation;
  @HiveField(8)
  String pnrNumber;
  @HiveField(9)
  TicketType ticketType;
  @HiveField(10)
  TicketStatus status;
  @HiveField(11)
  IrctcStatus irctcStatus;
  
  @HiveField(12)
  double costPrice;
  
  @HiveField(13)
  double sellingPrice;
  
  @HiveField(14)
  double amountPaid;
  
  @HiveField(15)
  double refundAmount;
  @HiveField(16)
  double refundPending;
  @HiveField(17)
  double refundReceived;
  
  @HiveField(18)
  CancellationData? cancellationData;
  
  @HiveField(19)
  List<TimelineEvent> timelineEvents;
  
  @HiveField(20)
  String notes;
  @HiveField(21)
  List<Passenger> passengers;
  @HiveField(22)
  DateTime createdAt;
  @HiveField(23)
  DateTime updatedAt;
  
  @HiveField(24)
  String ownerId;

  Ticket({
    String? id,
    required this.customerId,
    required this.customerName,
    required this.bookingId,
    required this.travelDate,
    required this.travelTime,
    required this.fromStation,
    required this.toStation,
    required this.pnrNumber,
    this.ticketType = TicketType.sleeper,
    this.status = TicketStatus.booked,
    this.irctcStatus = IrctcStatus.notAvailable,
    this.costPrice = 0.0,
    this.sellingPrice = 0.0,
    this.amountPaid = 0.0,
    this.refundAmount = 0.0,
    this.refundPending = 0.0,
    this.refundReceived = 0.0,
    this.notes = '',
    List<Passenger>? passengers,
    DateTime? createdAt,
    DateTime? updatedAt,
    this.cancellationData,
    List<TimelineEvent>? timelineEvents,
    this.ownerId = 'guest_user',
    // Backward compatibility - mapped to costPrice and sellingPrice
    double? ticketPrice,
    double? customerPaid,
    double? totalAmount,
    double? paidAmount,
  })  : id = id ?? const Uuid().v4(),
        passengers = passengers ?? [],
        timelineEvents = timelineEvents ?? [],
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now() {
    // Apply backward compatibility mappings
    if (ticketPrice != null) costPrice = ticketPrice;
    if (customerPaid != null) amountPaid = customerPaid;
    if (totalAmount != null) sellingPrice = totalAmount;
    if (paidAmount != null) amountPaid = paidAmount;
  }

  double get profit => sellingPrice - costPrice;
  double get pendingAmount => sellingPrice - amountPaid;
  double get totalPending => pendingAmount.clamp(0, double.infinity);
  bool get isFullyPaid => amountPaid >= sellingPrice;
  bool get hasPendingPayment => pendingAmount > 0;
  bool get isCancelled => status == TicketStatus.cancelled;
  bool get hasCancellationData => cancellationData != null;
  bool get hasRefundPending => refundPending > 0 && refundReceived < refundPending;

  // Backward compatibility aliases
  double get ticketPrice => costPrice;
  double get price => sellingPrice;
  double get totalAmount => sellingPrice;
  double get paid => amountPaid;
  double get paidAmount => amountPaid;
  double get customerPaid => amountPaid;
  double get remainingAmount => pendingAmount;
  double get profitAmount => profit;
  bool get hasProfit => profit > 0;
  
  List<TimelineEvent> get sortedTimeline {
    final events = List<TimelineEvent>.from(timelineEvents);
    events.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return events;
  }

  Ticket withPaymentEvent(double amount, String? note) {
    return addTimelineEvent(
      TimelineEventType.paymentAdded,
      description: note ?? 'Payment of ₹${amount.toStringAsFixed(2)}',
      amount: amount,
    );
  }

  double get cancellationProfit {
    if (!isCancelled || cancellationData == null) return 0;
    return amountPaid - costPrice - cancellationData!.refundToCustomer + cancellationData!.refundFromIRCTC;
  }
  
  bool get isCancellationProfit => cancellationProfit >= 0;

  TicketStatus get autoStatus {
    if (status == TicketStatus.cancelled) return TicketStatus.cancelled;
    if (travelDate.isBefore(DateTime.now())) {
      if (amountPaid >= sellingPrice) return TicketStatus.completed;
    }
    if (amountPaid == 0) return TicketStatus.pendingPayment;
    if (amountPaid > 0 && amountPaid < sellingPrice) return TicketStatus.partialPaid;
    if (amountPaid >= sellingPrice) return TicketStatus.booked;
    return TicketStatus.booked;
  }

  Ticket copyWith({
    String? customerId,
    String? customerName,
    String? bookingId,
    DateTime? travelDate,
    String? travelTime,
    String? fromStation,
    String? toStation,
    String? pnrNumber,
    TicketType? ticketType,
    TicketStatus? status,
    IrctcStatus? irctcStatus,
    double? costPrice,
    double? sellingPrice,
    double? amountPaid,
    double? refundAmount,
    double? refundPending,
    double? refundReceived,
    String? notes,
    List<Passenger>? passengers,
    CancellationData? cancellationData,
    bool clearCancellationData = false,
    List<TimelineEvent>? timelineEvents,
    // Backward compatibility
    double? ticketPrice,
    double? customerPaid,
    double? totalAmount,
    double? paidAmount,
  }) {
    final ticket = Ticket(
      id: id,
      customerId: customerId ?? this.customerId,
      customerName: customerName ?? this.customerName,
      bookingId: bookingId ?? this.bookingId,
      travelDate: travelDate ?? this.travelDate,
      travelTime: travelTime ?? this.travelTime,
      fromStation: fromStation ?? this.fromStation,
      toStation: toStation ?? this.toStation,
      pnrNumber: pnrNumber ?? this.pnrNumber,
      ticketType: ticketType ?? this.ticketType,
      status: status ?? this.status,
      irctcStatus: irctcStatus ?? this.irctcStatus,
      costPrice: costPrice ?? ticketPrice ?? this.costPrice,
      sellingPrice: sellingPrice ?? totalAmount ?? this.sellingPrice,
      amountPaid: amountPaid ?? customerPaid ?? this.amountPaid,
      refundAmount: refundAmount ?? this.refundAmount,
      refundPending: refundPending ?? this.refundPending,
      refundReceived: refundReceived ?? this.refundReceived,
      notes: notes ?? this.notes,
      passengers: passengers ?? this.passengers,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
      cancellationData: clearCancellationData ? null : (cancellationData ?? this.cancellationData),
      timelineEvents: timelineEvents ?? this.timelineEvents,
    );
    return ticket;
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'customerId': customerId,
      'customerName': customerName,
      'bookingId': bookingId,
      'travelDate': travelDate.toIso8601String(),
      'travelTime': travelTime,
      'fromStation': fromStation,
      'toStation': toStation,
      'pnrNumber': pnrNumber,
      'ticketType': ticketType.index,
      'status': status.index,
      'irctcStatus': irctcStatus.index,
      'costPrice': costPrice,
      'sellingPrice': sellingPrice,
      'amountPaid': amountPaid,
      'refundAmount': refundAmount,
      'refundPending': refundPending,
      'refundReceived': refundReceived,
      'cancellationData': cancellationData != null ? jsonEncode(cancellationData!.toMap()) : null,
      'notes': notes,
      'passengers': jsonEncode(passengers.map((p) => p.toMap()).toList()),
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'ownerId': ownerId,
    };
  }

  factory Ticket.fromMap(Map<String, dynamic> map) {
    List<Passenger> passengers = [];
    final passengersData = map['passengers'];
    if (passengersData != null && passengersData.toString().isNotEmpty) {
      try {
        final List<dynamic> decoded = jsonDecode(passengersData as String);
        passengers = decoded.map((p) => Passenger.fromMap(p as Map<String, dynamic>)).toList();
      } catch (e) {
        passengers = [];
      }
    }
    
    CancellationData? cancellationData;
    final cancellationDataStr = map['cancellationData'];
    if (cancellationDataStr != null && cancellationDataStr.toString().isNotEmpty) {
      try {
        final decoded = jsonDecode(cancellationDataStr as String);
        cancellationData = CancellationData.fromMap(decoded as Map<String, dynamic>);
      } catch (e) {
        cancellationData = null;
      }
    }
    
    return Ticket(
      id: map['id'] as String,
      customerId: map['customerId'] as String,
      customerName: map['customerName'] as String,
      bookingId: map['bookingId'] as String,
      travelDate: DateTime.parse(map['travelDate'] as String),
      travelTime: map['travelTime'] as String,
      fromStation: map['fromStation'] as String,
      toStation: map['toStation'] as String,
      pnrNumber: map['pnrNumber'] as String,
      ticketType: TicketType.values[map['ticketType'] as int],
      status: TicketStatus.values[map['status'] as int],
      irctcStatus: IrctcStatus.values[map['irctcStatus'] as int? ?? 3],
      costPrice: (map['costPrice'] as num?)?.toDouble() ?? 0.0,
      sellingPrice: (map['sellingPrice'] as num?)?.toDouble() ?? 0.0,
      amountPaid: (map['amountPaid'] as num?)?.toDouble() ?? 0.0,
      refundAmount: (map['refundAmount'] as num?)?.toDouble() ?? 0.0,
      refundPending: (map['refundPending'] as num?)?.toDouble() ?? 0.0,
      refundReceived: (map['refundReceived'] as num?)?.toDouble() ?? 0.0,
      cancellationData: cancellationData,
      notes: map['notes'] as String? ?? '',
      passengers: passengers,
      createdAt: DateTime.parse(map['createdAt'] as String),
      updatedAt: DateTime.parse(map['updatedAt'] as String),
      ownerId: map['ownerId'] as String? ?? 'guest_user',
    );
  }

  Map<String, dynamic> toJson() => toMap();

  factory Ticket.fromJson(Map<String, dynamic> json) => Ticket.fromMap(json);

  int get passengerCount => passengers.length;

  String get passengerNamesDisplay {
    if (passengers.isEmpty) return '';
    if (passengers.length == 1) return passengers.first.name;
    if (passengers.length <= 3) return passengers.map((p) => p.name).join(', ');
    return '${passengers.first.name} +${passengers.length - 1}';
  }

  Ticket cancel({
    required double refundToCustomer,
    required double refundFromIRCTC,
    String? reason,
    String? cancelledBy,
  }) {
    return copyWith(
      status: TicketStatus.cancelled,
      refundAmount: refundToCustomer,
      refundPending: 0,
      refundReceived: refundFromIRCTC,
      cancellationData: CancellationData(
        refundToCustomer: refundToCustomer,
        refundFromIRCTC: refundFromIRCTC,
        cancelledAt: DateTime.now(),
        reason: reason,
        cancelledBy: cancelledBy,
      ),
      notes: notes.isNotEmpty ? '$notes\n[Cancelled] ${reason ?? 'No reason provided'}' : '[Cancelled] ${reason ?? 'No reason provided'}',
    );
  }

  Ticket addTimelineEvent(TimelineEventType type, {String? description, double? amount, Map<String, dynamic>? metadata}) {
    final event = TimelineEvent(type: type, description: description, amount: amount, metadata: metadata);
    return copyWith(timelineEvents: [...timelineEvents, event]);
  }

  Ticket withCreationEvent() {
    if (timelineEvents.any((e) => e.type == TimelineEventType.created)) return this;
    final creationEvent = TimelineEvent(type: TimelineEventType.created, description: 'Ticket booked for ${travelDate.toString().split(' ')[0]}', timestamp: createdAt);
    return copyWith(timelineEvents: [creationEvent]);
  }

  @override
  String toString() {
    return 'Ticket(id: $id, customer: $customerName, PNR: $pnrNumber, status: ${status.displayName}, sellingPrice: $sellingPrice, amountPaid: $amountPaid)';
  }
}