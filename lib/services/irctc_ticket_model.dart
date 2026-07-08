import 'package:intl/intl.dart';

/// IRCTC Ticket data model
/// Contains all extracted fields from OCR parsing
/// All fields are nullable for fail-safe operation
class IrctcTicketModel {
  /// PNR Number - 10 digit IRCTC booking number
  /// Example: 1234567890
  final String? pnrNumber;

  /// Source station name
  /// Example: "Lucknow Ne"
  final String? fromStation;

  /// Destination station name  
  /// Example: "New Delhi"
  final String? toStation;

  /// Travel date
  /// Example: DateTime(2026, 5, 27)
  final DateTime? travelDate;

  /// Departure time in 24-hour format
  /// Example: "16:20"
  final String? travelTime;

  /// Ticket class/type
  /// Example: "Sleeper", "3A", "2A", "1A", "CC"
  final String? ticketClass;

  /// Booking status
  /// Example: "CNF", "RAC", "WL"
  final String? ticketStatus;

  /// Total fare amount
  /// Example: 450.00
  final double? totalFare;

  /// Raw text from OCR (for debugging)
  final String? rawText;

  /// Timestamp when parsing was done
  final DateTime? parsedAt;

  IrctcTicketModel({
    this.pnrNumber,
    this.fromStation,
    this.toStation,
    this.travelDate,
    this.travelTime,
    this.ticketClass,
    this.ticketStatus,
    this.totalFare,
    this.rawText,
    DateTime? parsedAt,
  }) : parsedAt = parsedAt ?? DateTime.now();

  /// Check if any meaningful data was extracted
  bool get hasData => pnrNumber != null || fromStation != null || toStation != null;

  /// Check if parsing was successful (at least PNR extracted)
  bool get isValid => pnrNumber != null && pnrNumber!.length == 10;

  /// Get a summary string for debugging
  String get summary {
    return 'PNR: $pnrNumber | From: $fromStation | To: $toStation | '
           'Date: ${travelDate?.format('dd-MMM-yyyy') ?? "N/A"} | '
           'Time: $travelTime | Class: $ticketClass | Status: $ticketStatus | '
           'Fare: ${totalFare != null ? "₹$totalFare" : "N/A"}';
  }

  /// Convert to map for database storage
  Map<String, dynamic> toMap() {
    return {
      'pnrNumber': pnrNumber,
      'fromStation': fromStation,
      'toStation': toStation,
      'travelDate': travelDate?.toIso8601String(),
      'travelTime': travelTime,
      'ticketClass': ticketClass,
      'ticketStatus': ticketStatus,
      'totalFare': totalFare,
      'parsedAt': parsedAt?.toIso8601String(),
    };
  }

  /// Create from map
  factory IrctcTicketModel.fromMap(Map<String, dynamic> map) {
    return IrctcTicketModel(
      pnrNumber: map['pnrNumber'] as String?,
      fromStation: map['fromStation'] as String?,
      toStation: map['toStation'] as String?,
      travelDate: map['travelDate'] != null 
          ? DateTime.tryParse(map['travelDate'] as String) 
          : null,
      travelTime: map['travelTime'] as String?,
      ticketClass: map['ticketClass'] as String?,
      ticketStatus: map['ticketStatus'] as String?,
      totalFare: (map['totalFare'] as num?)?.toDouble(),
      parsedAt: map['parsedAt'] != null 
          ? DateTime.tryParse(map['parsedAt'] as String) 
          : null,
    );
  }

  /// Create a copy with updated fields
  IrctcTicketModel copyWith({
    String? pnrNumber,
    String? fromStation,
    String? toStation,
    DateTime? travelDate,
    String? travelTime,
    String? ticketClass,
    String? ticketStatus,
    double? totalFare,
    String? rawText,
  }) {
    return IrctcTicketModel(
      pnrNumber: pnrNumber ?? this.pnrNumber,
      fromStation: fromStation ?? this.fromStation,
      toStation: toStation ?? this.toStation,
      travelDate: travelDate ?? this.travelDate,
      travelTime: travelTime ?? this.travelTime,
      ticketClass: ticketClass ?? this.ticketClass,
      ticketStatus: ticketStatus ?? this.ticketStatus,
      totalFare: totalFare ?? this.totalFare,
      rawText: rawText ?? this.rawText,
      parsedAt: DateTime.now(),
    );
  }

  @override
  String toString() => 'IrctcTicketModel($summary)';
}

/// Extension for convenient date formatting
extension DateTimeExtension on DateTime {
  String format(String pattern) => DateFormat(pattern).format(this);
}