import 'package:uuid/uuid.dart';
import '../data/irctc_model.dart';
import '../data/irctc_local_datasource.dart';

/// Result class for handling success and error states
class IRCTCResult<T> {
  final T? data;
  final String? error;
  final bool isSuccess;

  IRCTCResult._({this.data, this.error, required this.isSuccess});

  factory IRCTCResult.success(T data) {
    return IRCTCResult._(data: data, isSuccess: true);
  }

  factory IRCTCResult.error(String message) {
    return IRCTCResult._(error: message, isSuccess: false);
  }

  /// Get data or throw if error
  T getOrThrow() {
    if (isSuccess && data != null) {
      return data!;
    }
    throw Exception(error ?? 'Unknown error');
  }

  /// Get data or null
  T? getOrNull() => data;
}

/// Repository for IRCTC Wallet operations
/// Provides a clean interface between data layer and business logic
class IRCTCRepository {
  final IRCTCLocalDataSource _dataSource;
  final Uuid _uuid = const Uuid();

  IRCTCRepository({IRCTCLocalDataSource? dataSource})
      : _dataSource = dataSource ?? IRCTCLocalDataSource();

  // ==================== ACCOUNT OPERATIONS ====================

  /// Create a new account with booking ID and optional initial balance
  /// If initialBalance > 0, creates a credit transaction
  Future<IRCTCResult<IRCTCAccount>> createAccount({
    required String name,
    String? bookingId,
    String? password,
    double initialBalance = 0.0,
    double threshold = 1000.0,
    String currency = 'INR',
  }) async {
    try {
      final now = DateTime.now();
      final accountId = _uuid.v4();

      // Create account
      final account = IRCTCAccount(
        id: accountId,
        name: name,
        bookingId: bookingId,
        password: password,
        balance: initialBalance,
        totalSpent: 0.0,
        totalRefund: 0.0,
        totalLoss: 0.0,
        threshold: threshold,
        currency: currency,
        createdAt: now,
        updatedAt: now,
        isActive: true,
      );

      await _dataSource.insertAccount(account);

      // If initial balance is provided, create a credit transaction
      if (initialBalance > 0) {
        final transaction = IRCTCTransaction(
          id: _uuid.v4(),
          accountId: accountId,
          type: IRCTCTransactionType.credit,
          amount: initialBalance,
          reason: 'Initial balance',
          date: now,
          previousBalance: 0.0,
          newBalance: initialBalance,
          createdAt: now,
        );
        await _dataSource.insertTransaction(transaction);
      }

      return IRCTCResult.success(account);
    } catch (e) {
      return IRCTCResult.error('Failed to create account: $e');
    }
  }

  /// Get all accounts
  Future<IRCTCResult<List<IRCTCAccount>>> getAllAccounts() async {
    try {
      final accounts = await _dataSource.getAllAccounts();
      return IRCTCResult.success(accounts);
    } catch (e) {
      return IRCTCResult.error('Failed to get accounts: $e');
    }
  }

  /// Get active accounts only
  Future<IRCTCResult<List<IRCTCAccount>>> getActiveAccounts() async {
    try {
      final accounts = await _dataSource.getActiveAccounts();
      return IRCTCResult.success(accounts);
    } catch (e) {
      return IRCTCResult.error('Failed to get active accounts: $e');
    }
  }

  /// Get account by ID
  Future<IRCTCResult<IRCTCAccount?>> getAccountById(String id) async {
    try {
      final account = await _dataSource.getAccountById(id);
      return IRCTCResult.success(account);
    } catch (e) {
      return IRCTCResult.error('Failed to get account: $e');
    }
  }

  /// Update account
  Future<IRCTCResult<void>> updateAccount(IRCTCAccount account) async {
    try {
      final updatedAccount = account.copyWith(updatedAt: DateTime.now());
      await _dataSource.updateAccount(updatedAccount);
      return IRCTCResult.success(null);
    } catch (e) {
      return IRCTCResult.error('Failed to update account: $e');
    }
  }

  /// Deactivate account (soft delete)
  Future<IRCTCResult<void>> deactivateAccount(String id) async {
    try {
      await _dataSource.deactivateAccount(id);
      return IRCTCResult.success(null);
    } catch (e) {
      return IRCTCResult.error('Failed to deactivate account: $e');
    }
  }

  /// Delete account permanently
  Future<IRCTCResult<void>> deleteAccount(String id) async {
    try {
      await _dataSource.deleteAccount(id);
      return IRCTCResult.success(null);
    } catch (e) {
      return IRCTCResult.error('Failed to delete account: $e');
    }
  }

  /// Get accounts below threshold
  Future<IRCTCResult<List<IRCTCAccount>>> getAccountsBelowThreshold() async {
    try {
      final accounts = await _dataSource.getAccountsBelowThreshold();
      return IRCTCResult.success(accounts);
    } catch (e) {
      return IRCTCResult.error('Failed to get accounts below threshold: $e');
    }
  }

  // ==================== TRANSACTION OPERATIONS ====================

  /// Add balance to account (credit)
  Future<IRCTCResult<IRCTCTransaction>> addBalance({
    required String accountId,
    required double amount,
    required String reason,
    String? referenceNumber,
    String? notes,
  }) async {
    try {
      if (amount <= 0) {
        return IRCTCResult.error('Amount must be greater than 0');
      }

      final account = await _dataSource.getAccountById(accountId);
      if (account == null) {
        return IRCTCResult.error('Account not found');
      }

      if (!account.isActive) {
        return IRCTCResult.error('Account is not active');
      }

      final now = DateTime.now();
      final newBalance = account.balance + amount;

      final transaction = IRCTCTransaction(
        id: _uuid.v4(),
        accountId: accountId,
        type: IRCTCTransactionType.credit,
        amount: amount,
        reason: reason,
        date: now,
        previousBalance: account.balance,
        newBalance: newBalance,
        referenceNumber: referenceNumber,
        notes: notes,
        createdAt: now,
      );

      // Update account balance
      final updatedAccount = account.copyWith(
        balance: newBalance,
        updatedAt: now,
      );

      await _dataSource.insertTransaction(transaction);
      await _dataSource.updateAccount(updatedAccount);

      return IRCTCResult.success(transaction);
    } catch (e) {
      return IRCTCResult.error('Failed to add balance: $e');
    }
  }

  /// Withdraw balance from account (debit)
  Future<IRCTCResult<IRCTCTransaction>> withdrawBalance({
    required String accountId,
    required double amount,
    required String reason,
    bool allowOverdraft = false,
    String? referenceNumber,
    String? notes,
  }) async {
    try {
      if (amount <= 0) {
        return IRCTCResult.error('Amount must be greater than 0');
      }

      final account = await _dataSource.getAccountById(accountId);
      if (account == null) {
        return IRCTCResult.error('Account not found');
      }

      if (!account.isActive) {
        return IRCTCResult.error('Account is not active');
      }

      if (!allowOverdraft && account.balance < amount) {
        return IRCTCResult.error('Insufficient balance');
      }

      final now = DateTime.now();
      final newBalance = account.balance - amount;

      final transaction = IRCTCTransaction(
        id: _uuid.v4(),
        accountId: accountId,
        type: IRCTCTransactionType.debit,
        amount: amount,
        reason: reason,
        date: now,
        previousBalance: account.balance,
        newBalance: newBalance,
        referenceNumber: referenceNumber,
        notes: notes,
        createdAt: now,
      );

      // Update account balance
      final updatedAccount = account.copyWith(
        balance: newBalance,
        updatedAt: now,
      );

      await _dataSource.insertTransaction(transaction);
      await _dataSource.updateAccount(updatedAccount);

      return IRCTCResult.success(transaction);
    } catch (e) {
      return IRCTCResult.error('Failed to withdraw balance: $e');
    }
  }

  /// Book ticket - deduct amount from wallet
  Future<IRCTCResult<IRCTCTransaction>> bookTicket({
    required String accountId,
    required String ticketId,
    required double ticketPrice,
  }) async {
    try {
      if (ticketPrice <= 0) {
        return IRCTCResult.error('Ticket price must be greater than 0');
      }

      final account = await _dataSource.getAccountById(accountId);
      if (account == null) {
        return IRCTCResult.error('Account not found');
      }

      if (!account.isActive) {
        return IRCTCResult.error('Account is not active');
      }

      if (account.balance < ticketPrice) {
        return IRCTCResult.error('Insufficient balance');
      }

      final now = DateTime.now();
      final newBalance = account.balance - ticketPrice;

      final transaction = IRCTCTransaction(
        id: _uuid.v4(),
        accountId: accountId,
        type: IRCTCTransactionType.debit,
        amount: ticketPrice,
        reason: 'Ticket booking',
        date: now,
        ticketId: ticketId,
        previousBalance: account.balance,
        newBalance: newBalance,
        createdAt: now,
      );

      // Update account balance and total spent
      final updatedAccount = account.copyWith(
        balance: newBalance,
        totalSpent: account.totalSpent + ticketPrice,
        updatedAt: now,
      );

      await _dataSource.insertTransaction(transaction);
      await _dataSource.updateAccount(updatedAccount);

      return IRCTCResult.success(transaction);
    } catch (e) {
      return IRCTCResult.error('Failed to book ticket: $e');
    }
  }

  /// Cancel ticket - refund amount minus cancellation charge
  Future<IRCTCResult<List<IRCTCTransaction>>> cancelTicket({
    required String accountId,
    required String ticketId,
    required double ticketPrice,
    required double cancellationCharge,
  }) async {
    try {
      final account = await _dataSource.getAccountById(accountId);
      if (account == null) {
        return IRCTCResult.error('Account not found');
      }

      if (!account.isActive) {
        return IRCTCResult.error('Account is not active');
      }

      final now = DateTime.now();
      final refundAmount = ticketPrice - cancellationCharge;
      final transactions = <IRCTCTransaction>[];

      // Create refund transaction if there's any refund
      if (refundAmount > 0) {
        final refundTransaction = IRCTCTransaction(
          id: _uuid.v4(),
          accountId: accountId,
          type: IRCTCTransactionType.credit,
          amount: refundAmount,
          reason: 'Ticket refund',
          date: now,
          ticketId: ticketId,
          previousBalance: account.balance,
          newBalance: account.balance + refundAmount,
          createdAt: now,
        );
        transactions.add(refundTransaction);
      }

      // Create loss transaction for cancellation charge
      if (cancellationCharge > 0) {
        final newBalanceAfterRefund = account.balance + refundAmount;
        final lossTransaction = IRCTCTransaction(
          id: _uuid.v4(),
          accountId: accountId,
          type: IRCTCTransactionType.loss,
          amount: cancellationCharge,
          reason: 'Cancellation charge',
          date: now,
          ticketId: ticketId,
          previousBalance: newBalanceAfterRefund,
          newBalance: newBalanceAfterRefund - cancellationCharge,
          createdAt: now,
        );
        transactions.add(lossTransaction);
      }

      // Update account
      final updatedAccount = account.copyWith(
        balance: account.balance + refundAmount - cancellationCharge,
        totalRefund: account.totalRefund + refundAmount,
        totalLoss: account.totalLoss + cancellationCharge,
        updatedAt: now,
      );

      // Insert all transactions and update account
      for (final transaction in transactions) {
        await _dataSource.insertTransaction(transaction);
      }
      await _dataSource.updateAccount(updatedAccount);

      return IRCTCResult.success(transactions);
    } catch (e) {
      return IRCTCResult.error('Failed to cancel ticket: $e');
    }
  }

  /// Reverse a transaction
  Future<IRCTCResult<List<IRCTCTransaction>>> reverseTransaction({
    required String transactionId,
    required String reason,
  }) async {
    try {
      final originalTransaction = await _dataSource.getTransactionById(transactionId);
      if (originalTransaction == null) {
        return IRCTCResult.error('Transaction not found');
      }

      if (originalTransaction.isReversed) {
        return IRCTCResult.error('Transaction is already reversed');
      }

      final account = await _dataSource.getAccountById(originalTransaction.accountId);
      if (account == null) {
        return IRCTCResult.error('Account not found');
      }

      final now = DateTime.now();

      // Determine reversal type (opposite of original)
      IRCTCTransactionType reversalType;
      double newBalance;

      switch (originalTransaction.type) {
        case IRCTCTransactionType.credit:
          reversalType = IRCTCTransactionType.reverse;
          newBalance = account.balance - originalTransaction.amount;
          break;
        case IRCTCTransactionType.debit:
        case IRCTCTransactionType.loss:
          reversalType = IRCTCTransactionType.reverse;
          newBalance = account.balance + originalTransaction.amount;
          break;
        case IRCTCTransactionType.reverse:
          return IRCTCResult.error('Cannot reverse a reversal transaction');
      }

      // Create reversing transaction
      final reversingTransaction = IRCTCTransaction(
        id: _uuid.v4(),
        accountId: originalTransaction.accountId,
        type: reversalType,
        amount: originalTransaction.amount,
        reason: reason,
        date: now,
        ticketId: originalTransaction.ticketId,
        previousBalance: account.balance,
        newBalance: newBalance,
        createdAt: now,
      );

      // Update original transaction to mark as reversed
      final updatedOriginalTransaction = originalTransaction.copyWith(
        isReversed: true,
        reversedByTransactionId: reversingTransaction.id,
      );

      // Update account balance
      final updatedAccount = account.copyWith(
        balance: newBalance,
        updatedAt: now,
      );

      await _dataSource.insertTransaction(reversingTransaction);
      await _dataSource.updateTransaction(updatedOriginalTransaction);
      await _dataSource.updateAccount(updatedAccount);

      return IRCTCResult.success([updatedOriginalTransaction, reversingTransaction]);
    } catch (e) {
      return IRCTCResult.error('Failed to reverse transaction: $e');
    }
  }

  /// Get transactions for an account
  Future<IRCTCResult<List<IRCTCTransaction>>> getTransactions({
    required String accountId,
    int? limit,
    int? offset,
  }) async {
    try {
      final transactions = await _dataSource.getTransactionsByAccountId(
        accountId,
        limit: limit,
        offset: offset,
      );
      return IRCTCResult.success(transactions);
    } catch (e) {
      return IRCTCResult.error('Failed to get transactions: $e');
    }
  }

  /// Get transaction by ID
  Future<IRCTCResult<IRCTCTransaction?>> getTransactionById(String id) async {
    try {
      final transaction = await _dataSource.getTransactionById(id);
      return IRCTCResult.success(transaction);
    } catch (e) {
      return IRCTCResult.error('Failed to get transaction: $e');
    }
  }

  /// Get transactions for a ticket
  Future<IRCTCResult<List<IRCTCTransaction>>> getTransactionsByTicketId(String ticketId) async {
    try {
      final transactions = await _dataSource.getTransactionsByTicketId(ticketId);
      return IRCTCResult.success(transactions);
    } catch (e) {
      return IRCTCResult.error('Failed to get transactions for ticket: $e');
    }
  }

  /// Filter transactions
  Future<IRCTCResult<List<IRCTCTransaction>>> filterTransactions({
    required String accountId,
    DateTime? startDate,
    DateTime? endDate,
    List<IRCTCTransactionType>? types,
    double? minAmount,
    double? maxAmount,
    String? ticketId,
    bool includeReversed = true,
    int? limit,
    int? offset,
  }) async {
    try {
      final transactions = await _dataSource.filterTransactions(
        accountId: accountId,
        startDate: startDate,
        endDate: endDate,
        types: types,
        minAmount: minAmount,
        maxAmount: maxAmount,
        ticketId: ticketId,
        includeReversed: includeReversed,
        limit: limit,
        offset: offset,
      );
      return IRCTCResult.success(transactions);
    } catch (e) {
      return IRCTCResult.error('Failed to filter transactions: $e');
    }
  }

  /// Search transactions
  Future<IRCTCResult<List<IRCTCTransaction>>> searchTransactions({
    required String accountId,
    required String query,
    int? limit,
    int? offset,
  }) async {
    try {
      final transactions = await _dataSource.searchTransactions(
        accountId,
        query,
        limit: limit,
        offset: offset,
      );
      return IRCTCResult.success(transactions);
    } catch (e) {
      return IRCTCResult.error('Failed to search transactions: $e');
    }
  }

  /// Get account statistics
  Future<IRCTCResult<Map<String, dynamic>>> getAccountStats(String accountId) async {
    try {
      final account = await _dataSource.getAccountById(accountId);
      if (account == null) {
        return IRCTCResult.error('Account not found');
      }

      final transactionCount = await _dataSource.getTransactionCount(accountId);
      final totalCredit = await _dataSource.getTotalCredit(accountId);
      final totalDebit = await _dataSource.getTotalDebit(accountId);

      final stats = {
        'account': account,
        'transactionCount': transactionCount,
        'totalCredit': totalCredit,
        'totalDebit': totalDebit,
        'averageTransaction': transactionCount > 0 ? (totalCredit + totalDebit) / transactionCount : 0.0,
      };

      return IRCTCResult.success(stats);
    } catch (e) {
      return IRCTCResult.error('Failed to get account stats: $e');
    }
  }

  /// Set alert threshold for account
  Future<IRCTCResult<void>> setAlertThreshold(String accountId, double threshold) async {
    try {
      final account = await _dataSource.getAccountById(accountId);
      if (account == null) {
        return IRCTCResult.error('Account not found');
      }

      final updatedAccount = account.copyWith(
        threshold: threshold,
        updatedAt: DateTime.now(),
      );

      await _dataSource.updateAccount(updatedAccount);
      return IRCTCResult.success(null);
    } catch (e) {
      return IRCTCResult.error('Failed to set alert threshold: $e');
    }
  }
}