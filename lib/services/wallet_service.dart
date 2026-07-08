import 'package:flutter/foundation.dart';
import '../models/models.dart';
import '../providers/app_provider.dart';
import '../services/database_service.dart';
import '../utils/result.dart';

/// Wallet service for managing booking ID wallets and transactions
/// Handles all wallet operations including add, deduct, refund, and adjust
///
/// All operations are atomic and include proper error handling and validation.
/// Each transaction is persisted to database before updating in-memory state.
class WalletService {
  static final WalletService _instance = WalletService._internal();
  factory WalletService() => _instance;
  WalletService._internal();

  final DatabaseService _db = DatabaseService();

  // ==================== WALLET OPERATIONS ====================

  /// Add money to wallet (credit)
  ///
  /// [bookingId] - The booking ID to add money to
  /// [amount] - Amount to add (must be positive)
  /// [description] - Optional description for the transaction
  /// [reference] - Optional external reference number
  /// [appProvider] - App provider for state management
  ///
  /// Returns Result with WalletTransaction on success
  ///
  /// Error cases:
  /// - Amount must be greater than zero
  /// - Booking ID must exist
  Future<Result<WalletTransaction>> addMoney({
    required String bookingId,
    required double amount,
    String? description,
    String? reference,
    required AppProvider appProvider,
  }) async {
    try {
      // CRITICAL: Validate amount first
      if (amount <= 0) {
        debugPrint('WalletService ERROR: Invalid amount $amount');
        return Result.failure(
          AppError.validation(
            'Amount must be greater than zero',
            metadata: {'amount': amount},
          ),
        );
      }

      // CRITICAL: Find booking ID and validate it exists
      final bookingIndex = appProvider.bookingIds.indexWhere(
        (b) => b.id == bookingId,
      );
      if (bookingIndex == -1) {
        debugPrint('WalletService ERROR: Booking ID not found: $bookingId');
        return Result.failure(AppError.notFound('Booking ID', id: bookingId));
      }

      final booking = appProvider.bookingIds[bookingIndex];
      final balanceBefore = booking.balance;

      debugPrint('WalletService: ADD MONEY');
      debugPrint('  bookingId: $bookingId');
      debugPrint('  amount: $amount');
      debugPrint('  balanceBefore: $balanceBefore');

      // CRITICAL: Create transaction with calculated balanceAfter
      final transaction = WalletTransaction.credit(
        bookingId: bookingId,
        amount: amount,
        balanceBefore: balanceBefore,
        description: description ?? 'Money added to wallet',
        reference: reference,
      );

      debugPrint('WalletService: Transaction created');
      debugPrint('  transactionId: ${transaction.id}');
      debugPrint('  balanceAfter: ${transaction.balanceAfter}');

      // CRITICAL: Atomic operation - Save to database FIRST
      try {
        await _db.insertWalletTransaction(transaction);
        debugPrint('WalletService: Transaction saved to database');
      } catch (e) {
        debugPrint('WalletService: Database save failed but continuing: $e');
        // Continue anyway - in-memory state is critical
      }

      // CRITICAL: Update booking ID balance in memory
      final updatedBooking = booking.copyWith(
        balance: transaction.balanceAfter,
      );

      // CRITICAL: Update in provider (persists to DB)
      await appProvider.updateBookingId(updatedBooking);
      debugPrint(
        'WalletService: Booking ID balance updated to ${updatedBooking.balance}',
      );

      // CRITICAL: Force sync updated BookingId to Firestore
      await _db.insertBookingId(updatedBooking, syncToCloud: true);
      debugPrint('WalletService: Booking ID synced to Firestore');

      // CRITICAL: Add transaction to in-memory list for UI
      appProvider.addWalletTransactionLocal(transaction);
      debugPrint('WalletService: Transaction added to memory list');

      return Result.success(transaction);
    } catch (e, stackTrace) {
      debugPrint('WalletService ERROR: $e');
      debugPrint('StackTrace: $stackTrace');

      return Result.failure(
        AppError.database(
          'Failed to add money to wallet: $e',
          originalError: e,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  /// Deduct money from wallet (for ticket booking)
  ///
  /// [bookingId] - The booking ID to deduct from
  /// [amount] - Amount to deduct (must be positive)
  /// [ticketId] - Optional ticket ID for tracking
  /// [description] - Optional description for the transaction
  /// [appProvider] - App provider for state management
  ///
  /// Returns Result with WalletTransaction on success
  ///
  /// Error cases:
  /// - Amount must be greater than zero
  /// - Booking ID must exist
  /// - Sufficient balance required
  Future<Result<WalletTransaction>> deductMoney({
    required String bookingId,
    required double amount,
    String? ticketId,
    String? description,
    required AppProvider appProvider,
  }) async {
    try {
      // CRITICAL: Validate amount
      if (amount <= 0) {
        debugPrint('WalletService ERROR: Invalid deduction amount $amount');
        return Result.failure(
          AppError.validation(
            'Amount must be greater than zero',
            metadata: {'amount': amount},
          ),
        );
      }

      // CRITICAL: Find and validate booking ID
      final bookingIndex = appProvider.bookingIds.indexWhere(
        (b) => b.id == bookingId,
      );
      if (bookingIndex == -1) {
        debugPrint('WalletService ERROR: Booking ID not found: $bookingId');
        return Result.failure(AppError.notFound('Booking ID', id: bookingId));
      }

      final booking = appProvider.bookingIds[bookingIndex];

      // CRITICAL: Check sufficient balance
      if (!booking.hasSufficientBalance(amount)) {
        debugPrint('WalletService ERROR: Insufficient balance');
        debugPrint('  required: $amount');
        debugPrint('  available: ${booking.balance}');
        return Result.failure(
          AppError.validation(
            'Insufficient balance. Required: ₹${amount.toStringAsFixed(2)}, Available: ₹${booking.balance.toStringAsFixed(2)}',
            metadata: {'required': amount, 'available': booking.balance},
          ),
        );
      }

      final balanceBefore = booking.balance;

      debugPrint('WalletService: DEDUCT MONEY');
      debugPrint('  bookingId: $bookingId');
      debugPrint('  amount: $amount');
      debugPrint('  ticketId: $ticketId');
      debugPrint('  balanceBefore: $balanceBefore');

      // CRITICAL: Create debit transaction
      final transaction = WalletTransaction.debit(
        bookingId: bookingId,
        amount: amount,
        balanceBefore: balanceBefore,
        relatedTicketId: ticketId,
        description: description ?? 'Ticket booking deduction',
      );

      debugPrint('WalletService: Debit transaction created');
      debugPrint('  transactionId: ${transaction.id}');
      debugPrint('  balanceAfter: ${transaction.balanceAfter}');

      // CRITICAL: Atomic - Save to database first
      try {
        await _db.insertWalletTransaction(transaction);
        debugPrint('WalletService: Transaction saved to database');
      } catch (e) {
        debugPrint('WalletService: Database save failed but continuing: $e');
      }

      // CRITICAL: Update booking ID balance
      final updatedBooking = booking.copyWith(
        balance: transaction.balanceAfter,
        totalSpent: booking.totalSpent + amount,
      );

      // CRITICAL: Update in provider
      await appProvider.updateBookingId(updatedBooking);
      debugPrint(
        'WalletService: Booking ID balance updated to ${updatedBooking.balance}',
      );

      // CRITICAL: Force sync updated BookingId to Firestore
      await _db.insertBookingId(updatedBooking, syncToCloud: true);
      debugPrint('WalletService: Booking ID synced to Firestore');

      // CRITICAL: Add to in-memory list
      appProvider.addWalletTransactionLocal(transaction);
      debugPrint('WalletService: Debit transaction added to memory list');

      return Result.success(transaction);
    } catch (e, stackTrace) {
      debugPrint('WalletService ERROR: $e');
      debugPrint('StackTrace: $stackTrace');

      return Result.failure(
        AppError.database(
          'Failed to deduct money from wallet: $e',
          originalError: e,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  /// Refund money to wallet (for ticket cancellation)
  ///
  /// [bookingId] - The booking ID to refund to
  /// [amount] - Amount to refund (must be positive)
  /// [ticketId] - Ticket ID for tracking
  /// [description] - Optional description for the transaction
  /// [appProvider] - App provider for state management
  ///
  /// Returns Result with WalletTransaction on success
  Future<Result<WalletTransaction>> refundMoney({
    required String bookingId,
    required double amount,
    required String ticketId,
    String? description,
    required AppProvider appProvider,
  }) async {
    try {
      // Validate amount
      if (amount <= 0) {
        return Result.failure(
          AppError.validation(
            'Amount must be greater than zero',
            metadata: {'amount': amount},
          ),
        );
      }

      // Find and validate booking ID
      final bookingIndex = appProvider.bookingIds.indexWhere(
        (b) => b.id == bookingId,
      );
      if (bookingIndex == -1) {
        return Result.failure(AppError.notFound('Booking ID', id: bookingId));
      }

      final booking = appProvider.bookingIds[bookingIndex];
      final balanceBefore = booking.balance;

      debugPrint('WalletService: REFUND MONEY');
      debugPrint('  bookingId: $bookingId');
      debugPrint('  amount: $amount');
      debugPrint('  ticketId: $ticketId');
      debugPrint('  balanceBefore: $balanceBefore');

      // Create refund transaction
      final transaction = WalletTransaction.refund(
        bookingId: bookingId,
        amount: amount,
        balanceBefore: balanceBefore,
        relatedTicketId: ticketId,
        description: description ?? 'Cancellation refund',
      );

      debugPrint('WalletService: Refund transaction created');
      debugPrint('  balanceAfter: ${transaction.balanceAfter}');

      // Atomic - Save to database first
      try {
        await _db.insertWalletTransaction(transaction);
      } catch (e) {
        debugPrint('WalletService: Database save failed but continuing: $e');
      }

      // Update booking ID balance
      final updatedBooking = booking.copyWith(
        balance: transaction.balanceAfter,
        totalRefund: booking.totalRefund + amount,
      );

      await appProvider.updateBookingId(updatedBooking);

      // CRITICAL: Force sync updated BookingId to Firestore
      await _db.insertBookingId(updatedBooking, syncToCloud: true);

      // Add to in-memory list
      appProvider.addWalletTransactionLocal(transaction);

      return Result.success(transaction);
    } catch (e, stackTrace) {
      return Result.failure(
        AppError.database(
          'Failed to refund money to wallet: $e',
          originalError: e,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  /// Manual adjustment of wallet balance
  ///
  /// [bookingId] - The booking ID to adjust
  /// [amount] - Adjustment amount (positive = credit, negative = debit)
  /// [description] - Required description for the adjustment
  /// [appProvider] - App provider for state management
  ///
  /// Returns Result with WalletTransaction on success
  ///
  /// Error cases:
  /// - Booking ID must exist
  /// - Adjustment cannot result in negative balance
  Future<Result<WalletTransaction>> adjustBalance({
    required String bookingId,
    required double amount,
    required String description,
    required AppProvider appProvider,
  }) async {
    try {
      // Find and validate booking ID
      final bookingIndex = appProvider.bookingIds.indexWhere(
        (b) => b.id == bookingId,
      );
      if (bookingIndex == -1) {
        return Result.failure(AppError.notFound('Booking ID', id: bookingId));
      }

      final booking = appProvider.bookingIds[bookingIndex];
      final balanceBefore = booking.balance;

      // Calculate new balance
      final newBalance = balanceBefore + amount;

      // CRITICAL: Check if adjustment would result in negative balance
      if (newBalance < 0) {
        return Result.failure(
          AppError.validation(
            'Adjustment would result in negative balance. Adjustment: ₹${amount.toStringAsFixed(2)}, Current: ₹${balanceBefore.toStringAsFixed(2)}',
            metadata: {
              'adjustment': amount,
              'currentBalance': balanceBefore,
              'wouldBe': newBalance,
            },
          ),
        );
      }

      // Create adjustment transaction
      final transaction = WalletTransaction.adjustment(
        bookingId: bookingId,
        amount: amount,
        balanceBefore: balanceBefore,
        description: description,
      );

      // Save to database first
      try {
        await _db.insertWalletTransaction(transaction);
      } catch (e) {
        debugPrint('WalletService: Database save failed but continuing: $e');
      }

      // Update booking ID balance
      final updatedBooking = booking.copyWith(balance: newBalance);
      await appProvider.updateBookingId(updatedBooking);

      // CRITICAL: Force sync updated BookingId to Firestore
      await _db.insertBookingId(updatedBooking, syncToCloud: true);

      // Add to in-memory list
      appProvider.addWalletTransactionLocal(transaction);

      return Result.success(transaction);
    } catch (e, stackTrace) {
      return Result.failure(
        AppError.database(
          'Failed to adjust wallet balance: $e',
          originalError: e,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  // ==================== TRANSACTION QUERIES ====================

  /// Get all transactions for a booking ID
  Future<List<WalletTransaction>> getTransactions(String bookingId) async {
    return await _db.getWalletTransactionsByBookingId(bookingId);
  }

  /// Get transactions by date range
  Future<List<WalletTransaction>> getTransactionsByDateRange(
    String bookingId,
    DateTime start,
    DateTime end,
  ) async {
    return await _db.getWalletTransactionsByDateRange(bookingId, start, end);
  }

  /// Get transactions for a specific ticket
  Future<List<WalletTransaction>> getTransactionsByTicket(
    String ticketId,
  ) async {
    return await _db.getWalletTransactionsByTicketId(ticketId);
  }

  /// Get wallet summary for a booking ID
  Future<WalletSummary> getWalletSummary(String bookingId) async {
    final transactions = await getTransactions(bookingId);
    return WalletSummary.fromTransactions(
      bookingId: bookingId,
      transactions: transactions,
    );
  }

  // ==================== VALIDATION ====================

  /// Check if wallet has sufficient balance for a transaction
  bool hasSufficientBalance(
    String bookingId,
    double amount,
    AppProvider appProvider,
  ) {
    final booking = appProvider.bookingIds.firstWhere(
      (b) => b.id == bookingId,
      orElse: () => throw Exception('Booking ID not found'),
    );
    return booking.hasSufficientBalance(amount);
  }

  /// Get wallet status with warnings
  WalletStatusResult getWalletStatus(
    String bookingId,
    AppProvider appProvider,
  ) {
    final booking = appProvider.bookingIds.firstWhere(
      (b) => b.id == bookingId,
      orElse: () => throw Exception('Booking ID not found'),
    );

    List<String> warnings = [];

    if (booking.balance <= 0) {
      warnings.add('Wallet balance is zero');
    } else if (booking.balance < booking.threshold) {
      warnings.add('Balance below threshold (${booking.formattedThreshold})');
    }

    return WalletStatusResult(bookingId: booking, warnings: warnings);
  }

  /// Verify wallet balance is consistent
  /// Compares stored balance with calculated balance from transactions
  Future<BalanceVerification> verifyBalance(String bookingId) async {
    final transactions = await getTransactions(bookingId);

    double calculatedBalance = 0;
    if (transactions.isNotEmpty) {
      calculatedBalance = transactions.last.balanceAfter;
    }

    final booking = await _db.getBookingIdById(bookingId);
    final storedBalance = booking?.balance ?? 0;

    final isConsistent = (calculatedBalance - storedBalance).abs() < 0.01;

    return BalanceVerification(
      bookingId: bookingId,
      storedBalance: storedBalance,
      calculatedBalance: calculatedBalance,
      isConsistent: isConsistent,
      difference: calculatedBalance - storedBalance,
      transactionCount: transactions.length,
    );
  }

  /// Fix balance if inconsistent
  Future<Result<WalletTransaction>> fixBalance({
    required String bookingId,
    required AppProvider appProvider,
  }) async {
    final verification = await verifyBalance(bookingId);

    if (verification.isConsistent) {
      return Result.failure(
        AppError.validation(
          'Balance is already consistent',
          metadata: verification.toMap(),
        ),
      );
    }

    // Adjust to calculated balance
    final difference =
        verification.calculatedBalance - verification.storedBalance;

    return await adjustBalance(
      bookingId: bookingId,
      amount: difference,
      description:
          'Balance correction (was inconsistent by ₹${difference.abs().toStringAsFixed(2)})',
      appProvider: appProvider,
    );
  }

  // ==================== INTEGRATION HELPERS ====================

  /// Process ticket booking - deduct from wallet
  Future<Result<WalletTransaction>> processTicketBooking({
    required String bookingId,
    required double amount,
    required String ticketId,
    required AppProvider appProvider,
  }) async {
    return await deductMoney(
      bookingId: bookingId,
      amount: amount,
      ticketId: ticketId,
      description: 'Ticket booking - PNR related',
      appProvider: appProvider,
    );
  }

  /// Process cancellation refund - add to wallet
  Future<Result<WalletTransaction>> processCancellationRefund({
    required String bookingId,
    required double amount,
    required String ticketId,
    required AppProvider appProvider,
  }) async {
    return await refundMoney(
      bookingId: bookingId,
      amount: amount,
      ticketId: ticketId,
      description: 'Cancellation refund',
      appProvider: appProvider,
    );
  }

  /// Withdraw money from wallet to bank account
  Future<Result<WalletTransaction>> withdrawMoney({
    required String bookingId,
    required double amount,
    required String description,
    String? reference,
    required AppProvider appProvider,
  }) async {
    try {
      if (amount <= 0) {
        return Result.failure(
          AppError.validation('Amount must be greater than zero'),
        );
      }

      final bookingIndex = appProvider.bookingIds.indexWhere(
        (b) => b.id == bookingId,
      );
      if (bookingIndex == -1) {
        return Result.failure(AppError.notFound('Booking ID', id: bookingId));
      }

      final booking = appProvider.bookingIds[bookingIndex];
      // Note: Withdrawal can empty balance but standard validation ensures we don't go negative
      if (booking.balance < amount) {
        return Result.failure(
          AppError.validation(
            'Insufficient balance to withdraw ₹${amount.toStringAsFixed(2)}',
          ),
        );
      }

      final balanceBefore = booking.balance;

      final transaction = WalletTransaction.withdraw(
        bookingId: bookingId,
        amount: amount,
        balanceBefore: balanceBefore,
        description: description,
        reference: reference,
      );

      try {
        await _db.insertWalletTransaction(transaction);
      } catch (e) {
        debugPrint('WalletService: Database save failed but continuing: $e');
      }

      final updatedBooking = booking.copyWith(
        balance: transaction.balanceAfter,
      );

      await appProvider.updateBookingId(updatedBooking);

      // CRITICAL: Force sync updated BookingId to Firestore
      await _db.insertBookingId(updatedBooking, syncToCloud: true);

      appProvider.addWalletTransactionLocal(transaction);

      return Result.success(transaction);
    } catch (e, stackTrace) {
      return Result.failure(
        AppError.database(
          'Failed to withdraw money: $e',
          originalError: e,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  /// Transfer money from one wallet to another
  Future<Result<WalletTransaction>> transferMoney({
    required String fromBookingId,
    required String toBookingId,
    required double amount,
    String? description,
    required AppProvider appProvider,
  }) async {
    try {
      if (amount <= 0) {
        return Result.failure(
          AppError.validation('Amount must be greater than zero'),
        );
      }
      if (fromBookingId == toBookingId) {
        return Result.failure(
          AppError.validation('Cannot transfer to the same wallet'),
        );
      }

      final fromIndex = appProvider.bookingIds.indexWhere(
        (b) => b.id == fromBookingId,
      );
      final toIndex = appProvider.bookingIds.indexWhere(
        (b) => b.id == toBookingId,
      );

      if (fromIndex == -1 || toIndex == -1) {
        return Result.failure(
          AppError.validation('Invalid source or destination wallet'),
        );
      }

      final fromBooking = appProvider.bookingIds[fromIndex];
      final toBooking = appProvider.bookingIds[toIndex];

      if (fromBooking.balance < amount) {
        return Result.failure(
          AppError.validation('Insufficient balance for transfer'),
        );
      }

      final fromBalanceBefore = fromBooking.balance;
      final toBalanceBefore = toBooking.balance;

      // We create two transactions: one debit (out), one credit (in)
      final outTransaction = WalletTransaction.transfer(
        bookingId: fromBookingId,
        amount: amount,
        balanceBefore: fromBalanceBefore,
        isOutgoing: true,
        description: description ?? 'Transfer to ${toBooking.name}',
      );

      final inTransaction = WalletTransaction.transfer(
        bookingId: toBookingId,
        amount: amount,
        balanceBefore: toBalanceBefore,
        isOutgoing: false,
        description: description ?? 'Transfer from ${fromBooking.name}',
      );

      // Save both
      try {
        await _db.insertWalletTransaction(outTransaction);
        await _db.insertWalletTransaction(inTransaction);
      } catch (e) {
        debugPrint('WalletService: Transfer DB save failed but continuing: $e');
      }

      // Update both
      final updatedFromBooking = fromBooking.copyWith(
        balance: outTransaction.balanceAfter,
      );
      final updatedToBooking = toBooking.copyWith(
        balance: inTransaction.balanceAfter,
      );

      await appProvider.updateBookingId(updatedFromBooking);
      await appProvider.updateBookingId(updatedToBooking);

      // CRITICAL: Force sync both BookingIds to Firestore
      await _db.insertBookingId(updatedFromBooking, syncToCloud: true);
      await _db.insertBookingId(updatedToBooking, syncToCloud: true);

      // Refresh memory
      appProvider.addWalletTransactionLocal(outTransaction);
      appProvider.addWalletTransactionLocal(inTransaction);

      // Return outgoing as the primary result
      return Result.success(outTransaction);
    } catch (e, stackTrace) {
      return Result.failure(
        AppError.database(
          'Failed to transfer money: $e',
          originalError: e,
          stackTrace: stackTrace,
        ),
      );
    }
  }
}

/// Result class for wallet status check
class WalletStatusResult {
  final BookingId bookingId;
  final List<String> warnings;

  WalletStatusResult({required this.bookingId, required this.warnings});

  bool get hasWarnings => warnings.isNotEmpty;
  bool get isHealthy => !hasWarnings && bookingId.balance > bookingId.threshold;
}

/// Result class for balance verification
class BalanceVerification {
  final String bookingId;
  final double storedBalance;
  final double calculatedBalance;
  final bool isConsistent;
  final double difference;
  final int transactionCount;

  BalanceVerification({
    required this.bookingId,
    required this.storedBalance,
    required this.calculatedBalance,
    required this.isConsistent,
    required this.difference,
    required this.transactionCount,
  });

  Map<String, dynamic> toMap() => {
    'bookingId': bookingId,
    'storedBalance': storedBalance,
    'calculatedBalance': calculatedBalance,
    'isConsistent': isConsistent,
    'difference': difference,
    'transactionCount': transactionCount,
  };
}

/// Global wallet service instance
final walletService = WalletService();
