/// Domain entities for IRCTC Wallet
/// Contains business entities and use cases for the wallet system

library;

import '../data/irctc_model.dart';

export '../data/irctc_model.dart' show IRCTCAccount, IRCTCTransaction, IRCTCTransactionType;

/// Filter options for transactions
class IRCTCTransactionFilter {
  final DateTime? startDate;
  final DateTime? endDate;
  final List<IRCTCTransactionType>? types;
  final double? minAmount;
  final double? maxAmount;
  final String? ticketId;
  final bool includeReversed;

  const IRCTCTransactionFilter({
    this.startDate,
    this.endDate,
    this.types,
    this.minAmount,
    this.maxAmount,
    this.ticketId,
    this.includeReversed = true,
  });

  IRCTCTransactionFilter copyWith({
    DateTime? startDate,
    DateTime? endDate,
    List<IRCTCTransactionType>? types,
    double? minAmount,
    double? maxAmount,
    String? ticketId,
    bool? includeReversed,
  }) {
    return IRCTCTransactionFilter(
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      types: types ?? this.types,
      minAmount: minAmount ?? this.minAmount,
      maxAmount: maxAmount ?? this.maxAmount,
      ticketId: ticketId ?? this.ticketId,
      includeReversed: includeReversed ?? this.includeReversed,
    );
  }
}

/// Sort options for transactions
enum IRCTCSortBy {
  date,
  amount,
  type,
}

/// Report data class for analytics
class IRCTCReport {
  final DateTime startDate;
  final DateTime endDate;
  final double totalCredit;
  final double totalDebit;
  final double totalLoss;
  final double netChange;
  final int transactionCount;
  final Map<String, double> typeBreakdown;
  final List<IRCTCTransaction> transactions;

  const IRCTCReport({
    required this.startDate,
    required this.endDate,
    required this.totalCredit,
    required this.totalDebit,
    required this.totalLoss,
    required this.netChange,
    required this.transactionCount,
    required this.typeBreakdown,
    required this.transactions,
  });
}

/// Account statistics summary
class IRCTCAccountStats {
  final IRCTCAccount account;
  final int totalTransactions;
  final double averageTransaction;
  final double averageDailyBalance;
  final int transactionFrequency;
  final Map<String, double> spendingPatterns;

  const IRCTCAccountStats({
    required this.account,
    required this.totalTransactions,
    required this.averageTransaction,
    required this.averageDailyBalance,
    required this.transactionFrequency,
    required this.spendingPatterns,
  });
}

/// Daily report data
class IRCTCDailyReport {
  final DateTime date;
  final List<IRCTCTransaction> transactions;
  final double totalCredit;
  final double totalDebit;
  final double closingBalance;

  const IRCTCDailyReport({
    required this.date,
    required this.transactions,
    required this.totalCredit,
    required this.totalDebit,
    required this.closingBalance,
  });
}

/// Weekly report data
class IRCTCWeeklyReport {
  final DateTime startDate;
  final DateTime endDate;
  final Map<DateTime, IRCTCDailyReport> dailyBreakdown;
  final double totalCredit;
  final double totalDebit;
  final double netChange;

  const IRCTCWeeklyReport({
    required this.startDate,
    required this.endDate,
    required this.dailyBreakdown,
    required this.totalCredit,
    required this.totalDebit,
    required this.netChange,
  });
}

/// Monthly report data
class IRCTCMonthlyReport {
  final int year;
  final int month;
  final Map<DateTime, IRCTCDailyReport> dailyBreakdown;
  final double totalCredit;
  final double totalDebit;
  final double totalLoss;
  final double netChange;
  final Map<String, double> categoryBreakdown;

  const IRCTCMonthlyReport({
    required this.year,
    required this.month,
    required this.dailyBreakdown,
    required this.totalCredit,
    required this.totalDebit,
    required this.totalLoss,
    required this.netChange,
    required this.categoryBreakdown,
  });
}

/// Alert type for low balance notifications
enum IRCTCAlertType {
  inApp,
  notification,
  callback,
}

/// Alert configuration
class IRCTCAlertConfig {
  final IRCTCAlertType type;
  final bool enabled;
  final void Function(IRCTCAccount)? onAlert;

  const IRCTCAlertConfig({
    required this.type,
    this.enabled = true,
    this.onAlert,
  });
}

/// Wallet settings for the user
class IRCTCWalletSettings {
  final bool autoDeductOnBooking;
  final String? defaultAccountId;
  final bool confirmOnTransaction;
  final IRCTCAlertConfig lowBalanceAlert;

  const IRCTCWalletSettings({
    this.autoDeductOnBooking = false,
    this.defaultAccountId,
    this.confirmOnTransaction = true,
    this.lowBalanceAlert = const IRCTCAlertConfig(
      type: IRCTCAlertType.inApp,
      enabled: true,
    ),
  });

  IRCTCWalletSettings copyWith({
    bool? autoDeductOnBooking,
    String? defaultAccountId,
    bool? confirmOnTransaction,
    IRCTCAlertConfig? lowBalanceAlert,
  }) {
    return IRCTCWalletSettings(
      autoDeductOnBooking: autoDeductOnBooking ?? this.autoDeductOnBooking,
      defaultAccountId: defaultAccountId ?? this.defaultAccountId,
      confirmOnTransaction: confirmOnTransaction ?? this.confirmOnTransaction,
      lowBalanceAlert: lowBalanceAlert ?? this.lowBalanceAlert,
    );
  }
}