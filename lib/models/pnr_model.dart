import 'package:intl/intl.dart';

class PnrModel {
  final String pnrNumber;
  final String? sourceStation;
  final String? destinationStation;
  final DateTime? dateOfJourney;
  final String? trainName;
  final String? trainNumber;
  final String? status;
  final List<PassengerInfo>? passengers;
  final String? chartPrepared;
  final String? errorMessage;

  PnrModel({
    required this.pnrNumber,
    this.sourceStation,
    this.destinationStation,
    this.dateOfJourney,
    this.trainName,
    this.trainNumber,
    this.status,
    this.passengers,
    this.chartPrepared,
    this.errorMessage,
  });

  factory PnrModel.fromJson(Map<String, dynamic> json) {
    try {
      // Parse the API response structure
      // The RapidAPI PNR API returns data in different format
      final data = json['data'] ?? json;
      
      return PnrModel(
        pnrNumber: data['pnr'] ?? '',
        sourceStation: data['from_station'] ?? data['source'] ?? data['from'] ?? null,
        destinationStation: data['to_station'] ?? data['destination'] ?? data['to'] ?? null,
        dateOfJourney: _parseDate(data['doj'] ?? data['journey_date'] ?? data['date_of_journey']),
        trainName: data['train_name'] ?? data['train'] ?? null,
        trainNumber: data['train_num'] ?? data['train_number'] ?? null,
        status: data['status'] ?? data['journey_status'] ?? null,
        passengers: _parsePassengers(data['passengers'] ?? data['passenger_status']),
        chartPrepared: data['chart_prepared'] ?? data['chart'] ?? null,
      );
    } catch (e) {
      return PnrModel(
        pnrNumber: '',
        errorMessage: 'Failed to parse PNR data',
      );
    }
  }

  static DateTime? _parseDate(dynamic dateStr) {
    if (dateStr == null) return null;
    
    try {
      // Try multiple date formats
      final formats = [
        'dd-MM-yyyy',
        'dd/MM/yyyy',
        'yyyy-MM-dd',
        'dd MMM yyyy',
      ];
      
      for (final format in formats) {
        try {
          return DateFormat(format).parse(dateStr.toString());
        } catch (_) {
          continue;
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  static List<PassengerInfo>? _parsePassengers(dynamic passengersData) {
    if (passengersData == null) return null;
    
    try {
      if (passengersData is List) {
        return passengersData.map((p) => PassengerInfo.fromJson(p)).toList();
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  bool get isValid => sourceStation != null && destinationStation != null && dateOfJourney != null;

  String get formattedDate {
    if (dateOfJourney == null) return '';
    return DateFormat('dd MMM yyyy').format(dateOfJourney!);
  }

  int get passengerCount => passengers?.length ?? 0;

  PnrModel copyWith({
    String? pnrNumber,
    String? sourceStation,
    String? destinationStation,
    DateTime? dateOfJourney,
    String? trainName,
    String? trainNumber,
    String? status,
    List<PassengerInfo>? passengers,
    String? chartPrepared,
    String? errorMessage,
  }) {
    return PnrModel(
      pnrNumber: pnrNumber ?? this.pnrNumber,
      sourceStation: sourceStation ?? this.sourceStation,
      destinationStation: destinationStation ?? this.destinationStation,
      dateOfJourney: dateOfJourney ?? this.dateOfJourney,
      trainName: trainName ?? this.trainName,
      trainNumber: trainNumber ?? this.trainNumber,
      status: status ?? this.status,
      passengers: passengers ?? this.passengers,
      chartPrepared: chartPrepared ?? this.chartPrepared,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }
}

class PassengerInfo {
  final String? name;
  final String? seatNumber;
  final String? status;
  final String? bookingStatus;
  final String? currentStatus;

  PassengerInfo({
    this.name,
    this.seatNumber,
    this.status,
    this.bookingStatus,
    this.currentStatus,
  });

  factory PassengerInfo.fromJson(Map<String, dynamic> json) {
    return PassengerInfo(
      name: json['name'] ?? json['passenger_name'] ?? null,
      seatNumber: json['seat_number'] ?? json['berth'] ?? json['seat'] ?? null,
      status: json['status'] ?? json['passenger_status'] ?? null,
      bookingStatus: json['booking_status'] ?? null,
      currentStatus: json['current_status'] ?? null,
    );
  }
}

/// PNR API Error types for better error handling
enum PnrErrorType {
  invalidPnr,
  notFound,
  networkError,
  serverError,
  rateLimit,
  unknown,
}

/// Custom exception for PNR service errors
class PnrServiceException implements Exception {
  final String message;
  final PnrErrorType errorType;
  final int? statusCode;

  PnrServiceException({
    required this.message,
    required this.errorType,
    this.statusCode,
  });

  @override
  String toString() => message;
}

/// Result wrapper for API responses
class PnrResult {
  final PnrModel? data;
  final PnrServiceException? error;

  PnrResult.success(this.data) : error = null;
  PnrResult.failure(this.error) : data = null;

  bool get isSuccess => data != null;
  bool get isFailure => error != null;
}