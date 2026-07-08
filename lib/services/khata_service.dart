import 'package:flutter/foundation.dart';
import '../models/models.dart';
import 'database_service.dart';
import 'logger_service.dart';

/// Khata (Ledger) service handles strict financial mathematical transactions.
/// This acts as the unified system for aggregating customer debts, managing partial payments, 
/// and ensuring waterfall payment allocations across tickets.
class KhataService {
  static final KhataService _instance = KhataService._internal();
  factory KhataService() => _instance;
  KhataService._internal();

  final DatabaseService _db = DatabaseService();
  final LoggerService _logger = logger;

  /// Calculate the accurate pending balance of a specific customer globally.
  /// 
  /// The formula is:
  /// Total Pending = Sum of all ticket totalCosts - Sum of all payments received
  /// Optionally considers refunds.
  Future<double> calculatePendingBalance(String customerId) async {
    final tickets = await _db.getTicketsByCustomerId(customerId);
    final payments = await _db.getPaymentsByCustomerId(customerId);

    // Filter valid tickets (booked or completed). Cancelled tickets handle refunds differently.
    final activeTickets = tickets.where((t) => t.status != TicketStatus.cancelled).toList();

    double totalTicketCost = 0.0;
    for (var ticket in activeTickets) {
      totalTicketCost += ticket.totalAmount;
    }

    double totalPaid = 0.0;
    for (var payment in payments) {
      if (payment.paymentType == PaymentType.payment) {
        totalPaid += payment.amount;
      } else if (payment.paymentType == PaymentType.refund) {
        // A refund removes money the customer paid
        totalPaid -= payment.amount;
      }
    }
    
    // Total pending debt is strictly cost minus paid. 
    // If negative, it means they overpaid (which represents a credit balance).
    return totalTicketCost - totalPaid;
  }

  /// Process a flat Khata payment from a customer.
  /// This automatically maps the received payment across the customer's oldest pending tickets in a "waterfall" fashion.
  Future<List<Payment>> allocatePayment({
    required String customerId,
    required double paymentAmount,
    required PaymentMethod method,
    String? notes,
  }) async {
    if (paymentAmount <= 0) {
      throw ArgumentError('Payment amount must be greater than zero.');
    }

    _logger.info(
      'Starting Khata generic payment allocation',
      category: LogCategory.payment,
      data: {'customerId': customerId, 'amount': paymentAmount, 'method': method.name},
    );

    // Fetch all active tickets for customer
    final allTickets = await _db.getTicketsByCustomerId(customerId);
    
    // We only allocate funds to tickets that are not cancelled and not fully paid.
    final pendingTickets = allTickets.where((t) => 
      t.status != TicketStatus.cancelled && t.totalAmount > t.paidAmount
    ).toList();
    
    // Sort oldest first (FIFO - First In, First Out)
    pendingTickets.sort((a, b) => a.travelDate.compareTo(b.travelDate));

    double remainingPayment = paymentAmount;
    List<Payment> createdPayments = [];

    // The waterfall loop - allocate full payment without capping
    for (var ticket in pendingTickets) {
      if (remainingPayment <= 0.0) break;

      // CRITICAL FIX: Do NOT cap at pending balance. Apply full payment to this ticket.
      final appliedAmount = remainingPayment;
      remainingPayment = 0.0; // All payment allocated to this ticket
      
      // Calculate new paid amount
      final newPaidAmount = ticket.paidAmount + appliedAmount;
      
      // CRITICAL FIX: Apply markup logic - if amountPaid > sellingPrice, update sellingPrice
      // NEVER mutate costPrice - it represents what IRCTC charged the wallet
      double newSellingPrice = ticket.sellingPrice;
      if (newPaidAmount > ticket.sellingPrice) {
        newSellingPrice = newPaidAmount;
      }
      
      // Update ticket in Hive with new paidAmount and sellingPrice
      final updatedTicket = ticket.copyWith(
        paidAmount: newPaidAmount,
        customerPaid: newPaidAmount,
        amountPaid: newPaidAmount,
        sellingPrice: newSellingPrice,
      );
      await _db.updateTicket(updatedTicket);

      // Generate explicitly mapped sub-payment for audit tracing
      final subPayment = Payment(
        ticketId: ticket.id,
        customerId: customerId,
        paymentType: PaymentType.payment,
        method: method,
        amount: appliedAmount,
        notes: notes ?? 'Khata payment received',
        paymentDate: DateTime.now(),
      );
      await _db.insertPayment(subPayment);
      createdPayments.add(subPayment);

      _logger.info(
        'Khata payment applied to ticket',
        category: LogCategory.payment,
        data: {
          'ticketId': ticket.id, 
          'appliedAmount': appliedAmount,
          'newSellingPrice': newSellingPrice,
          'newPaidAmount': newPaidAmount
        },
      );
    }

    // If no pending tickets but payment received, apply to most recent ticket as credit
    if (remainingPayment > 0.0 && pendingTickets.isEmpty && allTickets.isNotEmpty) {
      final latestTicket = allTickets.first;
      
      final creditPayment = Payment(
        ticketId: latestTicket.id,
        customerId: customerId,
        paymentType: PaymentType.payment,
        method: method,
        amount: remainingPayment,
        notes: notes ?? 'Khata unconditional credit applied to latest ticket',
        paymentDate: DateTime.now(),
      );
      await _db.insertPayment(creditPayment);
      createdPayments.add(creditPayment);

      final newPaidAmount = latestTicket.paidAmount + remainingPayment;
      double newSellingPrice = latestTicket.sellingPrice;
      if (newPaidAmount > latestTicket.sellingPrice) {
        newSellingPrice = newPaidAmount;
      }
      
      final overpaidLatest = latestTicket.copyWith(
        paidAmount: newPaidAmount,
        customerPaid: newPaidAmount,
        amountPaid: newPaidAmount,
        sellingPrice: newSellingPrice,
      );
      await _db.updateTicket(overpaidLatest);
    }

    // Re-resolve and persist customer's holistic new profile logic 
    await syncCustomerFinancials(customerId);
    
    // Add AppTransaction record representing the Khata holistic dump.
    final customer = await _db.getCustomerById(customerId);
    final transaction = AppTransaction(
      type: TransactionType.payment,
      amount: paymentAmount,
      date: DateTime.now(),
      customerId: customerId,
      customerName: customer?.name,
      note: notes ?? 'Lump sum Khata payment allocated across ${createdPayments.length} ticket(s).',
    );
    await _db.insertTransaction(transaction);

    return createdPayments;
  }

  /// Calculates and strictly syncs database values backward into `Customer.totalPending` ensuring 
  /// UI components don't drift manually.
  Future<void> syncCustomerFinancials(String customerId) async {
    final customer = await _db.getCustomerById(customerId);
    if (customer == null) return;

    final exactPending = await calculatePendingBalance(customerId);
    
    // Gather all tickets to sum historical ticket amounts reliably
    final tickets = await _db.getTicketsByCustomerId(customerId);
    double cumulativeTicketAmounts = 0.0;
    double cumulativeProfits = 0.0;
    
    for (var ticket in tickets) {
      cumulativeTicketAmounts += ticket.totalAmount;
      if (ticket.status != TicketStatus.cancelled) {
        final profit = ticket.paidAmount - ticket.totalAmount;
        cumulativeProfits += profit > 0 ? profit : 0.0;
      }
    }
    
    // Calculate total Paid across all valid payments directly
    final payments = await _db.getPaymentsByCustomerId(customerId);
    double totalPaid = 0.0;
    for (var payment in payments) {
      if (payment.paymentType == PaymentType.payment) {
        totalPaid += payment.amount;
      } else if (payment.paymentType == PaymentType.refund) {
        totalPaid -= payment.amount;
      }
    }

    final updatedCustomer = customer.copyWith(
      totalPending: exactPending > 0 ? exactPending : 0.0,
      totalTicketAmount: cumulativeTicketAmounts,
      totalProfit: cumulativeProfits,
      totalPaid: totalPaid,
    );

    await _db.updateCustomer(updatedCustomer);
  }
}
