/// Utility functions for IRCTC Wallet formatting
library;

import 'package:intl/intl.dart';
import '../data/irctc_model.dart';

/// Formatting utilities for IRCTC Wallet
class IRCTCFormatters {
  /// Format amount with currency symbol
  static String formatCurrency(double amount, {String symbol = '₹'}) {
    final formatter = NumberFormat.currency(
      symbol: symbol,
      decimalDigits: 2,
    );
    return formatter.format(amount);
  }

  /// Format amount without currency symbol
  static String formatAmount(double amount) {
    return amount.toStringAsFixed(2);
  }

  /// Format date for display
  static String formatDate(DateTime date, {String pattern = 'dd-MM-yyyy'}) {
    return DateFormat(pattern).format(date);
  }

  /// Format date and time
  static String formatDateTime(DateTime dateTime, {String pattern = 'dd-MM-yyyy HH:mm'}) {
    return DateFormat(pattern).format(dateTime);
  }

  /// Format time only
  static String formatTime(DateTime time) {
    return DateFormat('HH:mm').format(time);
  }

  /// Format relative time (e.g., "2 hours ago")
  static String formatRelativeTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inDays > 30) {
      return formatDate(dateTime);
    } else if (difference.inDays > 0) {
      return '${difference.inDays} day${difference.inDays > 1 ? 's' : ''} ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} hour${difference.inHours > 1 ? 's' : ''} ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} minute${difference.inMinutes > 1 ? 's' : ''} ago';
    } else {
      return 'Just now';
    }
  }

  /// Format transaction type for display
  static String formatTransactionType(IRCTCTransactionType type) {
    switch (type) {
      case IRCTCTransactionType.credit:
        return 'Credit';
      case IRCTCTransactionType.debit:
        return 'Debit';
      case IRCTCTransactionType.loss:
        return 'Loss';
      case IRCTCTransactionType.reverse:
        return 'Reversed';
    }
  }

  /// Format balance with sign indicator
  static String formatBalanceWithSign(double balance, IRCTCTransactionType type) {
    final prefix = type == IRCTCTransactionType.credit ? '+' : '-';
    return '$prefix${formatCurrency(balance.abs())}';
  }

  /// Format large numbers with Indian numbering system (lakh, crore)
  static String formatIndianNumber(double number) {
    if (number < 1000) {
      return number.toStringAsFixed(0);
    } else if (number < 100000) {
      return '${(number / 1000).toStringAsFixed(1)}K';
    } else if (number < 10000000) {
      return '${(number / 100000).toStringAsFixed(1)}L';
    } else {
      return '${(number / 10000000).toStringAsFixed(1)}Cr';
    }
  }

  /// Format percentage
  static String formatPercentage(double value, {int decimals = 1}) {
    return '${value.toStringAsFixed(decimals)}%';
  }

  /// Parse amount from string
  static double? parseAmount(String value) {
    // Remove currency symbols and commas
    final cleanValue = value.replaceAll(RegExp(r'[₹,\s]'), '');
    return double.tryParse(cleanValue);
  }

  /// Format transaction reason with truncation
  static String formatReason(String reason, {int maxLength = 30}) {
    if (reason.length <= maxLength) {
      return reason;
    }
    return '${reason.substring(0, maxLength - 3)}...';
  }

  /// Get short month name
  static String getShortMonth(int month) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return months[month - 1];
  }

  /// Get full month name
  static String getFullMonth(int month) {
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return months[month - 1];
  }

  /// Format date range
  static String formatDateRange(DateTime start, DateTime end) {
    if (start.year == end.year && start.month == end.month && start.day == end.day) {
      return formatDate(start);
    }
    if (start.year == end.year) {
      return '${formatDate(start)} - ${formatDate(end, pattern: 'dd MMM')}';
    }
    return '${formatDate(start)} - ${formatDate(end)}';
  }
}