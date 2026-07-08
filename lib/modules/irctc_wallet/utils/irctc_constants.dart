/// Constants for IRCTC Wallet module

library;

/// Default values
class IRCTCConstants {
  /// Default currency
  static const String defaultCurrency = 'INR';
  
  /// Default threshold for low balance alert
  static const double defaultThreshold = 1000.0;
  
  /// Minimum amount allowed
  static const double minAmount = 1.0;
  
  /// Maximum amount allowed
  static const double maxAmount = 1000000.0;
  
  /// Default pagination limit
  static const int defaultPageLimit = 50;
  
  /// Quick amount buttons for adding money
  static const List<double> quickAmounts = [100.0, 500.0, 1000.0, 2000.0, 5000.0];
  
  /// Maximum reason length
  static const int maxReasonLength = 200;
  
  /// Maximum notes length
  static const int maxNotesLength = 500;
  
  /// Maximum account name length
  static const int maxAccountNameLength = 50;
  
  /// Database name
  static const String databaseName = 'irctc_wallet.db';
  
  /// Database version
  static const int databaseVersion = 1;
}

/// Route names for navigation
class IRCTCRoutes {
  static const String walletHome = '/irctc-wallet';
  static const String accountList = '/irctc-wallet/accounts';
  static const String createAccount = '/irctc-wallet/create-account';
  static const String editAccount = '/irctc-wallet/edit-account';
  static const String transactionHistory = '/irctc-wallet/transactions';
  static const String addMoney = '/irctc-wallet/add-money';
  static const String withdrawMoney = '/irctc-wallet/withdraw';
  static const String transactionDetail = '/irctc-wallet/transaction';
  static const String reports = '/irctc-wallet/reports';
  static const String settings = '/irctc-wallet/settings';
}

/// String constants
class IRCTCStrings {
  static const String appName = 'IRCTC Wallet';
  static const String walletTitle = 'My Wallet';
  static const String accountsTitle = 'Accounts';
  static const String transactionsTitle = 'Transactions';
  static const String reportsTitle = 'Reports';
  static const String settingsTitle = 'Settings';
  
  static const String createAccountTitle = 'Create Account';
  static const String editAccountTitle = 'Edit Account';
  static const String addMoneyTitle = 'Add Money';
  static const String withdrawTitle = 'Withdraw';
  
  static const String currentBalance = 'Current Balance';
  static const String totalSpent = 'Total Spent';
  static const String totalRefund = 'Total Refund';
  static const String totalLoss = 'Total Loss';
  static const String lowBalanceWarning = 'Low Balance Warning';
  static const String recentTransactions = 'Recent Transactions';
  static const String viewAllTransactions = 'View All';
  
  static const String noAccounts = 'No accounts yet';
  static const String createFirstAccount = 'Create your first wallet account';
  static const String noTransactions = 'No transactions yet';
  static const String noTransactionsSubtitle = 'Your transactions will appear here';
  
  static const String addMoneyButton = 'Add Money';
  static const String withdrawButton = 'Withdraw';
  static const String transferButton = 'Transfer';
  static const String historyButton = 'History';
  static const String reportsButton = 'Reports';
  
  static const String confirmDelete = 'Confirm Delete';
  static const String deleteAccountWarning = 'Are you sure you want to delete this account? All transaction history will be lost.';
  static const String cancelButton = 'Cancel';
  static const String deleteButton = 'Delete';
  
  static const String success = 'Success';
  static const String error = 'Error';
  static const String loading = 'Loading...';
  
  static const String insufficientBalance = 'Insufficient balance';
  static const String accountNotFound = 'Account not found';
  static const String transactionFailed = 'Transaction failed';
  static const String accountCreated = 'Account created successfully';
  static const String moneyAdded = 'Money added successfully';
  static const String moneyWithdrawn = 'Money withdrawn successfully';
  static const String transactionReversed = 'Transaction reversed successfully';
}

/// Color constants (will be used with theme)
class IRCTCColors {
  static const int creditColor = 0xFF4CAF50;      // Green
  static const int debitColor = 0xFFF44336;        // Red
  static const int lossColor = 0xFFFF9800;         // Orange
  static const int reverseColor = 0xFF9E9E9E;      // Grey
  static const int warningColor = 0xFFFFC107;      // Amber
  static const int successColor = 0xFF4CAF50;      // Green
  static const int errorColor = 0xFFF44336;       // Red
  static const int infoColor = 0xFF2196F3;        // Blue
}

/// Icon constants
class IRCTCIcons {
  static const String wallet = 'wallet';
  static const String account = 'account_balance';
  static const String addMoney = 'add_circle';
  static const String withdraw = 'remove_circle';
  static const String transaction = 'receipt';
  static const String history = 'history';
  static const String report = 'analytics';
  static const String settings = 'settings';
  static const String credit = 'arrow_downward';
  static const String debit = 'arrow_upward';
  static const String loss = 'warning';
  static const String reverse = 'undo';
}

/// Error messages
class IRCTCErrors {
  static const String invalidAmount = 'Please enter a valid amount';
  static const String amountTooHigh = 'Amount exceeds maximum limit';
  static const String insufficientBalance = 'Insufficient balance in wallet';
  static const String accountNotActive = 'Account is not active';
  static const String accountNotFound = 'Account not found';
  static const String transactionNotFound = 'Transaction not found';
  static const String alreadyReversed = 'Transaction is already reversed';
  static const String cannotReverseReversal = 'Cannot reverse a reversal transaction';
  static const String databaseError = 'Database operation failed';
  static const String unknownError = 'An unknown error occurred';
}

/// Validation messages
class IRCTCValidationMessages {
  static const String amountRequired = 'Amount is required';
  static const String amountPositive = 'Amount must be greater than 0';
  static const String nameRequired = 'Account name is required';
  static const String nameTooShort = 'Account name must be at least 2 characters';
  static const String nameTooLong = 'Account name cannot exceed 50 characters';
  static const String reasonRequired = 'Reason is required';
  static const String reasonTooShort = 'Reason must be at least 3 characters';
}