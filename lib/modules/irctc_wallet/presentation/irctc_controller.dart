/// IRCTC Wallet Controller for state management
/// Uses Provider pattern for Flutter state management

library;

import 'package:flutter/foundation.dart';
import '../data/irctc_model.dart';
import '../data/irctc_repository.dart';
import '../services/irctc_service.dart';
import '../services/irctc_alert_service.dart';

/// State for loading operations
enum IRCTCWalletState {
  initial,
  loading,
  loaded,
  error,
}

/// Controller for IRCTC Wallet
/// Manages state for accounts, transactions, and UI state
class IRCTCWalletController extends ChangeNotifier {
  final IRCTCService _service;
  final IRCTCAlertService _alertService;

  // State
  IRCTCWalletState _state = IRCTCWalletState.initial;
  String? _errorMessage;

  // Data
  List<IRCTCAccount> _accounts = [];
  IRCTCAccount? _selectedAccount;
  List<IRCTCTransaction> _transactions = [];
  List<IRCTCTransaction> _recentTransactions = [];
  IRCTCTransaction? _selectedTransaction;

  // Filters
  // TODO: Implement filter getters or remove unused fields
  // ignore: unused_field - Fields reserved for future filter functionality
  DateTime? _filterStartDate;
  // ignore: unused_field
  DateTime? _filterEndDate;
  // ignore: unused_field
  List<IRCTCTransactionType>? _filterTypes;

  // Pagination
  int _currentPage = 0;
  static const int _pageSize = 50;
  bool _hasMoreTransactions = true;

  IRCTCWalletController({
    IRCTCService? service,
    IRCTCAlertService? alertService,
  })  : _service = service ?? IRCTCService(),
        _alertService = alertService ?? IRCTCAlertService() {
    // Set up alert listener
    _alertService.addListener(_onLowBalanceAlert);
  }

  // ==================== GETTERS ====================

  IRCTCWalletState get state => _state;
  String? get errorMessage => _errorMessage;
  List<IRCTCAccount> get accounts => _accounts;
  IRCTCAccount? get selectedAccount => _selectedAccount;
  List<IRCTCTransaction> get transactions => _transactions;
  List<IRCTCTransaction> get recentTransactions => _recentTransactions;
  IRCTCTransaction? get selectedTransaction => _selectedTransaction;
  bool get hasMoreTransactions => _hasMoreTransactions;
  bool get isLoading => _state == IRCTCWalletState.loading;

  /// Check if any account has low balance
  bool get hasLowBalance => _accounts.any((a) => a.isLowBalance);

  /// Get accounts below threshold
  List<IRCTCAccount> get accountsBelowThreshold =>
      _accounts.where((a) => a.isLowBalance).toList();

  // ==================== INITIALIZATION ====================

  /// Initialize and load all data
  Future<void> initialize() async {
    _setLoading();
    try {
      await loadAccounts();
      if (_accounts.isNotEmpty) {
        await selectAccount(_accounts.first.id);
      }
      _setLoaded();
    } catch (e) {
      _setError('Failed to initialize: $e');
    }
  }

  // ==================== ACCOUNT OPERATIONS ====================

  /// Load all accounts
  Future<void> loadAccounts() async {
    try {
      final result = await _service.getAllAccounts();
      if (result.isSuccess && result.data != null) {
        _accounts = result.data!;
        notifyListeners();
      } else {
        _setError(result.error ?? 'Failed to load accounts');
      }
    } catch (e) {
      _setError('Failed to load accounts: $e');
    }
  }

  /// Create a new account with booking ID
  Future<IRCTCResult<IRCTCAccount>> createAccount({
    required String name,
    String? bookingId,
    String? password,
    double initialBalance = 0.0,
    double threshold = 1000.0,
  }) async {
    _setLoading();
    try {
      final result = await _service.createAccount(
        name: name,
        bookingId: bookingId,
        password: password,
        initialBalance: initialBalance,
        threshold: threshold,
      );

      if (result.isSuccess && result.data != null) {
        _accounts.add(result.data!);
        await selectAccount(result.data!.id);
        _setLoaded();
      } else {
        _setError(result.error ?? 'Failed to create account');
      }

      return result;
    } catch (e) {
      _setError('Failed to create account: $e');
      return IRCTCResult.error('Failed to create account: $e');
    }
  }

  /// Select an account
  Future<void> selectAccount(String accountId) async {
    final account = _accounts.firstWhere(
      (a) => a.id == accountId,
      orElse: () => _accounts.first,
    );

    _selectedAccount = account;
    _currentPage = 0;
    _transactions = [];
    _hasMoreTransactions = true;

    await loadTransactions();
    await loadRecentTransactions();

    // Check for low balance alert
    await _alertService.checkAndAlert(account);

    notifyListeners();
  }

  /// Update account
  Future<bool> updateAccount(IRCTCAccount account) async {
    try {
      final result = await _service.updateAccount(account);
      if (result.isSuccess) {
        final index = _accounts.indexWhere((a) => a.id == account.id);
        if (index != -1) {
          _accounts[index] = account;
          if (_selectedAccount?.id == account.id) {
            _selectedAccount = account;
          }
        }
        notifyListeners();
        return true;
      }
      _setError(result.error ?? 'Failed to update account');
      return false;
    } catch (e) {
      _setError('Failed to update account: $e');
      return false;
    }
  }

  /// Deactivate account
  Future<bool> deactivateAccount(String accountId) async {
    try {
      final result = await _service.deactivateAccount(accountId);
      if (result.isSuccess) {
        await loadAccounts();
        if (_selectedAccount?.id == accountId && _accounts.isNotEmpty) {
          await selectAccount(_accounts.first.id);
        }
        return true;
      }
      _setError(result.error ?? 'Failed to deactivate account');
      return false;
    } catch (e) {
      _setError('Failed to deactivate account: $e');
      return false;
    }
  }

  /// Delete account
  Future<bool> deleteAccount(String accountId) async {
    try {
      final result = await _service.deleteAccount(accountId);
      if (result.isSuccess) {
        _accounts.removeWhere((a) => a.id == accountId);
        if (_selectedAccount?.id == accountId) {
          _selectedAccount = _accounts.isNotEmpty ? _accounts.first : null;
          _transactions = [];
        }
        notifyListeners();
        return true;
      }
      _setError(result.error ?? 'Failed to delete account');
      return false;
    } catch (e) {
      _setError('Failed to delete account: $e');
      return false;
    }
  }

  /// Set alert threshold for account
  Future<bool> setAlertThreshold(String accountId, double threshold) async {
    try {
      final result = await _service.setAlertThreshold(accountId, threshold);
      if (result.isSuccess) {
        final index = _accounts.indexWhere((a) => a.id == accountId);
        if (index != -1) {
          _accounts[index] = _accounts[index].copyWith(threshold: threshold);
          if (_selectedAccount?.id == accountId) {
            _selectedAccount = _accounts[index];
          }
        }
        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  // ==================== TRANSACTION OPERATIONS ====================

  /// Load transactions for selected account
  Future<void> loadTransactions() async {
    if (_selectedAccount == null) return;

    try {
      final result = await _service.getTransactions(
        accountId: _selectedAccount!.id,
        limit: _pageSize,
        offset: _currentPage * _pageSize,
      );

      if (result.isSuccess && result.data != null) {
        if (_currentPage == 0) {
          _transactions = result.data!;
        } else {
          _transactions.addAll(result.data!);
        }
        _hasMoreTransactions = result.data!.length >= _pageSize;
        notifyListeners();
      }
    } catch (e) {
      _setError('Failed to load transactions: $e');
    }
  }

  /// Load recent transactions (last 10)
  Future<void> loadRecentTransactions() async {
    if (_selectedAccount == null) return;

    try {
      final result = await _service.getTransactions(
        accountId: _selectedAccount!.id,
        limit: 10,
      );

      if (result.isSuccess && result.data != null) {
        _recentTransactions = result.data!;
        notifyListeners();
      }
    } catch (e) {
      // Silent fail for recent transactions
    }
  }

  /// Load more transactions (pagination)
  Future<void> loadMoreTransactions() async {
    if (!_hasMoreTransactions || isLoading) return;

    _currentPage++;
    await loadTransactions();
  }

  /// Add money to wallet
  Future<IRCTCResult<IRCTCTransaction>> addMoney({
    required double amount,
    required String reason,
    String? notes,
  }) async {
    if (_selectedAccount == null) {
      return IRCTCResult.error('No account selected');
    }

    _setLoading();
    try {
      final result = await _service.addBalance(
        accountId: _selectedAccount!.id,
        amount: amount,
        reason: reason,
        notes: notes,
      );

      if (result.isSuccess && result.data != null) {
        // Update local state
        _selectedAccount = _selectedAccount!.copyWith(
          balance: _selectedAccount!.balance + amount,
        );

        final index = _accounts.indexWhere((a) => a.id == _selectedAccount!.id);
        if (index != -1) {
          _accounts[index] = _selectedAccount!;
        }

        // Add to transactions
        _transactions.insert(0, result.data!);
        _recentTransactions.insert(0, result.data!);

        // Keep only last 10 in recent
        if (_recentTransactions.length > 10) {
          _recentTransactions = _recentTransactions.sublist(0, 10);
        }

        _setLoaded();
        notifyListeners();
      } else {
        _setError(result.error ?? 'Failed to add money');
      }

      return result;
    } catch (e) {
      _setError('Failed to add money: $e');
      return IRCTCResult.error('Failed to add money: $e');
    }
  }

  /// Withdraw money from wallet
  Future<IRCTCResult<IRCTCTransaction>> withdrawMoney({
    required double amount,
    required String reason,
    String? notes,
  }) async {
    if (_selectedAccount == null) {
      return IRCTCResult.error('No account selected');
    }

    // Check sufficient balance
    if (_selectedAccount!.balance < amount) {
      return IRCTCResult.error('Insufficient balance');
    }

    _setLoading();
    try {
      final result = await _service.withdrawBalance(
        accountId: _selectedAccount!.id,
        amount: amount,
        reason: reason,
        notes: notes,
      );

      if (result.isSuccess && result.data != null) {
        // Update local state
        _selectedAccount = _selectedAccount!.copyWith(
          balance: _selectedAccount!.balance - amount,
        );

        final index = _accounts.indexWhere((a) => a.id == _selectedAccount!.id);
        if (index != -1) {
          _accounts[index] = _selectedAccount!;
        }

        // Add to transactions
        _transactions.insert(0, result.data!);
        _recentTransactions.insert(0, result.data!);

        // Keep only last 10 in recent
        if (_recentTransactions.length > 10) {
          _recentTransactions = _recentTransactions.sublist(0, 10);
        }

        _setLoaded();
        notifyListeners();
      } else {
        _setError(result.error ?? 'Failed to withdraw money');
      }

      return result;
    } catch (e) {
      _setError('Failed to withdraw money: $e');
      return IRCTCResult.error('Failed to withdraw money: $e');
    }
  }

  /// Reverse a transaction
  Future<IRCTCResult<List<IRCTCTransaction>>> reverseTransaction({
    required String transactionId,
    required String reason,
  }) async {
    _setLoading();
    try {
      final result = await _service.reverseTransaction(
        transactionId: transactionId,
        reason: reason,
      );

      if (result.isSuccess && result.data != null) {
        // Update local state with new transaction
        _transactions.insert(0, result.data!.last);

        // Update account balance
        if (_selectedAccount != null) {
          _selectedAccount = result.data!.last.newBalance > _selectedAccount!.balance
              ? _selectedAccount!.copyWith(balance: result.data!.last.newBalance)
              : _selectedAccount!.copyWith(balance: result.data!.last.newBalance);

          final index = _accounts.indexWhere((a) => a.id == _selectedAccount!.id);
          if (index != -1) {
            _accounts[index] = _selectedAccount!;
          }
        }

        _setLoaded();
        notifyListeners();
      } else {
        _setError(result.error ?? 'Failed to reverse transaction');
      }

      return result;
    } catch (e) {
      _setError('Failed to reverse transaction: $e');
      return IRCTCResult.error('Failed to reverse transaction: $e');
    }
  }

  // ==================== FILTER OPERATIONS ====================

  /// Set date filter
  void setDateFilter(DateTime? start, DateTime? end) {
    _filterStartDate = start;
    _filterEndDate = end;
    _currentPage = 0;
    loadTransactions();
  }

  /// Set type filter
  void setTypeFilter(List<IRCTCTransactionType>? types) {
    _filterTypes = types;
    _currentPage = 0;
    loadTransactions();
  }

  /// Clear all filters
  void clearFilters() {
    _filterStartDate = null;
    _filterEndDate = null;
    _filterTypes = null;
    _currentPage = 0;
    loadTransactions();
  }

  // ==================== PRIVATE HELPERS ====================

  void _setLoading() {
    _state = IRCTCWalletState.loading;
    notifyListeners();
  }

  void _setLoaded() {
    _state = IRCTCWalletState.loaded;
    _errorMessage = null;
    notifyListeners();
  }

  void _setError(String message) {
    _state = IRCTCWalletState.error;
    _errorMessage = message;
    notifyListeners();
  }

  void _onLowBalanceAlert(IRCTCAccount account) {
    // Update local state
    final index = _accounts.indexWhere((a) => a.id == account.id);
    if (index != -1) {
      _accounts[index] = account;
      if (_selectedAccount?.id == account.id) {
        _selectedAccount = account;
      }
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _alertService.removeListener(_onLowBalanceAlert);
    super.dispose();
  }
}