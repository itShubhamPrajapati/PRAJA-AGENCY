/// Utility functions for IRCTC Wallet validation
library;

/// Validates amount for transactions
class IRCTCValidators {
  /// Validate amount is positive and within reasonable limits
  static String? validateAmount(double? amount, {double? maxAmount}) {
    if (amount == null) {
      return 'Amount is required';
    }
    if (amount <= 0) {
      return 'Amount must be greater than 0';
    }
    if (amount > 1000000) {
      return 'Amount cannot exceed ₹10,00,000';
    }
    if (maxAmount != null && amount > maxAmount) {
      return 'Amount exceeds maximum allowed (₹${maxAmount.toStringAsFixed(2)})';
    }
    // Check for valid decimal places (max 2)
    if ((amount * 100).truncate() != amount * 100) {
      return 'Amount can have maximum 2 decimal places';
    }
    return null;
  }

  /// Validate account name
  static String? validateAccountName(String? name) {
    if (name == null || name.trim().isEmpty) {
      return 'Account name is required';
    }
    if (name.trim().length < 2) {
      return 'Account name must be at least 2 characters';
    }
    if (name.trim().length > 50) {
      return 'Account name cannot exceed 50 characters';
    }
    // Check for valid characters
    final validChars = RegExp(r'^[a-zA-Z0-9\s\.\-_]+$');
    if (!validChars.hasMatch(name.trim())) {
      return 'Account name contains invalid characters';
    }
    return null;
  }

  /// Validate reason/description
  static String? validateReason(String? reason) {
    if (reason == null || reason.trim().isEmpty) {
      return 'Reason is required';
    }
    if (reason.trim().length < 3) {
      return 'Reason must be at least 3 characters';
    }
    if (reason.trim().length > 200) {
      return 'Reason cannot exceed 200 characters';
    }
    return null;
  }

  /// Validate threshold value
  static String? validateThreshold(double? threshold) {
    if (threshold == null) {
      return 'Threshold is required';
    }
    if (threshold < 0) {
      return 'Threshold cannot be negative';
    }
    if (threshold > 100000) {
      return 'Threshold cannot exceed ₹1,00,000';
    }
    return null;
  }

  /// Validate currency code
  static String? validateCurrency(String? currency) {
    if (currency == null || currency.trim().isEmpty) {
      return 'Currency is required';
    }
    final validCurrencies = ['INR', 'USD', 'EUR', 'GBP'];
    if (!validCurrencies.contains(currency.toUpperCase())) {
      return 'Invalid currency code';
    }
    return null;
  }

  /// Validate ticket price
  static String? validateTicketPrice(double? price) {
    if (price == null) {
      return 'Ticket price is required';
    }
    if (price <= 0) {
      return 'Ticket price must be greater than 0';
    }
    if (price > 100000) {
      return 'Ticket price seems too high';
    }
    return null;
  }

  /// Validate cancellation charge
  static String? validateCancellationCharge(double? charge, double? ticketPrice) {
    if (charge == null) {
      return 'Cancellation charge is required';
    }
    if (charge < 0) {
      return 'Cancellation charge cannot be negative';
    }
    if (ticketPrice != null && charge > ticketPrice) {
      return 'Cancellation charge cannot exceed ticket price';
    }
    return null;
  }
}