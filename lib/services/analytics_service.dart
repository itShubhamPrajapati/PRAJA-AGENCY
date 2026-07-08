import 'dart:isolate';
import 'package:flutter/foundation.dart';
import '../models/models.dart';

/// Data class for analytics calculation input
class AnalyticsInput {
  final List<Map<String, dynamic>> tickets;
  final List<Map<String, dynamic>> payments;
  final List<Map<String, dynamic>> customers;
  final DateTime startDate;
  final DateTime endDate;

  AnalyticsInput({
    required this.tickets,
    required this.payments,
    required this.customers,
    required this.startDate,
    required this.endDate,
  });
}

/// Data class for analytics calculation output
class AnalyticsOutput {
  final int totalTickets;
  final double totalEarnings;
  final double totalProfit;
  final double totalPending;
  final double weeklyEarnings;
  final double monthlyEarnings;
  final int completedTickets;
  final int pendingTickets;
  final int cancelledTickets;
  final List<Map<String, dynamic>> topCustomers;
  final Map<String, double> dailyEarnings;
  final bool isLoading;
  final String? error;

  AnalyticsOutput({
    required this.totalTickets,
    required this.totalEarnings,
    required this.totalProfit,
    required this.totalPending,
    required this.weeklyEarnings,
    required this.monthlyEarnings,
    required this.completedTickets,
    required this.pendingTickets,
    required this.cancelledTickets,
    required this.topCustomers,
    required this.dailyEarnings,
    this.isLoading = false,
    this.error,
  });

  factory AnalyticsOutput.loading() => AnalyticsOutput(
    totalTickets: 0,
    totalEarnings: 0,
    totalProfit: 0,
    totalPending: 0,
    weeklyEarnings: 0,
    monthlyEarnings: 0,
    completedTickets: 0,
    pendingTickets: 0,
    cancelledTickets: 0,
    topCustomers: [],
    dailyEarnings: {},
    isLoading: true,
  );

  factory AnalyticsOutput.error(String message) => AnalyticsOutput(
    totalTickets: 0,
    totalEarnings: 0,
    totalProfit: 0,
    totalPending: 0,
    weeklyEarnings: 0,
    monthlyEarnings: 0,
    completedTickets: 0,
    pendingTickets: 0,
    cancelledTickets: 0,
    topCustomers: [],
    dailyEarnings: {},
    error: message,
  );
}

/// Analytics calculation service with background processing
class AnalyticsService {
  static AnalyticsService? _instance;
  AnalyticsOutput? _cachedOutput;
  DateTime? _lastCalculated;
  String? _lastCacheKey;

  AnalyticsService._();

  static AnalyticsService get instance {
    _instance ??= AnalyticsService._();
    return _instance!;
  }

  String _generateCacheKey(List<Map<String, dynamic>> tickets, DateTime start, DateTime end) {
    return '${tickets.length}_${start.millisecondsSinceEpoch}_${end.millisecondsSinceEpoch}';
  }

  bool _isCacheValid(String cacheKey) {
    if (_cachedOutput == null || _lastCacheKey == null) return false;
    if (_lastCacheKey != cacheKey) return false;
    if (_lastCalculated == null) return false;
    // Cache valid for 30 seconds
    return DateTime.now().difference(_lastCalculated!).inSeconds < 30;
  }

  Future<AnalyticsOutput> calculateAnalytics({
    required List<Ticket> tickets,
    required List<Payment> payments,
    required List<Customer> customers,
    required DateTime startDate,
    required DateTime endDate,
    bool forceRefresh = false,
  }) async {
    // Pre-calculate actual paid amounts from payments collection for each ticket
    final Map<String, double> paidAmountsFromPayments = {};
    for (final payment in payments) {
      final currentPaid = paidAmountsFromPayments[payment.ticketId] ?? 0;
      if (payment.paymentType == PaymentType.payment) {
        paidAmountsFromPayments[payment.ticketId] = currentPaid + payment.amount;
      } else if (payment.paymentType == PaymentType.refund) {
        paidAmountsFromPayments[payment.ticketId] = currentPaid - payment.amount;
      }
    }
    
    // Convert to map for isolate - using recalculated paidAmounts
    final ticketMaps = tickets.map((t) {
      // Use recalculated paid amount from payments, fallback to ticket's paidAmount
      final actualPaid = paidAmountsFromPayments[t.id] ?? t.paidAmount;
      return {
        'id': t.id,
        'customerId': t.customerId,
        'customerName': t.customerName,
        'totalAmount': t.totalAmount,
        'paidAmount': actualPaid,  // Use actual paid from payments
        'ticketPrice': t.ticketPrice,  // Add ticketPrice for accurate calculation
        'refundAmount': t.refundAmount,
        'costPrice': t.costPrice,
        'amountPaid': t.amountPaid,
        'refundToCustomer': t.cancellationData?.refundToCustomer ?? 0.0,
        'refundFromIRCTC': t.cancellationData?.refundFromIRCTC ?? 0.0,
        'remainingAmount': (t.ticketPrice - actualPaid).clamp(0, double.infinity),
        'status': t.status.index,
        'createdAt': t.createdAt.millisecondsSinceEpoch,
        'travelDate': t.travelDate.millisecondsSinceEpoch,
      };
    }).toList();

    final paymentMaps = payments.map((p) => {
      'id': p.id,
      'ticketId': p.ticketId,
      'amount': p.amount,
      'paymentType': p.paymentType.index,
      'paymentDate': p.paymentDate.millisecondsSinceEpoch,
    }).toList();

    final customerMaps = customers.map((c) => {
      'id': c.id,
      'name': c.name,
    }).toList();

    final input = AnalyticsInput(
      tickets: ticketMaps,
      payments: paymentMaps,
      customers: customerMaps,
      startDate: startDate,
      endDate: endDate,
    );

    final cacheKey = _generateCacheKey(ticketMaps, startDate, endDate);

    // Return cached if valid and not forcing refresh
    if (!forceRefresh && _isCacheValid(cacheKey)) {
      return _cachedOutput!;
    }

    // Use compute for heavy calculations
    try {
      final result = await compute(_calculateAnalyticsIsolate, input);
      
      // Cache the result
      _cachedOutput = result;
      _lastCalculated = DateTime.now();
      _lastCacheKey = cacheKey;
      
      return result;
    } catch (e) {
      debugPrint('Analytics calculation error: $e');
      return AnalyticsOutput.error('Failed to calculate analytics: $e');
    }
  }

  void clearCache() {
    _cachedOutput = null;
    _lastCalculated = null;
    _lastCacheKey = null;
  }
}

/// Isolate function for background analytics calculation
AnalyticsOutput _calculateAnalyticsIsolate(AnalyticsInput input) {
  try {
    final now = DateTime.now();
    final weekStart = now.subtract(Duration(days: now.weekday - 1));
    final monthStart = DateTime(now.year, now.month, 1);

    // Filter tickets in date range - FIX 3: Use travelDate for filtering
    final ticketsInRange = input.tickets.where((t) {
      final travelDate = DateTime.fromMillisecondsSinceEpoch(t['travelDate']);
      return travelDate.isAfter(input.startDate.subtract(const Duration(days: 1))) &&
             travelDate.isBefore(input.endDate.add(const Duration(days: 1)));
    }).toList();

    // Initialize calculation variables
    int totalTickets = ticketsInRange.length;
    double totalTicketAmount = 0;     // Total cost of all tickets (agent's expense)
    double totalReceived = 0;         // Total money received from customers
    double totalEarnings = 0;         // Total earnings (including cancelled)
    double totalPending = 0;          // Total pending payments
    double totalProfit = 0;           // Total profit
    double totalRefund = 0;           // Total refund given to customers
    int completedTickets = 0;
    int pendingTickets = 0;
    int cancelledTickets = 0;

    // Calculate all financials using consistent formulas
    for (var ticket in ticketsInRange) {
      final status = TicketStatus.values[ticket['status'] as int];
      // Use ticketPrice (actual cost) instead of totalAmount for accurate calculation
      final ticketPrice = (ticket['ticketPrice'] as num?)?.toDouble() ?? (ticket['totalAmount'] as num).toDouble();
      final paidAmount = (ticket['paidAmount'] as num).toDouble();
      final refundAmount = (ticket['refundAmount'] as num).toDouble();
      final createdAt = DateTime.fromMillisecondsSinceEpoch(ticket['createdAt']);

      // FIX 1: Use the correct field names for cancellation data
      final refundToCustomer = (ticket['refundToCustomer'] as num?)?.toDouble() ?? 0.0;
      final refundFromIRCTC = (ticket['refundFromIRCTC'] as num?)?.toDouble() ?? 0.0;

      // Add to totals
      totalTicketAmount += ticketPrice;
      totalReceived += paidAmount;
      totalRefund += refundAmount;

      if (status == TicketStatus.cancelled) {
        // FIX 1: Include Cancelled tickets with correct logic
        // Net Revenue = ticket.amountPaid - (ticket.refundToCustomer ?? 0.0)
        final netRevenue = paidAmount - refundToCustomer;
        
        // Net Cost = ticket.costPrice - (ticket.refundFromIRCTC ?? 0.0)
        final costPrice = (ticket['costPrice'] as num?)?.toDouble() ?? ticketPrice;
        final netCost = costPrice - refundFromIRCTC;
        
        // Actual Profit = Net Revenue - Net Cost
        final actualProfit = netRevenue - netCost;
        
        // Add Net Revenue to Total Earnings
        totalEarnings += netRevenue;
        
        // Add Actual Profit to Realized Profit
        totalProfit += actualProfit;
        
        cancelledTickets++;
      } else if (status == TicketStatus.completed || status == TicketStatus.booked) {
        // Active tickets: profit only if overpaid, pending if underpaid
        totalEarnings += paidAmount;
        
        if (paidAmount >= ticketPrice) {
          // Fully paid or overpaid - profit = overpayment
          final profit = (paidAmount - ticketPrice).clamp(0, double.infinity);
          totalProfit += profit;
          totalPending += 0; // No pending
        } else {
          // Underpaid - pending = remaining
          final pending = (ticketPrice - paidAmount).clamp(0, double.infinity);
          totalPending += pending;
          // No profit yet
        }
        completedTickets++;
      } else {
        // Pending status
        totalEarnings += paidAmount;
        final pending = (ticketPrice - paidAmount).clamp(0, double.infinity);
        totalPending += pending;
        pendingTickets++;
      }
    }

    // Weekly/Monthly calculations
    double weeklyProfit = 0;
    double monthlyProfit = 0;
    final Map<String, double> dailyEarnings = {};
    final Map<String, double> customerSpending = {};
    final Map<String, int> customerBookings = {};

    for (var ticket in ticketsInRange) {
      final status = TicketStatus.values[ticket['status'] as int];
      final ticketPrice = (ticket['ticketPrice'] as num?)?.toDouble() ?? (ticket['totalAmount'] as num).toDouble();
      final paidAmount = (ticket['paidAmount'] as num).toDouble();
      final refundAmount = (ticket['refundAmount'] as num).toDouble();
      final createdAt = DateTime.fromMillisecondsSinceEpoch(ticket['createdAt']);
      final customerId = ticket['customerId'] as String;

      // Calculate this ticket's profit
      double ticketProfit = 0;
      if (status == TicketStatus.cancelled) {
        final amountRetained = paidAmount - refundAmount;
        ticketProfit = amountRetained > 0 ? amountRetained : 0;
      } else if (status == TicketStatus.completed || status == TicketStatus.booked) {
        ticketProfit = paidAmount > ticketPrice ? (paidAmount - ticketPrice) : 0;
      }

      // Weekly/Monthly profit
      if (createdAt.isAfter(weekStart.subtract(const Duration(days: 1)))) {
        weeklyProfit += ticketProfit;
      }
      if (createdAt.isAfter(monthStart.subtract(const Duration(days: 1)))) {
        monthlyProfit += ticketProfit;
      }

      // Daily earnings
      final dateKey = '${createdAt.year}-${createdAt.month}-${createdAt.day}';
      dailyEarnings[dateKey] = (dailyEarnings[dateKey] ?? 0) + ticketProfit;

      // Customer spending tracking
      customerSpending[customerId] = (customerSpending[customerId] ?? 0) + paidAmount;
      customerBookings[customerId] = (customerBookings[customerId] ?? 0) + 1;
    }

    // Sort customers by spending
    final sortedCustomers = customerSpending.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final topCustomers = sortedCustomers.take(5).map((entry) {
      final customer = input.customers.where((c) => c['id'] == entry.key).firstOrNull;
      return {
        'name': customer?['name'] ?? 'Unknown',
        'spending': entry.value,
        'bookings': customerBookings[entry.key] ?? 0,
      };
    }).toList();

    // Total earnings already calculated in the loop
    // totalEarnings = totalReceived;

    return AnalyticsOutput(
      totalTickets: totalTickets,
      totalEarnings: totalEarnings,
      totalProfit: totalProfit,
      totalPending: totalPending.clamp(0, double.infinity),
      weeklyEarnings: weeklyProfit,
      monthlyEarnings: monthlyProfit,
      completedTickets: completedTickets,
      pendingTickets: pendingTickets,
      cancelledTickets: cancelledTickets,
      topCustomers: topCustomers,
      dailyEarnings: dailyEarnings,
    );
  } catch (e) {
    return AnalyticsOutput.error('Calculation failed: $e');
  }
}