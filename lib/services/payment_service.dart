import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/models.dart';
import '../providers/app_provider.dart';
import 'logger_service.dart';
import 'database_service.dart';
import 'accounting_service.dart';
import '../utils/result.dart';

/// Payment operation result with detailed information
class PaymentOperationResult {
  final bool success;
  final String? error;
  final Payment? payment;
  final Ticket? updatedTicket;
  final Customer? updatedCustomer;
  final AppTransaction? transaction;
  final Map<String, dynamic>? metadata;

  PaymentOperationResult({
    required this.success,
    this.error,
    this.payment,
    this.updatedTicket,
    this.updatedCustomer,
    this.transaction,
    this.metadata,
  });
}

/// Payment service for handling all payment operations
/// Provides robust validation, transaction management, and rollback capabilities
class PaymentService {
  static final PaymentService _instance = PaymentService._internal();
  factory PaymentService() => _instance;
  PaymentService._internal();

  final DatabaseService _db = DatabaseService();
  final LoggerService _logger = logger;

  // Maximum payment amount to prevent errors
  static const double maxPaymentAmount = 1000000.0;
  static const double minPaymentAmount = 0.01;

  // Validation rules
  static const List<String> validPaymentMethods = ['cash', 'upi', 'bank'];

  /// Validate payment input
  ///
  /// [amount] - Payment amount
  /// [method] - Payment method (cash, upi, bank)
  /// [ticketPrice] - Total ticket price
  /// [currentPaid] - Amount already paid towards this ticket
  ///
  /// Returns a result with validation status and any warnings about overpayment
  Result<PaymentValidationResult> validatePayment({
    required double amount,
    required String method,
    double? ticketPrice,
    double? currentPaid,
  }) {
    // Validate amount
    if (amount <= 0) {
      _logger.warning(
        'Invalid payment amount: $amount',
        category: LogCategory.payment,
      );
      return Result.failure(
        AppError.validation(
          'Payment amount must be greater than zero',
          metadata: {'amount': amount},
        ),
      );
    }

    if (amount > maxPaymentAmount) {
      _logger.warning(
        'Payment amount exceeds maximum: $amount > $maxPaymentAmount',
        category: LogCategory.payment,
      );
      return Result.failure(
        AppError.validation(
          'Payment amount exceeds maximum limit of ₹${maxPaymentAmount.toStringAsFixed(0)}',
          metadata: {'amount': amount, 'maxAllowed': maxPaymentAmount},
        ),
      );
    }

    // Validate method
    if (!validPaymentMethods.contains(method.toLowerCase())) {
      _logger.warning(
        'Invalid payment method: $method',
        category: LogCategory.payment,
      );
      return Result.failure(
        AppError.validation(
          'Invalid payment method',
          metadata: {'method': method},
        ),
      );
    }

    // Calculate pending amount and check for overpayment
    if (ticketPrice != null && currentPaid != null) {
      final pendingAmount = (ticketPrice - currentPaid).clamp(
        0.0,
        double.infinity,
      );
      final overpayment = amount - pendingAmount;

      if (overpayment > 0) {
        _logger.warning(
          'Payment exceeds ticket amount by ₹${overpayment.toStringAsFixed(2)}',
          category: LogCategory.payment,
          data: {
            'ticketPrice': ticketPrice,
            'currentPaid': currentPaid,
            'paymentAmount': amount,
            'overpayment': overpayment,
          },
        );

        // Return warning result if overpayment is significant
        final result = PaymentValidationResult.withWarning(
          remainingAmount: pendingAmount,
          overpaymentAmount: overpayment,
          warning:
              'Payment exceeds pending amount by ₹${overpayment.toStringAsFixed(2)}. This will be recorded as profit.',
        );
        return Result.success(result);
      }
    }

    return Result.success(PaymentValidationResult.success());
  }

  /// Process a new payment for a ticket
  Future<Result<Payment>> processPayment({
    required AppProvider appProvider,
    required String ticketId,
    required double amount,
    required PaymentMethod method,
    String? notes,
    DateTime? paymentDate,
  }) async {
    try {
      _logger.info(
        'Processing payment',
        category: LogCategory.payment,
        data: {'ticketId': ticketId, 'amount': amount, 'method': method.name},
      );

      // Get ticket
      final ticket = appProvider.getTicketById(ticketId);
      if (ticket == null) {
        _logger.error(
          'Ticket not found',
          category: LogCategory.payment,
          data: {'ticketId': ticketId},
        );
        return Result.failure(AppError.notFound('Ticket', id: ticketId));
      }

      // Validate payment
      final validation = validatePayment(
        amount: amount,
        method: method.name,
        ticketPrice: ticket.price,
        currentPaid: ticket.paid,
      );

      if (validation.isError) {
        return Result.failure(validation.error);
      }

      // Check if ticket is cancelled
      if (ticket.status == TicketStatus.cancelled) {
        _logger.warning(
          'Cannot add payment to cancelled ticket',
          category: LogCategory.payment,
          data: {'ticketId': ticketId, 'status': ticket.status.name},
        );
        return Result.failure(
          AppError.invalidOperation(
            'Cannot add payment to a cancelled ticket',
            metadata: {'ticketId': ticketId, 'status': ticket.status.name},
          ),
        );
      }

      // Calculate payment allocation
      // Allow overpayment - if payment exceeds pending amount, update sellingPrice to match new total
      final pendingAmount = (ticket.price - ticket.customerPaid).clamp(
        0.0,
        double.infinity,
      );

      // Calculate new selling price if overpayment
      double newSellingPrice = ticket.price;
      double amountForTicket = amount;

      if (amount > pendingAmount) {
        // Overpayment: update sellingPrice to equal new total paid
        newSellingPrice = ticket.customerPaid + amount;
        amountForTicket = amount;
      }

      // Create payment record
      final payment = Payment(
        ticketId: ticketId,
        customerId: ticket.customerId,
        paymentType: PaymentType.payment,
        method: method,
        amount: amount,
        notes: notes ?? '',
        paymentDate: paymentDate ?? DateTime.now(),
      );

      // CRITICAL: Write to Firestore BEFORE saving locally for persistence
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid != null) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('payments')
            .doc(payment.id)
            .set(payment.toMap());
      }

      // Save payment locally
      await _db.insertPayment(payment);

      // CRITICAL: DO NOT touch wallet when payment is added
      // Only update customerPaid - wallet was already deducted when ticket was created
      // Update ticket paid amount AND sellingPrice if overpaid
      final newPaidAmount = ticket.customerPaid + amountForTicket;
      final updatedTicket = ticket.copyWith(
        customerPaid: newPaidAmount,
        paidAmount: newPaidAmount, // Keep legacy field in sync
        sellingPrice: newSellingPrice, // Update sellingPrice if overpaid
        totalAmount: newSellingPrice, // Keep totalAmount in sync
        notes: ticket.notes,
      );

      await _db.updateTicket(updatedTicket);

      // Update local ticket list
      final ticketIndex = appProvider.tickets.indexWhere(
        (t) => t.id == ticketId,
      );
      if (ticketIndex != -1) {
        appProvider.tickets[ticketIndex] = updatedTicket;
      }

      // Create payment transaction for accounting
      final customer = appProvider.getCustomerById(ticket.customerId);
      final transaction = AppTransaction(
        type: TransactionType.payment,
        amount: amount,
        date: DateTime.now(),
        customerId: ticket.customerId,
        customerName: customer?.name,
        ticketId: ticketId,
        note: notes ?? 'Payment received',
      );

      await _db.insertTransaction(transaction);

      // Update customer financials
      // Overpayment increases profit (new sellingPrice - old sellingPrice = extra paid)
      if (customer != null) {
        final excessAmount = (newSellingPrice - ticket.price).clamp(
          0.0,
          double.infinity,
        );
        final newTotalPaid = customer.totalPaid + amountForTicket;
        final newTotalProfit = customer.totalProfit + excessAmount;

        final financials = AccountingService.calculateFinancials(
          customer.totalTicketAmount,
          newTotalPaid,
        );

        final updatedCustomer = customer.copyWith(
          totalPaid: newTotalPaid,
          totalPending: financials['pending']!,
          totalProfit: newTotalProfit,
        );

        await _db.updateCustomer(updatedCustomer);

        // Update local customer list
        final customerIndex = appProvider.customers.indexWhere(
          (c) => c.id == customer.id,
        );
        if (customerIndex != -1) {
          appProvider.customers[customerIndex] = updatedCustomer;
        }
      }

      // Refresh accounting data
      await appProvider.loadAccountingData();

      // Log success
      _logger.logPayment(
        operation: 'received',
        paymentId: payment.id,
        amount: amount,
        success: true,
        details: {
          'ticketId': ticketId,
          'method': method.name,
          'newPaidAmount': newPaidAmount,
          'remainingAmount': ticket.pendingAmount,
        },
      );

      return Result.success(payment);
    } catch (e, stackTrace) {
      _logger.error(
        'Failed to process payment',
        category: LogCategory.payment,
        error: e,
        stackTrace: stackTrace,
        data: {'ticketId': ticketId, 'amount': amount},
      );

      return Result.failure(
        AppError.payment(
          'Failed to process payment: $e',
          originalError: e,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  /// Process refund payment
  Future<Result<Payment>> processRefund({
    required AppProvider appProvider,
    required String ticketId,
    required double amount,
    required PaymentMethod method,
    String? notes,
  }) async {
    try {
      // Get ticket
      final ticket = appProvider.getTicketById(ticketId);
      if (ticket == null) {
        return Result.failure(AppError.notFound('Ticket', id: ticketId));
      }

      // Validate refund amount
      if (amount <= 0) {
        return Result.failure(
          AppError.validation('Refund amount must be greater than zero'),
        );
      }

      // Create refund record
      final refund = Payment(
        ticketId: ticketId,
        customerId: ticket.customerId,
        paymentType: PaymentType.refund,
        method: method,
        amount: amount,
        notes: notes ?? 'Refund',
        paymentDate: DateTime.now(),
      );

      // CRITICAL: Write to Firestore BEFORE saving locally for persistence
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid != null) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('payments')
            .doc(refund.id)
            .set(refund.toMap());
      }

      // Save refund locally
      await _db.insertPayment(refund);

      // Update ticket
      final updatedTicket = ticket.copyWith(
        refundReceived: ticket.refundReceived + amount,
        refundPending: (ticket.refundPending - amount).clamp(
          0,
          double.infinity,
        ),
      );

      await _db.updateTicket(updatedTicket);

      // Update local list
      final ticketIndex = appProvider.tickets.indexWhere(
        (t) => t.id == ticketId,
      );
      if (ticketIndex != -1) {
        appProvider.tickets[ticketIndex] = updatedTicket;
      }

      // Create refund transaction
      final customer = appProvider.getCustomerById(ticket.customerId);
      final transaction = AppTransaction(
        type: TransactionType.refund,
        amount: amount,
        date: DateTime.now(),
        customerId: ticket.customerId,
        customerName: customer?.name,
        ticketId: ticketId,
        note: notes ?? 'Refund issued',
      );

      await _db.insertTransaction(transaction);

      // Update customer
      if (customer != null) {
        final updatedCustomer = customer.copyWith(
          totalRefund: customer.totalRefund + amount,
          totalPending: customer.totalPending + amount,
        );

        await _db.updateCustomer(updatedCustomer);

        final customerIndex = appProvider.customers.indexWhere(
          (c) => c.id == customer.id,
        );
        if (customerIndex != -1) {
          appProvider.customers[customerIndex] = updatedCustomer;
        }
      }

      // Refresh accounting
      await appProvider.loadAccountingData();

      _logger.logRefund(
        ticketId: ticketId,
        refundAmount: amount,
        profitLoss: 0,
        success: true,
      );

      return Result.success(refund);
    } catch (e, stackTrace) {
      _logger.error(
        'Failed to process refund',
        category: LogCategory.payment,
        error: e,
        stackTrace: stackTrace,
      );

      return Result.failure(
        AppError.payment(
          'Failed to process refund: $e',
          originalError: e,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  /// Cancel/delete a payment with rollback
  Future<Result<void>> cancelPayment({
    required AppProvider appProvider,
    required String paymentId,
    required String reason,
  }) async {
    try {
      _logger.info(
        'Cancelling payment',
        category: LogCategory.payment,
        data: {'paymentId': paymentId, 'reason': reason},
      );

      // Get all payments to find the one to cancel
      final payments = appProvider.payments;
      final payment = payments.firstWhere(
        (p) => p.id == paymentId,
        orElse: () => throw Exception('Payment not found'),
      );

      // Get associated ticket
      final ticket = appProvider.getTicketById(payment.ticketId);
      if (ticket == null) {
        return Result.failure(
          AppError.notFound('Ticket', id: payment.ticketId),
        );
      }

      // Reverse the payment effect on ticket
      final newPaidAmount = (ticket.paidAmount - payment.amount)
          .clamp(0.0, double.infinity)
          .toDouble();
      final updatedTicket = ticket.copyWith(paidAmount: newPaidAmount);

      await _db.updateTicket(updatedTicket);

      // Update local list
      final ticketIndex = appProvider.tickets.indexWhere(
        (t) => t.id == ticket.id,
      );
      if (ticketIndex != -1) {
        appProvider.tickets[ticketIndex] = updatedTicket;
      }

      // Reverse effect on customer
      final customer = appProvider.getCustomerById(payment.customerId);
      if (customer != null) {
        final newPaid = (customer.totalPaid - payment.amount)
            .clamp(0.0, double.infinity)
            .toDouble();
        final financials = AccountingService.calculateFinancials(
          customer.totalTicketAmount,
          newPaid,
        );

        final updatedCustomer = customer.copyWith(
          totalPaid: newPaid,
          totalPending: financials['pending']!,
          totalProfit: financials['profit']!,
        );

        await _db.updateCustomer(updatedCustomer);

        final customerIndex = appProvider.customers.indexWhere(
          (c) => c.id == customer.id,
        );
        if (customerIndex != -1) {
          appProvider.customers[customerIndex] = updatedCustomer;
        }
      }

      // Delete payment from database (soft delete would be better in production)
      await _db.deletePayment(paymentId);

      // Refresh accounting
      await appProvider.loadAccountingData();

      _logger.logPayment(
        operation: 'cancelled',
        paymentId: paymentId,
        amount: payment.amount,
        success: true,
        details: {'reason': reason},
      );

      return Result.success(null);
    } catch (e, stackTrace) {
      _logger.error(
        'Failed to cancel payment',
        category: LogCategory.payment,
        error: e,
        stackTrace: stackTrace,
        data: {'paymentId': paymentId},
      );

      return Result.failure(
        AppError.payment(
          'Failed to cancel payment: $e',
          originalError: e,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  /// Get payment history for a ticket
  Future<List<Payment>> getPaymentHistory(String ticketId) async {
    return await _db.getPaymentsByTicketId(ticketId);
  }

  /// Get payment history for a customer
  Future<List<Payment>> getCustomerPaymentHistory(String customerId) async {
    final payments = await _db.getPaymentsByCustomerId(customerId);
    return payments;
  }

  /// Calculate payment summary for a customer
  Future<Map<String, double>> getPaymentSummary(String customerId) async {
    final payments = await getCustomerPaymentHistory(customerId);

    double totalPayments = 0;
    double totalRefunds = 0;

    for (var p in payments) {
      if (p.paymentType == PaymentType.payment) {
        totalPayments += p.amount;
      } else if (p.paymentType == PaymentType.refund) {
        totalRefunds += p.amount;
      }
    }

    return {
      'totalPayments': totalPayments,
      'totalRefunds': totalRefunds,
      'netPayments': totalPayments - totalRefunds,
    };
  }

  /// Batch process multiple payments
  Future<Result<List<Payment>>> batchProcessPayments({
    required AppProvider appProvider,
    required List<BatchPaymentRequest> requests,
  }) async {
    final List<Payment> successfulPayments = [];
    final List<String> errors = [];

    for (final request in requests) {
      final result = await processPayment(
        appProvider: appProvider,
        ticketId: request.ticketId,
        amount: request.amount,
        method: request.method,
        notes: request.notes,
      );

      if (result.isSuccess) {
        successfulPayments.add(result.data);
      } else {
        errors.add('${request.ticketId}: ${result.error.message}');
      }
    }

    if (errors.isNotEmpty && successfulPayments.isEmpty) {
      return Result.failure(
        AppError.payment('All payments failed: ${errors.join(', ')}'),
      );
    }

    if (errors.isNotEmpty) {
      _logger.warning(
        'Some payments in batch failed',
        category: LogCategory.payment,
        data: {
          'successful': successfulPayments.length,
          'failed': errors.length,
          'errors': errors,
        },
      );
    }

    return Result.success(successfulPayments);
  }
}

/// Batch payment request
class BatchPaymentRequest {
  final String ticketId;
  final double amount;
  final PaymentMethod method;
  final String? notes;

  BatchPaymentRequest({
    required this.ticketId,
    required this.amount,
    required this.method,
    this.notes,
  });
}

/// Global payment service instance
final paymentService = PaymentService();
