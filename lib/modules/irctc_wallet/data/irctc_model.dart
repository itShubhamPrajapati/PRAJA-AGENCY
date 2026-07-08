/// IRCTC Wallet module data models
/// These are immutable classes with copyWith methods for safe data manipulation
library;

part 'irctc_account.dart';
part 'irctc_transaction.dart';

/// Transaction type enum for categorizing wallet transactions
enum IRCTCTransactionType {
  /// Money added to wallet
  credit,
  
  /// Money deducted from wallet
  debit,
  
  /// Cancellation or loss transaction
  loss,
  
  /// Reversal of a previous transaction
  reverse,
}

/// Extension to convert IRCTCTransactionType to/from string
extension IRCTCTransactionTypeExtension on IRCTCTransactionType {
  String get value {
    switch (this) {
      case IRCTCTransactionType.credit:
        return 'credit';
      case IRCTCTransactionType.debit:
        return 'debit';
      case IRCTCTransactionType.loss:
        return 'loss';
      case IRCTCTransactionType.reverse:
        return 'reverse';
    }
  }

  static IRCTCTransactionType fromString(String value) {
    switch (value) {
      case 'credit':
        return IRCTCTransactionType.credit;
      case 'debit':
        return IRCTCTransactionType.debit;
      case 'loss':
        return IRCTCTransactionType.loss;
      case 'reverse':
        return IRCTCTransactionType.reverse;
      default:
        return IRCTCTransactionType.debit;
    }
  }
}
