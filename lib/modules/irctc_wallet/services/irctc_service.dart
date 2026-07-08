/// Core service for IRCTC Wallet operations
/// Provides high-level wallet functionality and integrates with other services

library;

import '../data/irctc_model.dart';
import '../data/irctc_repository.dart';
import '../domain/irctc_usecases.dart';
import 'irctc_alert_service.dart';

/// Core wallet service for managing IRCTC wallet operations
class IRCTCService {
  final IRCTCRepository _repository;
  final IRCTCAlertService? _alertService;

  IRCTCService({
    IRCTCRepository? repository,
    IRCTCAlertService? alertService,
  })  : _repository = repository ?? IRCTCRepository(),
        _alertService = alertService;

  // ==================== ACCOUNT OPERATIONS ====================

  /// Create a new wallet account with booking ID
  Future<IRCTCResult<IRCTCAccount>> createAccount({
    required String name,
    String? bookingId,
    String? password,
    double initialBalance = 0.0,
    double threshold = 1000.0,
    String currency = 'INR',
  }) async {
    final result = await _repository.createAccount(
      name: name,
      bookingId: bookingId,
      password: password,
      initialBalance: initialBalance,
      threshold: threshold,
      currency: currency,
    );
    return result;
  }

  /// Get all accounts
  Future<IRCTCResult<List<IRCTCAccount>>> getAllAccounts() async {
    return await _repository.getAllAccounts();
  }

  /// Get active accounts only
  Future<IRCTCResult<List<IRCTCAccount>>> getActiveAccounts() async {
    return await _repository.getActiveAccounts();
  }

  /// Get account by ID
  Future<IRCTCResult<IRCTCAccount?>> getAccountById(String id) async {
    return await _repository.getAccountById(id);
  }

  /// Update account details
  Future<IRCTCResult<void>> updateAccount(IRCTCAccount account) async {
    return await _repository.updateAccount(account);
  }

  /// Deactivate account
  Future<IRCTCResult<void>> deactivateAccount(String id) async {
    return await _repository.deactivateAccount(id);
  }

  /// Delete account permanently
  Future<IRCTCResult<void>> deleteAccount(String id) async {
    return await _repository.deleteAccount(id);
  }

  /// Get accounts below threshold (for alerts)
  Future<IRCTCResult<List<IRCTCAccount>>> getAccountsBelowThreshold() async {
    return await _repository.getAccountsBelowThreshold();
  }

  // ==================== TRANSACTION OPERATIONS ====================

  /// Add money to wallet
  Future<IRCTCResult<IRCTCTransaction>> addBalance({
    required String accountId,
    required double amount,
    required String reason,
    String? referenceNumber,
    String? notes,
  }) async {
    final result = await _repository.addBalance(
      accountId: accountId,
      amount: amount,
      reason: reason,
      referenceNumber: referenceNumber,
      notes: notes,
    );

    // Check for low balance alert after transaction
    if (result.isSuccess && _alertService != null) {
      await _checkLowBalanceAlert(accountId);
    }

    return result;
  }

  /// Withdraw money from wallet
  Future<IRCTCResult<IRCTCTransaction>> withdrawBalance({
    required String accountId,
    required double amount,
    required String reason,
    bool allowOverdraft = false,
    String? referenceNumber,
    String? notes,
  }) async {
    final result = await _repository.withdrawBalance(
      accountId: accountId,
      amount: amount,
      reason: reason,
      allowOverdraft: allowOverdraft,
      referenceNumber: referenceNumber,
      notes: notes,
    );

    // Check for low balance alert after transaction
    if (result.isSuccess && _alertService != null) {
      await _checkLowBalanceAlert(accountId);
    }

    return result;
  }

  /// Get transactions for an account
  Future<IRCTCResult<List<IRCTCTransaction>>> getTransactions({
    required String accountId,
    int? limit,
    int? offset,
  }) async {
    return await _repository.getTransactions(
      accountId: accountId,
      limit: limit,
      offset: offset,
    );
  }

  /// Get transaction by ID
  Future<IRCTCResult<IRCTCTransaction?>> getTransactionById(String id) async {
    return await _repository.getTransactionById(id);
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
    return await _repository.filterTransactions(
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
  }

  /// Search transactions
  Future<IRCTCResult<List<IRCTCTransaction>>> searchTransactions({
    required String accountId,
    required String query,
    int? limit,
    int? offset,
  }) async {
    return await _repository.searchTransactions(
      accountId: accountId,
      query: query,
      limit: limit,
      offset: offset,
    );
  }

  /// Reverse a transaction
  Future<IRCTCResult<List<IRCTCTransaction>>> reverseTransaction({
    required String transactionId,
    required String reason,
  }) async {
    final result = await _repository.reverseTransaction(
      transactionId: transactionId,
      reason: reason,
    );

    // Check for low balance alert after reversal
    if (result.isSuccess && _alertService != null) {
      final transactions = result.data;
      if (transactions != null && transactions.length > 1) {
        await _checkLowBalanceAlert(transactions.first.accountId);
      }
    }

    return result;
  }

  // ==================== ANALYTICS ====================

  /// Get account statistics
  Future<IRCTCResult<Map<String, dynamic>>> getAccountStats(String accountId) async {
    return await _repository.getAccountStats(accountId);
  }

  /// Set alert threshold for account
  Future<IRCTCResult<void>> setAlertThreshold(String accountId, double threshold) async {
    return await _repository.setAlertThreshold(accountId, threshold);
  }

  /// Get daily report
  Future<IRCTCResult<List<IRCTCTransaction>>> getDailyReport(
    String accountId,
    DateTime date,
  ) async {
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    return await _repository.filterTransactions(
      accountId: accountId,
      startDate: startOfDay,
      endDate: endOfDay,
    );
  }

  /// Get weekly report
  Future<IRCTCResult<List<IRCTCTransaction>>> getWeeklyReport(
    String accountId,
    DateTime startDate,
  ) async {
    final endDate = startDate.add(const Duration(days: 7));

    return await _repository.filterTransactions(
      accountId: accountId,
      startDate: startDate,
      endDate: endDate,
    );
  }

  /// Get monthly report
  Future<IRCTCResult<List<IRCTCTransaction>>> getMonthlyReport(
    String accountId,
    int year,
    int month,
  ) async {
    final startDate = DateTime(year, month, 1);
    final endDate = DateTime(year, month + 1, 1);

    return await _repository.filterTransactions(
      accountId: accountId,
      startDate: startDate,
      endDate: endDate,
    );
  }

  // ==================== PRIVATE HELPERS ====================

  /// Check low balance and trigger alert if needed
  Future<void> _checkLowBalanceAlert(String accountId) async {
    final accountResult = await _repository.getAccountById(accountId);
    if (accountResult.isSuccess && accountResult.data != null) {
      final account = accountResult.data!;
      if (account.isLowBalance) {
        await _alertService?.triggerLowBalanceAlert(account);
      }
    }
  }
}

/// Factory for creating IRCTCService instances
class IRCTCServiceFactory {
  static IRCTCService? _instance;
  static IRCTCAlertService? _alertService;

  /// Initialize the service with optional alert service
  static void initialize({IRCTCAlertService? alertService}) {
    _alertService = alertService;
    _instance = null;
  }

  /// Get service instance
  static IRCTCService get instance {
    _instance ??= IRCTCService(alertService: _alertService);
    return _instance!;
  }

  /// Reset service instance
  static void reset() {
    _instance = null;
    _alertService = null;
  }
}