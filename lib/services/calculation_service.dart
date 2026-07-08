import '../models/unified_transaction.dart';
import '../models/ticket.dart';

/// Calculation Service - Centralized financial computations
/// Implements all financial formulas as pure functions for single source of truth
class CalculationService {
  /// Default cancellation fee percentage (10%)
  static const double defaultCancellationFeePercent = 0.10;

  // ==================== PROFIT CALCULATIONS ====================

  /// Calculate ticket profit = Selling Price - Cost Price
  /// Returns positive if customer paid more than ticket cost (profit)
  /// Returns 0 or negative if customer paid less (loss/no profit yet)
  static double calculateProfit({
    required double sellingPrice,
    required double costPrice,
  }) {
    return sellingPrice - costPrice;
  }

  /// Check if transaction is profitable
  static bool isProfitable({
    required double sellingPrice,
    required double costPrice,
  }) {
    return sellingPrice > costPrice;
  }

  // ==================== PENDING CALCULATIONS ====================

  /// Calculate pending amount
  /// Returns 0 if fully paid, positive if pending
  static double calculatePending({
    required double sellingPrice,
    required double amountPaid,
  }) {
    final pending = sellingPrice - amountPaid;
    return pending < 0 ? 0 : pending;
  }

  /// Check if fully paid
  static bool isFullyPaid({
    required double sellingPrice,
    required double amountPaid,
  }) {
    return amountPaid >= sellingPrice;
  }

  // ==================== TOTAL EARNINGS CALCULATIONS ====================

  /// Calculate Total Earnings = Total Profit - Expenses - Refund Losses
  /// This is the net earnings after all operations
  static double calculateTotalEarnings({
    required List<UnifiedTransaction> transactions,
  }) {
    double totalProfit = 0;
    double totalExpenses = 0;
    double refundLosses = 0;

    for (final tx in transactions) {
      switch (tx.type) {
        case UnifiedTransactionType.booking:
          // Ticket cost (what agent paid)
          totalProfit -= tx.amount;
          break;
        case UnifiedTransactionType.payment:
          // Customer payment (income)
          totalProfit += tx.amount;
          break;
        case UnifiedTransactionType.cancellation:
          // Cancellation - net amount after fee
          if (tx.amount > 0) {
            totalProfit += tx.amount;
          }
          break;
        case UnifiedTransactionType.refund:
          // Refund to customer (loss)
          refundLosses += tx.amount;
          break;
        case UnifiedTransactionType.expense:
          // Operational expense
          totalExpenses += tx.amount;
          break;
        case UnifiedTransactionType.credit:
          // Wallet credit (not part of earnings)
          break;
        case UnifiedTransactionType.debit:
          // Wallet debit (not part of earnings)
          break;
      }
    }

    return totalProfit - totalExpenses - refundLosses;
  }

  /// Calculate wallet balance from transaction sum
  /// Wallet balance = sum of all credits - sum of all debits
  static double calculateWalletBalance({
    required List<UnifiedTransaction> transactions,
    String? bookingId,
  }) {
    double credits = 0;
    double debits = 0;

    for (final tx in transactions) {
      // Filter by bookingId if provided
      if (bookingId != null && tx.bookingId != bookingId) continue;

      if (tx.type == UnifiedTransactionType.credit) {
        credits += tx.amount;
      } else if (tx.type == UnifiedTransactionType.debit) {
        debits += tx.amount;
      }
    }

    return credits - debits;
  }

  /// Calculate total profit from tickets
  static double calculateTotalProfit({
    required List<UnifiedTransaction> transactions,
  }) {
    double profit = 0;

    for (final tx in transactions) {
      if (tx.category == TransactionCategory.ticket) {
        switch (tx.type) {
          case UnifiedTransactionType.booking:
            profit -= tx.amount;
            break;
          case UnifiedTransactionType.payment:
            profit += tx.amount;
            break;
          case UnifiedTransactionType.cancellation:
            if (tx.amount > 0) {
              profit += tx.amount;
            }
            break;
          default:
            break;
        }
      }
    }

    return profit;
  }

  /// Calculate total expenses
  static double calculateTotalExpenses({
    required List<UnifiedTransaction> transactions,
  }) {
    double expenses = 0;

    for (final tx in transactions) {
      if (tx.type == UnifiedTransactionType.expense) {
        expenses += tx.amount;
      } else if (tx.type == UnifiedTransactionType.refund) {
        expenses += tx.amount;
      }
    }

    return expenses;
  }

  // ==================== CANCELLATION CALCULATIONS ====================

  /// Calculate cancellation fee (default 10% of selling price)
  static double calculateCancellationFee({
    required double sellingPrice,
    double feePercent = defaultCancellationFeePercent,
  }) {
    return sellingPrice * feePercent;
  }

  /// Calculate refund to customer after cancellation fee
  /// refundToCustomer is reduced by cancellation fee
  static double calculateCustomerRefund({
    required double originalAmount,
    required double cancellationFee,
  }) {
    return (originalAmount - cancellationFee).clamp(0, double.infinity);
  }

  /// Calculate net cancellation impact (profit/loss from cancellation)
  /// Formula:Profit = CustomerPaid - CostPrice - RefundToCustomer + RefundFromIRCTC
  /// Simplified: profit = AmountRetained + RefundFromIRCTC - CostPrice
  static double calculateCancellationProfit({
    required double costPrice,
    required double customerPaid,
    required double refundToCustomer,
    required double refundFromIRCTC,
  }) {
    return customerPaid - costPrice - refundToCustomer + refundFromIRCTC;
  }

  /// Calculate cancellation breakdown
  static CancellationBreakdown calculateCancellationBreakdown({
    required Ticket ticket,
    required double refundToCustomer,
    required double refundFromIRCTC,
    double? customCancellationFee,
  }) {
    final cancellationFee = customCancellationFee ??
        calculateCancellationFee(sellingPrice: ticket.paid);

    final netRefund = calculateCustomerRefund(
      originalAmount: refundToCustomer,
      cancellationFee: cancellationFee,
    );

    final profit = calculateCancellationProfit(
      costPrice: ticket.price,
      customerPaid: ticket.paid,
      refundToCustomer: refundToCustomer,
      refundFromIRCTC: refundFromIRCTC,
    );

    final isProfit = profit >= 0;

    return CancellationBreakdown(
      originalPrice: ticket.price,
      customerPaid: ticket.paid,
      refundToCustomer: refundToCustomer,
      refundFromIRCTC: refundFromIRCTC,
      cancellationFee: cancellationFee,
      netRefund: netRefund,
      profitLoss: profit.abs(),
      isProfit: isProfit,
    );
  }

  // ==================== TICKET FINANCIAL SUMMARY ====================

  /// Calculate ticket financial summary
  static TicketFinancialSummary calculateTicketFinancialSummary({
    required Ticket ticket,
  }) {
    final profit = calculateProfit(
      sellingPrice: ticket.paid,
      costPrice: ticket.price,
    );

    final pending = calculatePending(
      sellingPrice: ticket.price,
      amountPaid: ticket.paid,
    );

    final isProfitable = profit > 0;
    final isFullyPaid = pending == 0;
    final hasPending = pending > 0;

    return TicketFinancialSummary(
      costPrice: ticket.price,
      sellingPrice: ticket.paid,
      profit: profit,
      pending: pending,
      isProfitable: isProfitable,
      isFullyPaid: isFullyPaid,
      hasPending: hasPending,
    );
  }

  // ==================== DASHBOARD AGGREGATIONS ====================

  /// Aggregate dashboard stats from transactions
  static DashboardAggregation aggregateDashboardStats({
    required List<UnifiedTransaction> transactions,
    DateTime? startDate,
    DateTime? endDate,
  }) {
    double totalIncome = 0;
    double totalExpenses = 0;
    double totalRefunds = 0;
    double walletBalance = 0;
    int totalBookings = 0;
    int totalCancellations = 0;

    for (final tx in transactions) {
      // Filter by date range
      if (startDate != null && tx.date.isBefore(startDate)) continue;
      if (endDate != null && tx.date.isAfter(endDate)) continue;

      switch (tx.type) {
        case UnifiedTransactionType.booking:
          totalExpenses += tx.amount;
          totalBookings++;
          break;
        case UnifiedTransactionType.payment:
          totalIncome += tx.amount;
          break;
        case UnifiedTransactionType.cancellation:
          if (tx.amount > 0) {
            totalIncome += tx.amount;
          }
          totalCancellations++;
          break;
        case UnifiedTransactionType.refund:
          totalRefunds += tx.amount;
          totalExpenses += tx.amount;
          break;
        case UnifiedTransactionType.credit:
          walletBalance += tx.amount;
          break;
        case UnifiedTransactionType.debit:
          walletBalance -= tx.amount;
          break;
        case UnifiedTransactionType.expense:
          totalExpenses += tx.amount;
          break;
      }
    }

    final totalProfit = totalIncome - totalExpenses;
    final netEarnings = totalIncome - totalExpenses - totalRefunds;

    return DashboardAggregation(
      totalIncome: totalIncome,
      totalExpenses: totalExpenses,
      totalRefunds: totalRefunds,
      totalProfit: totalProfit,
      netEarnings: netEarnings,
      walletBalance: walletBalance,
      totalBookings: totalBookings,
      totalCancellations: totalCancellations,
    );
  }
}

// ==================== RESULT MODELS ====================

/// Cancellation breakdown result
class CancellationBreakdown {
  final double originalPrice;
  final double customerPaid;
  final double refundToCustomer;
  final double refundFromIRCTC;
  final double cancellationFee;
  final double netRefund;
  final double profitLoss;
  final bool isProfit;

  CancellationBreakdown({
    required this.originalPrice,
    required this.customerPaid,
    required this.refundToCustomer,
    required this.refundFromIRCTC,
    required this.cancellationFee,
    required this.netRefund,
    required this.profitLoss,
    required this.isProfit,
  });
}

/// Ticket financial summary
class TicketFinancialSummary {
  final double costPrice;
  final double sellingPrice;
  final double profit;
  final double pending;
  final bool isProfitable;
  final bool isFullyPaid;
  final bool hasPending;

  TicketFinancialSummary({
    required this.costPrice,
    required this.sellingPrice,
    required this.profit,
    required this.pending,
    required this.isProfitable,
    required this.isFullyPaid,
    required this.hasPending,
  });
}

/// Dashboard aggregation
class DashboardAggregation {
  final double totalIncome;
  final double totalExpenses;
  final double totalRefunds;
  final double totalProfit;
  final double netEarnings;
  final double walletBalance;
  final int totalBookings;
  final int totalCancellations;

  DashboardAggregation({
    required this.totalIncome,
    required this.totalExpenses,
    required this.totalRefunds,
    required this.totalProfit,
    required this.netEarnings,
    required this.walletBalance,
    required this.totalBookings,
    required this.totalCancellations,
  });

  // ==================== NULL-SAFE UTILITY METHODS ====================

  /// Null-safe profit calculation with defaults
  static double calculateProfitNullSafe({
    double? sellingPrice,
    double? costPrice,
  }) {
    final sp = sellingPrice ?? 0.0;
    final cp = costPrice ?? 0.0;
    return sp - cp;
  }

  /// Null-safe wallet balance from simple list of amounts
  /// Credits (positive) - Debits (negative)
  static double calculateWalletBalanceSimple(List<double?> transactions) {
    if (transactions.isEmpty) return 0.0;
    return transactions.fold(0.0, (sum, item) => sum + (item ?? 0.0));
  }

  /// Null-safe total earnings calculation
  static double calculateTotalEarningsNullSafe({
    double? totalProfit,
    double? totalExpenses,
    double? totalRefunds,
  }) {
    final profit = totalProfit ?? 0.0;
    final expenses = totalExpenses ?? 0.0;
    final refunds = totalRefunds ?? 0.0;
    return profit - expenses - refunds;
  }

  /// Null-safe cancellation with adjusted profit
  static double handleCancellationNullSafe({
    double? originalAmount,
    double? refundAmount,
    double? originalProfit,
  }) {
    final refund = refundAmount ?? 0.0;
    final profit = originalProfit ?? 0.0;
    return profit - refund;
  }

  /// Round to 2 decimal places for currency display
  static double roundToCurrency(double value) {
    return (value * 100).round() / 100;
  }
}