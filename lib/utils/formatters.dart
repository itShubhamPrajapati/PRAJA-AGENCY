import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// String extension utilities for formatting and transformations
extension StringExtensions on String {
  /// Convert string to Title Case
  /// Example: "john doe" -> "John Doe"
  String toTitleCase() {
    if (isEmpty) return this;
    return split(' ').map((word) {
      if (word.isEmpty) return word;
      return word[0].toUpperCase() + word.substring(1).toLowerCase();
    }).join(' ');
  }

  /// Format phone number with spaces for better readability
  /// Example: "9029215123" -> "90292 15123"
  String formatPhoneNumber() {
    final digits = replaceAll(RegExp(r'\D'), '');
    if (digits.length == 10) {
      return '${digits.substring(0, 5)} ${digits.substring(5)}';
    }
    return this;
  }

  /// Truncate string with ellipsis if longer than maxLength
  String truncate(int maxLength) {
    if (length <= maxLength) return this;
    return '${substring(0, maxLength - 3)}...';
  }
}

/// Currency formatting utilities
class CurrencyFormatter {
  /// Format amount using Indian locale with rupee symbol
  /// Example: 1500 -> "₹1,500.00"
  static String formatCurrency(double amount) {
    final formatter = NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: 2,
    );
    return formatter.format(amount);
  }

  /// Format amount with rupee symbol and no decimals
  /// Example: 1500 -> "₹1,500"
  static String formatCurrencyNoDecimals(double amount) {
    return '₹${amount.toStringAsFixed(0).replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]},',
    )}';
  }

  /// Format amount with rupee symbol and 2 decimals
  /// Example: 1500.50 -> "₹1,500.50"
  static String formatCurrencyWithDecimals(double amount) {
    return '₹${amount.toStringAsFixed(2).replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]},',
    )}';
  }

  /// Format debit amount with negative sign and red color
  /// Example: 500 -> "-₹500"
  static String formatDebit(double amount) {
    return '-₹${amount.toStringAsFixed(0).replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]},',
    )}';
  }

  /// Format credit amount with positive sign
  /// Example: 1500 -> "+₹1,500"
  static String formatCredit(double amount) {
    return '+₹${amount.toStringAsFixed(0).replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]},',
    )}';
  }

  /// Get color for amount based on positive/negative
  static Color getAmountColor(double amount, {bool isExpense = false}) {
    if (amount == 0) return Colors.grey;
    if (isExpense) return const Color(0xFFEF4444); // Coral Red for expenses
    return amount > 0 ? const Color(0xFF10B981) : const Color(0xFFEF4444); // Neon Mint for income, Coral Red for expense
  }
}

/// Date formatting utilities
class DateFormatter {
  /// Format date for display in cards
  /// Example: 2024-03-15 -> "15 Mar"
  static String formatShort(DateTime date) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${date.day} ${months[date.month - 1]}';
  }

  /// Format date for display in headers
  /// Example: 2024-03-15 -> "15 March 2024"
  static String formatFull(DateTime date) {
    const months = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  /// Get relative date string
  /// Example: today -> "Today", yesterday -> "Yesterday"
  static String getRelativeDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dateOnly = DateTime(date.year, date.month, date.day);
    final difference = today.difference(dateOnly).inDays;

    if (difference == 0) return 'Today';
    if (difference == 1) return 'Yesterday';
    if (difference < 7) return '$difference days ago';
    return formatShort(date);
  }
}

/// Pluralization helper
String pluralize(int count, String singular, [String? plural]) {
  if (count == 1) return singular;
  return plural ?? '${singular}s';
}