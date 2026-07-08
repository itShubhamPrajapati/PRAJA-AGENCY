import 'package:flutter/material.dart';

/// Safe percentage calculation utility
/// Avoids divide-by-zero and handles null values

class CalculationUtil {
  /// Calculate percentage change between two values
  /// Returns null if previous is 0 or both are null
  static double? calculatePercentageChange(double? current, double? previous) {
    if (current == null || previous == null) return null;
    if (previous == 0) return null;
    return ((current - previous) / previous) * 100;
  }

  /// Format percentage for display
  /// Returns "No data" if value is null
  /// Returns "+X%" for positive, "-X%" for negative
  static String formatPercentage(double? value) {
    if (value == null) return "No data";
    
    final formatted = value.abs().toStringAsFixed(0);
    if (value > 0) {
      return '+$formatted%';
    } else if (value < 0) {
      return '-$formatted%';
    } else {
      return '0%';
    }
  }

  /// Get color for percentage value
  static Color getPercentageColor(double? value) {
    if (value == null) return Colors.grey;
    if (value > 0) return const Color(0xFF10B981); // Green
    if (value < 0) return const Color(0xFFEF4444); // Red
    return Colors.grey;
  }
}

/// Extension for easy formatting
extension PercentageExtension on double? {
  String get formattedPercent => CalculationUtil.formatPercentage(this);
  Color get percentColor => CalculationUtil.getPercentageColor(this);
}

/// Wallet balance calculation
class WalletCalculation {
  /// Calculate total balance from transactions
  static double calculateBalance(List<Map<String, dynamic>> transactions) {
    double balance = 0;
    for (var tx in transactions) {
      final type = tx['type'] as String?;
      final amount = tx['amount'] as double? ?? 0;
      if (type == 'credit' || type == 'deposit') {
        balance += amount;
      } else {
        balance -= amount;
      }
    }
    return balance;
  }

  /// Calculate total earnings
  static double calculateEarnings({
    required double totalProfit,
    required double expenses,
    required double refunds,
  }) {
    return totalProfit - expenses - refunds;
  }
}