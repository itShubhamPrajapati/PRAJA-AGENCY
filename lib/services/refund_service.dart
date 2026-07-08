import '../models/models.dart';
import '../providers/app_provider.dart';
import 'logger_service.dart';
import 'database_service.dart';
import 'wallet_service.dart';
import '../utils/result.dart';

/// Refund calculation result
class RefundCalculation {
  final double originalTicketAmount;
  final double amountPaid;
  final double refundAmount;
  final double agentCost;
  final double expectedRefund;
  final double actualRefund;
  final double profitLoss;
  final bool isProfit;
  final String breakdown;
  
  RefundCalculation({
    required this.originalTicketAmount,
    required this.amountPaid,
    required this.refundAmount,
    required this.agentCost,
    required this.expectedRefund,
    required this.actualRefund,
    required this.profitLoss,
    required this.isProfit,
    required this.breakdown,
  });
}

/// Refund service for handling ticket cancellations and refunds
/// Calculates profit/loss and updates all financial records
/// 
/// Financial Calculation Formula:
/// - ticketPrice: wallet cost (what agent pays to book)
/// - customerPaid: sum of all customer payments
/// - pendingAmount = ticketPrice - customerPaid (never negative)
/// - profit = customerPaid - ticketPrice (never negative)
/// 
/// Cancellation Formula:
/// - profit = customerPaid - ticketPrice - refundToCustomer + refundFromIRCTC
/// 
/// Example:
/// - Ticket booked for ₹1500 (ticketPrice)
/// - Customer paid ₹1600 (customerPaid = profit of ₹100 already)
/// - Refund to customer: ₹1200
/// - Refund from IRCTC: ₹1100
/// - Cancellation profit: 1600 - 1500 - 1200 + 1100 = 0
class RefundService {
  static final RefundService _instance = RefundService._internal();
  factory RefundService() => _instance;
  RefundService._internal();
  
  final DatabaseService _db = DatabaseService();
  final LoggerService _logger = logger;
  
  /// Calculate refund for a cancelled ticket
  /// 
  /// [ticketTotalAmount] - The original ticket price (ticketPrice from wallet)
  /// [amountPaid] - Total amount paid by customer (customerPaid)
  /// [refundAmountGiven] - Amount refunded to customer (refundToCustomer)
  /// [refundFromIRCTC] - Optional amount received from IRCTC
  /// 
  /// Returns detailed breakdown of the calculation
  RefundCalculation calculateRefund({
    required double ticketTotalAmount,
    required double amountPaid,
    required double refundAmountGiven,
    double refundFromIRCTC = 0,
  }) {
    _logger.info(
      'Calculating refund for ticket',
      category: LogCategory.payment,
      data: {
        'ticketTotal': ticketTotalAmount,
        'amountPaid': amountPaid,
        'refundGiven': refundAmountGiven,
        'refundFromIRCTC': refundFromIRCTC,
      },
    );
    
    // Agent's cost = what they paid to book the ticket
    final agentCost = ticketTotalAmount;
    
    // Profit before cancellation = customerPaid - ticketPrice
    final profitBeforeCancellation = amountPaid - ticketTotalAmount;
    
    // Expected refund from railway (what IRCTC returns)
    final expectedRefund = refundFromIRCTC > 0 ? refundFromIRCTC : amountPaid;
    
    // Actual refund given to customer
    final actualRefund = refundAmountGiven;
    
    // Cancellation Profit Formula:
    // Net Profit = (CustomerPaid) - (OriginalTicketCost) - (RefundGivenToCustomer) + (RefundFromIRCTC)
    final cancellationProfit = amountPaid - ticketTotalAmount - refundAmountGiven + refundFromIRCTC;
    final isProfit = cancellationProfit >= 0;
    
    // Build breakdown string
    final breakdown = StringBuffer();
    breakdown.writeln('=== CANCELLATION FINANCIAL BREAKDOWN ===');
    breakdown.writeln('Ticket Price (Wallet Cost): ₹${ticketTotalAmount.toStringAsFixed(2)}');
    breakdown.writeln('Customer Paid: ₹${amountPaid.toStringAsFixed(2)}');
    breakdown.writeln('Profit Before Cancellation: ₹${profitBeforeCancellation.toStringAsFixed(2)}');
    breakdown.writeln('---');
    breakdown.writeln('Refunded to Customer: ₹${actualRefund.toStringAsFixed(2)}');
    breakdown.writeln('Refunded from IRCTC: ₹${refundFromIRCTC.toStringAsFixed(2)}');
    breakdown.writeln('---');
    breakdown.writeln('CANCELLATION FORMULA:');
    breakdown.writeln('profit = customerPaid - refundToCustomer');
    breakdown.writeln('profit = $amountPaid - $refundAmountGiven');
    breakdown.writeln('profit = ${cancellationProfit.toStringAsFixed(2)}');
    breakdown.writeln('---');
    breakdown.writeln('${isProfit ? "PROFIT" : "LOSS"}: ₹${cancellationProfit.abs().toStringAsFixed(2)}');
    
    final calculation = RefundCalculation(
      originalTicketAmount: ticketTotalAmount,
      amountPaid: amountPaid,
      refundAmount: refundAmountGiven,
      agentCost: agentCost,
      expectedRefund: expectedRefund,
      actualRefund: actualRefund,
      profitLoss: cancellationProfit.abs(),
      isProfit: isProfit,
      breakdown: breakdown.toString(),
    );
    
    _logger.info(
      'Refund calculated: ${isProfit ? "PROFIT" : "LOSS"} ₹${cancellationProfit.abs().toStringAsFixed(2)}',
      category: LogCategory.payment,
      data: {
        'isProfit': isProfit,
        'profitLoss': cancellationProfit.abs(),
        'formula': 'customerPaid - refundToCustomer',
      },
    );
    
    return calculation;
  }
  
  /// Process ticket cancellation with refund
  /// 
  /// [ticket] - The ticket to cancel
  /// [refundToCustomer] - Amount to refund to customer
  /// [refundFromIRCTC] - Amount received from IRCTC (adds to wallet)
  /// [notes] - Cancellation notes
  /// [appProvider] - App provider for state management
  /// 
  /// Financial updates:
  /// - Wallet balance += refundFromIRCTC (if booking ID specified)
  /// - profit = customerPaid - ticketPrice - refundToCustomer + refundFromIRCTC
  /// - Ticket marked as cancelled with cancellation data stored
  Future<Result<Ticket>> processCancellation({
    required Ticket ticket,
    required double refundToCustomer,
    required double refundFromIRCTC,
    required String notes,
    required AppProvider appProvider,
  }) async {
    try {
      // Validate ticket
      if (ticket.status == TicketStatus.cancelled) {
        _logger.warning(
          'Ticket already cancelled',
          category: LogCategory.ticket,
          data: {'ticketId': ticket.id},
        );
        return Result.failure(AppError.invalidOperation(
          'Ticket is already cancelled',
          metadata: {'ticketId': ticket.id},
        ));
      }
      
      // Validate inputs
      if (refundToCustomer < 0) {
        return Result.failure(AppError.validation(
          'Refund to customer cannot be negative',
          metadata: {'refundToCustomer': refundToCustomer},
        ));
      }
      
      if (refundFromIRCTC < 0) {
        return Result.failure(AppError.validation(
          'Refund from IRCTC cannot be negative',
          metadata: {'refundFromIRCTC': refundFromIRCTC},
        ));
      }
      
      // Calculate cancellation profit using the exact formula:
      // Net Profit = (CustomerPaid) - (OriginalTicketCost) - (RefundGivenToCustomer) + (RefundFromIRCTC)
      final cancellationProfit = ticket.paidAmount - ticket.costPrice - refundToCustomer + refundFromIRCTC;
      final isProfit = cancellationProfit >= 0;
      
      _logger.info(
        'Processing cancellation for ticket ${ticket.id}',
        category: LogCategory.ticket,
        data: {
          'ticketId': ticket.id,
          'ticketPrice': ticket.price,
          'customerPaid': ticket.paid,
          'refundToCustomer': refundToCustomer,
          'refundFromIRCTC': refundFromIRCTC,
          'cancellationProfit': cancellationProfit,
          'isProfit': isProfit,
          'formula': 'customerPaid - ticketPrice - refundToCustomer + refundFromIRCTC',
        },
      );
      
      // Create cancellation data
      final cancellationData = CancellationData(
        refundToCustomer: refundToCustomer,
        refundFromIRCTC: refundFromIRCTC,
        cancelledAt: DateTime.now(),
        reason: notes,
      );
      
      // Update ticket status and store cancellation data
      final updatedTicket = ticket.copyWith(
        status: TicketStatus.cancelled,
        refundAmount: refundToCustomer,
        refundPending: 0,
        refundReceived: refundFromIRCTC,
        cancellationData: cancellationData,
        notes: ticket.notes.isNotEmpty 
            ? '${ticket.notes}\n[Cancelled] $notes' 
            : '[Cancelled] $notes',
      );
      
      await _db.updateTicket(updatedTicket);
      
      // Create LedgerEntry for refund (Firestore-ready)
      if (refundToCustomer > 0) {
        final ledgerEntry = LedgerEntry(
          customerId: ticket.customerId,
          ticketId: ticket.id,
          amount: refundToCustomer,
          type: LedgerType.debit,
          date: DateTime.now(),
          description: 'Refund for cancelled ticket - PNR: ${ticket.pnrNumber}',
        );
        await _db.insertLedgerEntry(ledgerEntry);
      }
      
      // Update local list in provider
      final index = appProvider.tickets.indexWhere((t) => t.id == ticket.id);
      if (index != -1) {
        appProvider.tickets[index] = updatedTicket;
      }
      
      // Create refund transaction
      final refundTransaction = AppTransaction(
        type: TransactionType.refund,
        amount: refundToCustomer,
        date: DateTime.now(),
        customerId: ticket.customerId,
        customerName: ticket.customerName,
        ticketId: ticket.id,
        note: 'Refund for cancelled ticket - PNR: ${ticket.pnrNumber}\n$notes\n\nCancellation Profit: ₹${cancellationProfit.toStringAsFixed(2)} (${isProfit ? "PROFIT" : "LOSS"})',
      );
      
      await _db.insertTransaction(refundTransaction);
      
      // Update customer financials
      final customer = appProvider.getCustomerById(ticket.customerId);
      if (customer != null) {
        // Calculate new customer stats
        final newTotalRefund = customer.totalRefund + refundToCustomer;
        
        // For cancellation:
        // - If profit: add to customer's profit (they paid more than ticket cost)
        // - If loss: add to pending (customer owes more or we lost money)
        double newProfit = customer.totalProfit;
        double newPending = customer.totalPending;
        
        // Add previous profit (before cancellation)
        if (ticket.hasProfit) {
          newProfit += ticket.profit;
        }
        
        // Handle cancellation result
        if (isProfit) {
          // Cancellation resulted in profit - add to customer profit
          newProfit += cancellationProfit.abs();
        } else {
          // Cancellation resulted in loss - add to pending (debt)
          newPending += cancellationProfit.abs();
        }
        
        final updatedCustomer = customer.copyWith(
          totalRefund: newTotalRefund,
          totalProfit: newProfit,
          totalPending: newPending,
        );
        
        await _db.updateCustomer(updatedCustomer);
        
        // Update local customer in provider
        final customerIndex = appProvider.customers.indexWhere((c) => c.id == customer.id);
        if (customerIndex != -1) {
          appProvider.customers[customerIndex] = updatedCustomer;
        }
      }
      
      // CRITICAL: Use WalletService for refund to create proper wallet transaction
      if (ticket.bookingId.isNotEmpty && refundFromIRCTC > 0) {
        // Create wallet refund transaction using WalletService
        await WalletService().refundMoney(
          bookingId: ticket.bookingId,
          amount: refundFromIRCTC,
          ticketId: ticket.id,
          description: 'Cancellation refund - PNR: ${ticket.pnrNumber}',
          appProvider: appProvider,
        );
        
        _logger.info(
          'Wallet refund processed: +₹${refundFromIRCTC.toStringAsFixed(2)} for booking ID ${ticket.bookingId}',
          category: LogCategory.payment,
          data: {
            'bookingId': ticket.bookingId,
            'refundFromIRCTC': refundFromIRCTC,
          },
        );
      }
      
      // Create IRCTC refund income transaction if received from IRCTC
      if (refundFromIRCTC > 0) {
        final irctcRefundTransaction = AppTransaction(
          type: TransactionType.payment, // It's income (received from IRCTC)
          amount: refundFromIRCTC,
          date: DateTime.now(),
          customerId: ticket.customerId,
          customerName: ticket.customerName,
          ticketId: ticket.id,
          note: 'IRCTC refund received for cancelled ticket - PNR: ${ticket.pnrNumber}',
        );
        
        await _db.insertTransaction(irctcRefundTransaction);
      }
      
      // Reload accounting data to update dashboard
      await appProvider.loadAccountingData();
      
      // Log successful cancellation
      _logger.logRefund(
        ticketId: ticket.id,
        refundAmount: refundToCustomer,
        profitLoss: cancellationProfit,
        success: true,
      );
      
      _logger.info(
        'Ticket cancelled successfully',
        category: LogCategory.ticket,
        data: {
          'ticketId': ticket.id,
          'refundToCustomer': refundToCustomer,
          'refundFromIRCTC': refundFromIRCTC,
          'cancellationProfit': cancellationProfit,
          'isProfit': isProfit,
        },
      );
      
      return Result.success(updatedTicket);
      
    } catch (e, stackTrace) {
      _logger.error(
        'Failed to process cancellation',
        category: LogCategory.ticket,
        error: e,
        stackTrace: stackTrace,
      );
      
      return Result.failure(AppError.database(
        'Failed to process cancellation: $e',
        originalError: e,
        stackTrace: stackTrace,
      ));
    }
  }
  
  /// Process partial refund (when only part of the ticket amount is refunded)
  Future<Result<Ticket>> processPartialRefund({
    required Ticket ticket,
    required double partialRefundAmount,
    required String notes,
    required AppProvider appProvider,
  }) async {
    try {
      final remainingRefund = ticket.refundPending - partialRefundAmount;
      
      if (remainingRefund < 0) {
        return Result.failure(AppError.validation(
          'Refund amount exceeds pending refund',
          metadata: {
            'pendingRefund': ticket.refundPending,
            'requestedRefund': partialRefundAmount,
          },
        ));
      }
      
      // Calculate the actual refund impact
      final calculation = calculateRefund(
        ticketTotalAmount: ticket.price,
        amountPaid: ticket.paid,
        refundAmountGiven: partialRefundAmount,
      );
      
      // Update ticket
      final updatedTicket = ticket.copyWith(
        refundPending: remainingRefund,
        refundReceived: ticket.refundReceived + partialRefundAmount,
        notes: ticket.notes.isNotEmpty 
            ? '${ticket.notes}\n[Partial Refund] $notes' 
            : '[Partial Refund] $notes',
      );
      
      await _db.updateTicket(updatedTicket);
      
      // Update customer if applicable
      final customer = appProvider.getCustomerById(ticket.customerId);
      if (customer != null) {
        final updatedCustomer = customer.copyWith(
          totalRefund: customer.totalRefund + partialRefundAmount,
        );
        await _db.updateCustomer(updatedCustomer);
        
        final customerIndex = appProvider.customers.indexWhere((c) => c.id == customer.id);
        if (customerIndex != -1) {
          appProvider.customers[customerIndex] = updatedCustomer;
        }
      }
      
      // Create partial refund transaction
      final refundTransaction = AppTransaction(
        type: TransactionType.refund,
        amount: partialRefundAmount,
        date: DateTime.now(),
        customerId: ticket.customerId,
        customerName: ticket.customerName,
        ticketId: ticket.id,
        note: 'Partial refund for ticket ${ticket.pnrNumber}: $notes',
      );
      
      await _db.insertTransaction(refundTransaction);
      
      // Reload accounting data
      await appProvider.loadAccountingData();
      
      return Result.success(updatedTicket);
      
    } catch (e, stackTrace) {
      _logger.error(
        'Failed to process partial refund',
        category: LogCategory.payment,
        error: e,
        stackTrace: stackTrace,
      );
      
      return Result.failure(AppError.database(
        'Failed to process partial refund: $e',
        originalError: e,
        stackTrace: stackTrace,
      ));
    }
  }
  
  /// Rollback a cancellation (undo cancellation)
  Future<Result<Ticket>> rollbackCancellation({
    required Ticket ticket,
    required String reason,
    required AppProvider appProvider,
  }) async {
    try {
      if (ticket.status != TicketStatus.cancelled) {
        return Result.failure(AppError.invalidOperation(
          'Ticket is not cancelled',
          metadata: {'ticketId': ticket.id, 'currentStatus': ticket.status.name},
        ));
      }
      
      _logger.warning(
        'Rolling back cancellation for ticket ${ticket.id}',
        category: LogCategory.ticket,
        data: {
          'ticketId': ticket.id,
          'reason': reason,
          'cancellationData': ticket.cancellationData != null 
              ? ticket.cancellationData!.toMap() 
              : null,
        },
      );
      
      // Restore ticket status and clear cancellation data
      final restoredTicket = ticket.copyWith(
        status: TicketStatus.booked,
        refundAmount: 0,
        refundPending: 0,
        refundReceived: 0,
        clearCancellationData: true,
        notes: ticket.notes.isNotEmpty 
            ? '${ticket.notes}\n[Rollback] Cancellation reversed: $reason' 
            : '[Rollback] Cancellation reversed: $reason',
      );
      
      await _db.updateTicket(restoredTicket);
      
      // Update local list
      final index = appProvider.tickets.indexWhere((t) => t.id == ticket.id);
      if (index != -1) {
        appProvider.tickets[index] = restoredTicket;
      }
      
      // Reverse customer financials
      final customer = appProvider.getCustomerById(ticket.customerId);
      if (customer != null && ticket.cancellationData != null) {
        // Reverse the refund from customer stats
        final cancellationData = ticket.cancellationData!;
        
        // Reverse the wallet update if booking ID was specified
        if (ticket.bookingId.isNotEmpty && cancellationData.refundFromIRCTC > 0) {
          final bookingIndex = appProvider.bookingIds.indexWhere((b) => b.id == ticket.bookingId);
          if (bookingIndex != -1) {
            final bookingId = appProvider.bookingIds[bookingIndex];
            final updatedBookingId = bookingId.copyWith(
              balance: (bookingId.balance - cancellationData.refundFromIRCTC).clamp(0, double.infinity),
              totalRefund: (bookingId.totalRefund - cancellationData.refundFromIRCTC).clamp(0, double.infinity),
            );
            await appProvider.updateBookingId(updatedBookingId);
          }
        }
        
        // Reverse customer stats
        final updatedCustomer = customer.copyWith(
          totalRefund: (customer.totalRefund - cancellationData.refundToCustomer).clamp(0, double.infinity),
        );
        await _db.updateCustomer(updatedCustomer);
        
        final customerIndex = appProvider.customers.indexWhere((c) => c.id == customer.id);
        if (customerIndex != -1) {
          appProvider.customers[customerIndex] = updatedCustomer;
        }
      }
      
      // Create rollback transaction
      final rollbackTransaction = AppTransaction(
        type: TransactionType.payment,
        amount: 0,
        date: DateTime.now(),
        customerId: ticket.customerId,
        customerName: ticket.customerName,
        ticketId: ticket.id,
        note: 'Cancellation reversed: $reason',
      );
      
      await _db.insertTransaction(rollbackTransaction);
      
      // Reload accounting
      await appProvider.loadAccountingData();
      
      return Result.success(restoredTicket);
      
    } catch (e, stackTrace) {
      _logger.error(
        'Failed to rollback cancellation',
        category: LogCategory.ticket,
        error: e,
        stackTrace: stackTrace,
      );
      
      return Result.failure(AppError.database(
        'Failed to rollback cancellation: $e',
        originalError: e,
        stackTrace: stackTrace,
      ));
    }
  }
  
  /// Get cancellation history for a customer
  Future<List<AppTransaction>> getCancellationHistory(String customerId) async {
    final transactions = await _db.getTransactionsByCustomerId(customerId);
    return transactions.where((t) => t.type == TransactionType.refund).toList();
  }
  
  /// Get total profit/loss from cancellations
  Future<Map<String, double>> getCancellationStats({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final transactions = await _db.getAllTransactions();
    
    double totalRefunds = 0.0;
    for (var t in transactions) {
      if (t.type != TransactionType.refund) continue;
      
      if (startDate != null && t.date.isBefore(startDate)) continue;
      if (endDate != null && t.date.isAfter(endDate)) continue;
      
      totalRefunds += t.amount;
    }
    
    // This is a simplified calculation - in production, you'd track profit separately
    return {
      'totalRefunds': totalRefunds,
      'netCancellationImpact': -totalRefunds, // Negative because refunds are expenses
    };
  }
  
  /// Preview cancellation calculation without actually processing
  /// Returns the expected profit/loss for a cancellation
  double previewCancellationProfit({
    required double ticketPrice,
    required double customerPaid,
    required double refundToCustomer,
    required double refundFromIRCTC,
  }) {
    // Formula: profit = customerPaid - ticketPrice - refundToCustomer + refundFromIRCTC
    return customerPaid - ticketPrice - refundToCustomer + refundFromIRCTC;
  }
  
  /// Validate cancellation inputs
  /// Returns null if valid, or error message if invalid
  String? validateCancellation({
    required double ticketPrice,
    required double customerPaid,
    required double refundToCustomer,
    required double refundFromIRCTC,
  }) {
    // Validate refundToCustomer
    if (refundToCustomer < 0) {
      return 'Refund to customer cannot be negative';
    }
    
    // Validate refundFromIRCTC
    if (refundFromIRCTC < 0) {
      return 'Refund from IRCTC cannot be negative';
    }
    
    // Warning if refundToCustomer > customerPaid (giving more than received)
    if (refundToCustomer > customerPaid + 100) { // Allow small discrepancy
      return 'Warning: Refund to customer exceeds amount paid by customer';
    }
    
    return null;
  }
}



/// Global refund service instance
final refundService = RefundService();
