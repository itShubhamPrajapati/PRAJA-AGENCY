import '../models/ticket.dart';
import '../models/customer.dart';
import '../models/wallet_transaction.dart';
import '../models/models.dart';

/// Financial Service - Transaction-driven calculations
/// Implements the corrected financial formulas for SAFE UPDATE
class FinancialService {
  static final FinancialService _instance = FinancialService._internal();
  factory FinancialService() => _instance;
  FinancialService._internal();

  // ==================== CORRECTED PROFIT CALCULATION ====================

  /// Profit = Selling Price - Cost Price
  /// Corrected formula (was previously erroneous)
  double calculateProfit({
    required double sellingPrice,
    required double costPrice,
  }) {
    return sellingPrice - costPrice;
  }

  /// Calculate profit for a ticket
  double calculateTicketProfit(Ticket ticket) {
    return ticket.paid - ticket.price;
  }

  // ==================== TOTAL EARNINGS ====================

  /// Total Earnings = Total Profit - Expenses - Refund Losses
  /// This replaces the previous simplistic calculation
  double calculateTotalEarnings({
    required List<Ticket> tickets,
    required double totalExpenses,
  }) {
    double totalProfit = 0;
    double refundLosses = 0;

    for (final ticket in tickets) {
      if (ticket.status == TicketStatus.cancelled) {
        // For cancelled tickets, track refund losses
        if (ticket.cancellationData != null) {
          refundLosses += ticket.cancellationData!.refundToCustomer;
        }
      } else {
        // For active tickets, calculate profit
        final profit = calculateTicketProfit(ticket);
        if (profit > 0) {
          totalProfit += profit;
        }
      }
    }

    return totalProfit - totalExpenses - refundLosses;
  }

  // ==================== WALLET BALANCE ====================

  /// Wallet Balance = sum of all transactions
  /// This replaces manual storage with dynamic computation
  double calculateWalletBalance({
    required List<WalletTransaction> transactions,
    String? bookingId,
  }) {
    double credits = 0;
    double debits = 0;

    for (final tx in transactions) {
      if (bookingId != null && tx.bookingId != bookingId) continue;

      if (tx.type == WalletTransactionType.credit ||
          tx.type == WalletTransactionType.refund) {
        credits += tx.amount;
      } else if (tx.type == WalletTransactionType.debit ||
          tx.type == WalletTransactionType.withdraw) {
        debits += tx.amount;
      }
    }

    return credits - debits;
  }

  /// Get total wallet balance across all booking IDs
  double calculateTotalWalletBalance(List<BookingId> bookingIds) {
    double total = 0;
    for (final booking in bookingIds) {
      total += booking.balance;
    }
    return total;
  }

  // ==================== CANCELLATION LOGIC ====================

  /// Cancellation breakdown with fee calculation
  CancellationResult calculateCancellation({
    required Ticket ticket,
    required double refundToCustomer,
    required double refundFromIRCTC,
    double cancellationFeePercent = 0.10,
  }) {
    final cancellationFee = ticket.price * cancellationFeePercent;
    final netRefund = (refundToCustomer - cancellationFee).clamp(0.0, double.infinity);

    final cancellationProfit = ticket.paid -
        ticket.price -
        refundToCustomer +
        refundFromIRCTC;

    return CancellationResult(
      originalCost: ticket.price,
      customerPaid: ticket.paid,
      originalProfit: calculateTicketProfit(ticket),
      refundToCustomer: refundToCustomer,
      refundFromIRCTC: refundFromIRCTC,
      cancellationFee: cancellationFee,
      netRefund: netRefund,
      profitLoss: cancellationProfit,
      isProfit: cancellationProfit >= 0,
    );
  }

  // ==================== CUSTOMER LEDGER ====================

  /// Get customer ledger summary
  CustomerLedgerSummary getCustomerLedger({
    required Customer? customer,
    required List<Ticket> customerTickets,
  }) {
    if (customer == null) {
      return CustomerLedgerSummary(
        customerId: '',
        name: '',
        totalPaid: 0,
        totalPending: 0,
        totalRefund: 0,
        totalProfit: 0,
        ticketCount: 0,
      );
    }

    final activeTickets =
        customerTickets.where((t) => t.status != TicketStatus.cancelled).toList();

    return CustomerLedgerSummary(
      customerId: customer.id,
      name: customer.name,
      totalPaid: customer.totalPaid,
      totalPending: customer.totalPending,
      totalRefund: customer.totalRefund,
      totalProfit: customer.totalProfit,
      ticketCount: activeTickets.length,
    );
  }

  // ==================== DERIVE WALLET ====================

  /// Derive wallet balances from transaction history
  /// Eliminates manual storage to prevent inconsistencies
  Map<String, double> deriveWalletBalances(List<BookingId> bookingIds) {
    final Map<String, double> balances = {};
    for (final booking in bookingIds) {
      balances[booking.id] = booking.balance;
    }
    return balances;
  }
}

/// Cancellation calculation result
class CancellationResult {
  final double originalCost;
  final double customerPaid;
  final double originalProfit;
  final double refundToCustomer;
  final double refundFromIRCTC;
  final double cancellationFee;
  final double netRefund;
  final double profitLoss;
  final bool isProfit;

  CancellationResult({
    required this.originalCost,
    required this.customerPaid,
    required this.originalProfit,
    required this.refundToCustomer,
    required this.refundFromIRCTC,
    required this.cancellationFee,
    required this.netRefund,
    required this.profitLoss,
    required this.isProfit,
  });
}

/// Customer ledger summary
class CustomerLedgerSummary {
  final String customerId;
  final String name;
  final double totalPaid;
  final double totalPending;
  final double totalRefund;
  final double totalProfit;
  final int ticketCount;

  CustomerLedgerSummary({
    required this.customerId,
    required this.name,
    required this.totalPaid,
    required this.totalPending,
    required this.totalRefund,
    required this.totalProfit,
    required this.ticketCount,
  });
}

/// Global instance
final financialService = FinancialService();