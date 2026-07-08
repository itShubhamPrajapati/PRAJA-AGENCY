/// Ticket hook service for IRCTC Wallet integration
/// Provides hooks for existing ticket booking and cancellation flows
/// IMPORTANT: This service does NOT modify any existing ticket logic
/// It only provides integration points that can be optionally used

library;

import '../data/irctc_model.dart';
import '../data/irctc_repository.dart';
import '../utils/irctc_validators.dart';

/// Result of a ticket integration operation
class IRCTCTicketIntegrationResult {
  final bool success;
  final IRCTCTransaction? transaction;
  final List<IRCTCTransaction>? transactions;
  final String? errorMessage;

  IRCTCTicketIntegrationResult._({
    required this.success,
    this.transaction,
    this.transactions,
    this.errorMessage,
  });

  factory IRCTCTicketIntegrationResult.success(IRCTCTransaction transaction) {
    return IRCTCTicketIntegrationResult._(
      success: true,
      transaction: transaction,
    );
  }

  factory IRCTCTicketIntegrationResult.successMultiple(List<IRCTCTransaction> transactions) {
    return IRCTCTicketIntegrationResult._(
      success: true,
      transactions: transactions,
    );
  }

  factory IRCTCTicketIntegrationResult.failure(String message) {
    return IRCTCTicketIntegrationResult._(
      success: false,
      errorMessage: message,
    );
  }
}

/// Ticket hook service for wallet integration
/// Provides non-invasive hooks for existing ticket operations
class IRCTCTicketHookService {
  final IRCTCRepository _repository;

  IRCTCTicketHookService({IRCTCRepository? repository})
      : _repository = repository ?? IRCTCRepository();

  /// Hook for ticket booking - deducts amount from wallet
  /// This is a pure function that checks conditions without modifying any existing code
  /// Returns: IRCTCTicketIntegrationResult with success or error
  Future<IRCTCTicketIntegrationResult> onTicketBooked({
    required String accountId,
    required String ticketId,
    required double ticketPrice,
  }) async {
    // Validate inputs
    final priceValidation = IRCTCValidators.validateTicketPrice(ticketPrice);
    if (priceValidation != null) {
      return IRCTCTicketIntegrationResult.failure(priceValidation);
    }

    // Check if account exists and is active
    final accountResult = await _repository.getAccountById(accountId);
    if (!accountResult.isSuccess || accountResult.data == null) {
      return IRCTCTicketIntegrationResult.failure('Account not found');
    }

    final account = accountResult.data!;
    if (!account.isActive) {
      return IRCTCTicketIntegrationResult.failure('Account is not active');
    }

    // Check sufficient balance
    if (account.balance < ticketPrice) {
      return IRCTCTicketIntegrationResult.failure(
        'Insufficient balance. Required: ₹${ticketPrice.toStringAsFixed(2)}, Available: ₹${account.balance.toStringAsFixed(2)}',
      );
    }

    // Perform the deduction
    final result = await _repository.bookTicket(
      accountId: accountId,
      ticketId: ticketId,
      ticketPrice: ticketPrice,
    );

    if (result.isSuccess && result.data != null) {
      return IRCTCTicketIntegrationResult.success(result.data!);
    } else {
      return IRCTCTicketIntegrationResult.failure(result.error ?? 'Booking failed');
    }
  }

  /// Hook for ticket cancellation - processes refund and cancellation charges
  /// Returns: IRCTCTicketIntegrationResult with both refund and loss transactions
  Future<IRCTCTicketIntegrationResult> onTicketCancelled({
    required String accountId,
    required String ticketId,
    required double ticketPrice,
    required double cancellationCharge,
  }) async {
    // Validate inputs
    final priceValidation = IRCTCValidators.validateTicketPrice(ticketPrice);
    if (priceValidation != null) {
      return IRCTCTicketIntegrationResult.failure(priceValidation);
    }

    final chargeValidation = IRCTCValidators.validateCancellationCharge(
      cancellationCharge,
      ticketPrice,
    );
    if (chargeValidation != null) {
      return IRCTCTicketIntegrationResult.failure(chargeValidation);
    }

    // Check if account exists and is active
    final accountResult = await _repository.getAccountById(accountId);
    if (!accountResult.isSuccess || accountResult.data == null) {
      return IRCTCTicketIntegrationResult.failure('Account not found');
    }

    final account = accountResult.data!;
    if (!account.isActive) {
      return IRCTCTicketIntegrationResult.failure('Account is not active');
    }

    // Perform the cancellation processing
    final result = await _repository.cancelTicket(
      accountId: accountId,
      ticketId: ticketId,
      ticketPrice: ticketPrice,
      cancellationCharge: cancellationCharge,
    );

    if (result.isSuccess && result.data != null) {
      return IRCTCTicketIntegrationResult.successMultiple(result.data!);
    } else {
      return IRCTCTicketIntegrationResult.failure(result.error ?? 'Cancellation failed');
    }
  }

  /// Check if wallet has sufficient balance for a ticket
  /// This is a read-only operation for validation
  Future<bool> hasSufficientBalance({
    required String accountId,
    required double amount,
  }) async {
    final accountResult = await _repository.getAccountById(accountId);
    if (!accountResult.isSuccess || accountResult.data == null) {
      return false;
    }

    final account = accountResult.data!;
    return account.isActive && account.balance >= amount;
  }

  /// Get wallet balance for an account
  /// This is a read-only operation
  Future<double?> getBalance(String accountId) async {
    final accountResult = await _repository.getAccountById(accountId);
    if (!accountResult.isSuccess || accountResult.data == null) {
      return null;
    }
    return accountResult.data!.balance;
  }

  /// Get transactions linked to a ticket
  /// This is a read-only operation for audit purposes
  Future<List<IRCTCTransaction>?> getTicketTransactions(String ticketId) async {
    final result = await _repository.getTransactionsByTicketId(ticketId);
    if (result.isSuccess) {
      return result.data;
    }
    return null;
  }
}

/// Settings for ticket integration
class IRCTCTicketIntegrationSettings {
  final bool autoDeductEnabled;
  final String? defaultWalletAccountId;
  final bool showConfirmationDialog;

  const IRCTCTicketIntegrationSettings({
    this.autoDeductEnabled = false,
    this.defaultWalletAccountId,
    this.showConfirmationDialog = true,
  });

  IRCTCTicketIntegrationSettings copyWith({
    bool? autoDeductEnabled,
    String? defaultWalletAccountId,
    bool? showConfirmationDialog,
  }) {
    return IRCTCTicketIntegrationSettings(
      autoDeductEnabled: autoDeductEnabled ?? this.autoDeductEnabled,
      defaultWalletAccountId: defaultWalletAccountId ?? this.defaultWalletAccountId,
      showConfirmationDialog: showConfirmationDialog ?? this.showConfirmationDialog,
    );
  }
}