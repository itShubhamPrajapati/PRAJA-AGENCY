import 'dart:math';
import '../models/ticket.dart';
import '../models/booking_id.dart';

/// Financial Calculator - Centralized calculation engine for all ticket financials
/// Provides consistent profit, cost, and revenue calculations for both 
/// Booking and Cancellation scenarios
class FinancialCalculator {
  static const int _decimalPlaces = 2;
  
  // ==================== BASIC CALCULATIONS ====================
  
  /// Calculate Revenue = Total amount collected from the customer
  static double calculateRevenue(double customerPaid) {
    return _round(customerPaid);
  }
  
  /// Calculate Cost = Ticket price deducted from the wallet
  static double calculateCost(double ticketPrice) {
    return _round(ticketPrice);
  }
  
  /// Calculate Gross Profit = Revenue - Cost
  static double calculateGrossProfit({
    required double revenue,
    required double cost,
  }) {
    return _round(revenue - cost);
  }
  
  /// Calculate Pending Amount = Total Amount - Paid Amount (minimum 0)
  static double calculatePending({
    required double totalAmount,
    required double paidAmount,
  }) {
    return _round(max(0, totalAmount - paidAmount));
  }
  
  // ==================== TICKET PROFIT CALCULATION ====================
  
  /// Calculate profit for an active (non-cancelled) ticket
  /// Profit = (Customer Paid - Ticket Cost) - only if positive
  static double calculateTicketProfit(Ticket ticket) {
    return calculateTicketProfitByAmount(
      paidAmount: ticket.paidAmount,
      costAmount: ticket.totalAmount,
    );
  }
  
  /// Calculate profit using raw amounts
  static double calculateTicketProfitByAmount({
    required double paidAmount,
    required double costAmount,
  }) {
    final profit = paidAmount - costAmount;
    return _round(max(0, profit));
  }
  
  // ==================== CANCELLATION CALCULATIONS ====================
  
  /// Calculate new profit after cancellation
  /// Case 1: RefundToCustomer = 400, RefundFromIRCTC = 400
  ///   New Profit = (Original Revenue - RefundToCustomer) - (Original Cost - RefundFromIRCTC)
  /// Case 2: RefundToCustomer = 900, RefundFromIRCTC = 400
  ///   New Profit = (1000 - 900) - (500 - 400) = 0
  static double calculateCancellationProfit({
    required double originalRevenue,    // What customer paid
    required double originalCost,       // Ticket cost
    required double refundToCustomer,  // Refund given to customer
    required double refundFromIRCTC,   // Refund received from IRCTC
  }) {
    final amountRetained = originalRevenue - refundToCustomer;
    final costRecovered = originalCost - refundFromIRCTC;
    final netCost = max(0, originalCost - refundFromIRCTC);
    final newProfit = amountRetained - netCost;
    return _round(max(0, newProfit));
  }
  
  /// Calculate net wallet impact from cancellation
  /// Returns positive for gain, negative for loss
  static double calculateCancellationWalletImpact({
    required double originalCost,
    required double refundToCustomer,
    required double refundFromIRCTC,
  }) {
    final netImpact = refundFromIRCTC - refundToCustomer;
    return _round(netImpact);
  }
  
  /// Calculate cancellation fee (default 10%)
  static double calculateCancellationFee({
    required double originalAmount,
    double feePercent = 0.10,
  }) {
    return _round(originalAmount * feePercent);
  }
  
  /// Full cancellation breakdown
  static CancellationResult calculateCancellationBreakdown({
    required Ticket ticket,
    required double refundToCustomer,
    required double refundFromIRCTC,
  }) {
    final originalRevenue = ticket.paidAmount;
    final originalCost = ticket.totalAmount;
    final amountRetained = originalRevenue - refundToCustomer;
    final netCost = max(0.0, originalCost - refundFromIRCTC).toDouble();
    final newProfit = _round(max(0.0, amountRetained - netCost));
    final walletImpact = _round(refundFromIRCTC - refundToCustomer);
    final isProfit = newProfit > 0;
    
    return CancellationResult(
      originalRevenue: _round(originalRevenue),
      originalCost: _round(originalCost),
      refundToCustomer: _round(refundToCustomer),
      refundFromIRCTC: _round(refundFromIRCTC),
      amountRetained: _round(amountRetained),
      netCostAfterRefund: _round(netCost),
      newProfit: newProfit,
      walletImpact: walletImpact,
      isProfit: isProfit,
    );
  }
  
  // ==================== WALLET CALCULATIONS ====================
  
  /// Calculate total wallet balance across all booking IDs
  static double calculateTotalWalletBalance(List<BookingId> bookingIds) {
    double total = 0;
    for (final booking in bookingIds) {
      total += booking.balance;
    }
    return _round(total);
  }
  
  /// Calculate available wallet balance (balance minus threshold)
  static double calculateAvailableBalance(BookingId booking) {
    final available = booking.balance - booking.threshold;
    return _round(max(0, available));
  }
  
  /// Calculate wallet utilization percentage
  static double calculateUtilizationPercentage(BookingId booking) {
    if (booking.threshold == 0) return 0;
    final percentage = (booking.balance / booking.threshold) * 100;
    return _round(percentage.clamp(0, 100));
  }
  
  // ==================== AGGREGATE CALCULATIONS ====================
  
  /// Calculate total stats from list of tickets
  static TotalStats calculateTotalStats(List<Ticket> tickets) {
    double totalRevenue = 0;
    double totalCost = 0;
    double totalPending = 0;
    double totalProfit = 0;
    int activeTickets = 0;
    int cancelledTickets = 0;
    double totalRefunds = 0;
    
    for (final ticket in tickets) {
      totalRevenue += ticket.paidAmount;
      totalCost += ticket.totalAmount;
      totalRefunds += ticket.refundAmount;
      
      if (ticket.status == TicketStatus.cancelled) {
        cancelledTickets++;
        // For cancelled: profit = amount retained
        final amountRetained = ticket.paidAmount - ticket.refundAmount;
        if (amountRetained > 0) {
          totalProfit += _round(amountRetained);
        }
      } else {
        activeTickets++;
        // For active: pending = max(0, total - paid)
        final pending = max(0.0, ticket.totalAmount - ticket.paidAmount).toDouble();
        totalPending += _round(pending);
        // Profit = only if overpaid
        final profit = max(0.0, ticket.paidAmount - ticket.totalAmount).toDouble();
        totalProfit += _round(profit);
      }
    }
    
    return TotalStats(
      totalRevenue: _round(totalRevenue),
      totalCost: _round(totalCost),
      totalPending: _round(totalPending),
      totalProfit: _round(totalProfit),
      activeTickets: activeTickets,
      cancelledTickets: cancelledTickets,
      totalRefunds: _round(totalRefunds),
    );
  }
  
  /// Calculate daily earnings map for charts
  static Map<DateTime, double> calculateDailyEarnings(List<Ticket> tickets) {
    final Map<DateTime, double> dailyEarnings = {};
    
    for (final ticket in tickets) {
      if (ticket.status == TicketStatus.cancelled) continue;
      
      final date = DateTime(
        ticket.createdAt.year,
        ticket.createdAt.month,
        ticket.createdAt.day,
      );
      
      double profit = 0;
      if (ticket.paidAmount > ticket.totalAmount) {
        profit = ticket.paidAmount - ticket.totalAmount;
      }
      
      dailyEarnings[date] = (dailyEarnings[date] ?? 0) + profit;
    }
    
    return dailyEarnings;
  }
  
  // ==================== HELPER METHODS ====================
  
  /// Round to 2 decimal places to avoid floating-point errors
  static double _round(double value) {
    return double.parse(value.toStringAsFixed(_decimalPlaces));
  }
  
  /// Format currency for display
  static String formatCurrency(double amount) {
    return '₹${amount.toStringAsFixed(2)}';
  }
  
  /// Format currency without decimals
  static String formatCurrencyNoDecimals(double amount) {
    return '₹${amount.toStringAsFixed(0)}';
  }
}

/// Result class for cancellation calculations
class CancellationResult {
  final double originalRevenue;
  final double originalCost;
  final double refundToCustomer;
  final double refundFromIRCTC;
  final double amountRetained;
  final double netCostAfterRefund;
  final double newProfit;
  final double walletImpact;
  final bool isProfit;
  
  CancellationResult({
    required this.originalRevenue,
    required this.originalCost,
    required this.refundToCustomer,
    required this.refundFromIRCTC,
    required this.amountRetained,
    required this.netCostAfterRefund,
    required this.newProfit,
    required this.walletImpact,
    required this.isProfit,
  });
}

/// Result class for total stats
class TotalStats {
  final double totalRevenue;
  final double totalCost;
  final double totalPending;
  final double totalProfit;
  final int activeTickets;
  final int cancelledTickets;
  final double totalRefunds;
  
  TotalStats({
    required this.totalRevenue,
    required this.totalCost,
    required this.totalPending,
    required this.totalProfit,
    required this.activeTickets,
    required this.cancelledTickets,
    required this.totalRefunds,
  });
}