import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:intl/intl.dart';
import 'package:excel/excel.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../models/wallet_transaction.dart';
import '../models/booking_id.dart';
import 'database_service.dart';
import 'firestore_service.dart';

/// Enhanced wallet operations service
/// Provides add money, withdraw, transfer, export functionality
class WalletOperationsService {
  static WalletOperationsService? _instance;
  static WalletOperationsService get instance =>
      _instance ??= WalletOperationsService._();

  WalletOperationsService._();

  final DatabaseService _db = DatabaseService();

  // Validation limits
  static const double minAddAmount = 100.0;
  static const double maxAddAmount = 50000.0;
  static const double minWithdrawAmount = 100.0;
  static const double maxWithdrawAmount = 50000.0;

  // ==========================================================================
  // ADD MONEY FUNCTIONALITY
  // ==========================================================================

  /// Validate add money amount
  String? validateAddAmount(double amount) {
    if (amount <= 0) {
      return 'Amount must be greater than zero';
    }
    if (amount < minAddAmount) {
      return 'Minimum amount is ₹${minAddAmount.toStringAsFixed(0)}';
    }
    if (amount > maxAddAmount) {
      return 'Maximum amount is ₹${maxAddAmount.toStringAsFixed(0)}';
    }
    return null; // Valid
  }

  /// Add money to a wallet
  /// Returns result with success status and message
  Future<OperationResult> addMoney({
    required String bookingId,
    required double amount,
    required PaymentMethodAddMoney method,
    String? upiId,
    String? cardLast4,
    String? bankName,
    String? reference,
    String? notes,
  }) async {
    // Validate amount
    final validationError = validateAddAmount(amount);
    if (validationError != null) {
      return OperationResult(success: false, message: validationError);
    }

    try {
      // Get current balance
      final bookingIds = await _db.getAllBookingIds();
      final booking = bookingIds.firstWhere(
        (b) => b.id == bookingId,
        orElse: () => throw Exception('Wallet not found'),
      );

      final balanceBefore = booking.balance;
      final balanceAfter = balanceBefore + amount;

      // Create transaction
      final transaction = WalletTransaction(
        bookingId: bookingId,
        type: WalletTransactionType.credit,
        amount: amount,
        balanceBefore: balanceBefore,
        balanceAfter: balanceAfter,
        description: _buildAddMoneyDescription(
          method,
          upiId,
          cardLast4,
          bankName,
        ),
        reference: reference,
        transactionDate: DateTime.now(),
      );

      // Save to database
      await _db.insertWalletTransaction(transaction);

      // Update wallet balance
      final updatedBooking = booking.copyWith(balance: balanceAfter);
      await _db.updateBookingId(updatedBooking);

      // CRITICAL: Force sync updated BookingId to Firestore
      await _db.insertBookingId(updatedBooking, syncToCloud: true);

      return OperationResult(
        success: true,
        message: 'Successfully added ₹${amount.toStringAsFixed(2)} to wallet',
        transactionId: transaction.id,
        newBalance: balanceAfter,
      );
    } catch (e) {
      return OperationResult(
        success: false,
        message: 'Failed to add money: $e',
      );
    }
  }

  String _buildAddMoneyDescription(
    PaymentMethodAddMoney method,
    String? upiId,
    String? cardLast4,
    String? bankName,
  ) {
    switch (method) {
      case PaymentMethodAddMoney.upi:
        return 'Added via UPI${upiId != null ? ' ($upiId)' : ''}';
      case PaymentMethodAddMoney.card:
        return 'Added via Card${cardLast4 != null ? ' (****$cardLast4)' : ''}';
      case PaymentMethodAddMoney.netBanking:
        return 'Added via Net Banking${bankName != null ? ' ($bankName)' : ''}';
    }
  }

  // ==========================================================================
  // WITHDRAW MONEY FUNCTIONALITY
  // ==========================================================================

  /// Validate withdraw amount
  String? validateWithdrawAmount(double amount, double currentBalance) {
    if (amount <= 0) {
      return 'Amount must be greater than zero';
    }
    if (amount < minWithdrawAmount) {
      return 'Minimum withdrawal amount is ₹${minWithdrawAmount.toStringAsFixed(0)}';
    }
    if (amount > maxWithdrawAmount) {
      return 'Maximum withdrawal amount is ₹${maxWithdrawAmount.toStringAsFixed(0)}';
    }
    if (amount > currentBalance) {
      return 'Insufficient balance. Available: ₹${currentBalance.toStringAsFixed(2)}';
    }
    return null; // Valid
  }

  /// Withdraw money from a wallet
  Future<OperationResult> withdrawMoney({
    required String bookingId,
    required double amount,
    required WithdrawMethod method,
    String? upiId,
    String? bankAccountNumber,
    String? bankIfsc,
    String? bankName,
    String? notes,
  }) async {
    try {
      // Get current balance
      final bookingIds = await _db.getAllBookingIds();
      final booking = bookingIds.firstWhere(
        (b) => b.id == bookingId,
        orElse: () => throw Exception('Wallet not found'),
      );

      // Validate amount
      final validationError = validateWithdrawAmount(amount, booking.balance);
      if (validationError != null) {
        return OperationResult(success: false, message: validationError);
      }

      final balanceBefore = booking.balance;
      final balanceAfter = balanceBefore - amount;

      // Create transaction
      final transaction = WalletTransaction(
        bookingId: bookingId,
        type: WalletTransactionType.debit,
        amount: amount,
        balanceBefore: balanceBefore,
        balanceAfter: balanceAfter,
        description: _buildWithdrawDescription(method, upiId, bankName),
        reference: 'WTH-${DateTime.now().millisecondsSinceEpoch}',
        transactionDate: DateTime.now(),
      );

      // Save to database
      await _db.insertWalletTransaction(transaction);

      // Update wallet balance
      final updatedBooking = booking.copyWith(balance: balanceAfter);
      await _db.updateBookingId(updatedBooking);

      // CRITICAL: Force sync updated BookingId to Firestore
      await _db.insertBookingId(updatedBooking, syncToCloud: true);

      return OperationResult(
        success: true,
        message:
            'Withdrawal request of ₹${amount.toStringAsFixed(2)} initiated',
        transactionId: transaction.id,
        newBalance: balanceAfter,
      );
    } catch (e) {
      return OperationResult(success: false, message: 'Failed to withdraw: $e');
    }
  }

  String _buildWithdrawDescription(
    WithdrawMethod method,
    String? upiId,
    String? bankName,
  ) {
    switch (method) {
      case WithdrawMethod.upi:
        return 'Withdrawn via UPI${upiId != null ? ' ($upiId)' : ''}';
      case WithdrawMethod.bankTransfer:
        return 'Withdrawn via Bank Transfer${bankName != null ? ' ($bankName)' : ''}';
    }
  }

  // ==========================================================================
  // WALLET TO WALLET TRANSFER
  // ==========================================================================

  /// Transfer money between wallets
  Future<OperationResult> transferBetweenWallets({
    required String fromBookingId,
    required String toBookingId,
    required double amount,
    String? notes,
  }) async {
    try {
      if (fromBookingId == toBookingId) {
        return OperationResult(
          success: false,
          message: 'Cannot transfer to the same wallet',
        );
      }

      final bookingIds = await _db.getAllBookingIds();

      final fromBooking = bookingIds.firstWhere(
        (b) => b.id == fromBookingId,
        orElse: () => throw Exception('Source wallet not found'),
      );

      final toBooking = bookingIds.firstWhere(
        (b) => b.id == toBookingId,
        orElse: () => throw Exception('Destination wallet not found'),
      );

      if (amount <= 0) {
        return OperationResult(
          success: false,
          message: 'Amount must be greater than zero',
        );
      }

      if (amount > fromBooking.balance) {
        return OperationResult(
          success: false,
          message: 'Insufficient balance in source wallet',
        );
      }

      // Debit from source
      final fromTransaction = WalletTransaction(
        bookingId: fromBookingId,
        type: WalletTransactionType.debit,
        amount: amount,
        balanceBefore: fromBooking.balance,
        balanceAfter: fromBooking.balance - amount,
        description: 'Transferred to ${toBooking.bookingId}',
        reference: 'TRF-${DateTime.now().millisecondsSinceEpoch}',
        transactionDate: DateTime.now(),
      );

      // Credit to destination
      final toTransaction = WalletTransaction(
        bookingId: toBookingId,
        type: WalletTransactionType.credit,
        amount: amount,
        balanceBefore: toBooking.balance,
        balanceAfter: toBooking.balance + amount,
        description: 'Received from ${fromBooking.bookingId}',
        reference: fromTransaction.reference,
        transactionDate: DateTime.now(),
      );

      // Save transactions
      await _db.insertWalletTransaction(fromTransaction);
      await _db.insertWalletTransaction(toTransaction);

      // Update balances
      final updatedFromBooking = fromBooking.copyWith(
        balance: fromBooking.balance - amount,
      );
      final updatedToBooking = toBooking.copyWith(
        balance: toBooking.balance + amount,
      );

      await _db.updateBookingId(updatedFromBooking);
      await _db.updateBookingId(updatedToBooking);

      // CRITICAL: Force sync both BookingIds to Firestore
      await _db.insertBookingId(updatedFromBooking, syncToCloud: true);
      await _db.insertBookingId(updatedToBooking, syncToCloud: true);

      return OperationResult(
        success: true,
        message: '₹${amount.toStringAsFixed(2)} transferred successfully',
        transactionId: fromTransaction.id,
      );
      await _db.updateBookingId(
        toBooking.copyWith(balance: toBooking.balance + amount),
      );

      return OperationResult(
        success: true,
        message: '₹${amount.toStringAsFixed(2)} transferred successfully',
        transactionId: fromTransaction.id,
      );
    } catch (e) {
      return OperationResult(success: false, message: 'Transfer failed: $e');
    }
  }

  // ==========================================================================
  // EXPORT FUNCTIONALITY
  // ==========================================================================

  /// Export wallet statement to PDF
  Future<String?> exportToPdf({
    required String bookingId,
    required List<WalletTransaction> transactions,
    required BookingId wallet,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final pdf = pw.Document();
      final currencyFormat = NumberFormat.currency(
        locale: 'en_IN',
        symbol: 'Rs.',
        decimalDigits: 2,
      );
      final dateFormat = DateFormat('dd MMM yyyy');
      final dateRange = startDate != null && endDate != null
          ? '${dateFormat.format(startDate)} - ${dateFormat.format(endDate)}'
          : 'All Time';

      // Calculate summary
      final credits = transactions
          .where((t) => t.type.isCredit)
          .fold<double>(0, (sum, t) => sum + t.amount);
      final debits = transactions
          .where((t) => !t.type.isCredit)
          .fold<double>(0, (sum, t) => sum + t.amount);

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(32),
          header: (context) => pw.Container(
            padding: const pw.EdgeInsets.only(bottom: 16),
            decoration: const pw.BoxDecoration(
              border: pw.Border(
                bottom: pw.BorderSide(color: PdfColors.grey300, width: 1),
              ),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text(
                  'Praja Agency',
                  style: pw.TextStyle(
                    fontSize: 24,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.indigo900,
                  ),
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      'Wallet Statement',
                      style: pw.TextStyle(
                        fontSize: 14,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.grey700,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      dateRange,
                      style: pw.TextStyle(
                        fontSize: 10,
                        color: PdfColors.grey600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          footer: (context) => pw.Container(
            padding: const pw.EdgeInsets.only(top: 8),
            decoration: const pw.BoxDecoration(
              border: pw.Border(
                top: pw.BorderSide(color: PdfColors.grey300, width: 0.5),
              ),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'Generated by Praja Agency System on ${DateFormat('dd MMM yyyy, HH:mm').format(DateTime.now())}',
                  style: pw.TextStyle(fontSize: 8, color: PdfColors.grey500),
                ),
                pw.Text(
                  'Page ${context.pageNumber} of ${context.pagesCount}',
                  style: pw.TextStyle(fontSize: 8, color: PdfColors.grey500),
                ),
              ],
            ),
          ),
          build: (context) => [
            // Wallet Details Card
            pw.Container(
              margin: const pw.EdgeInsets.only(bottom: 24),
              padding: const pw.EdgeInsets.all(16),
              decoration: pw.BoxDecoration(
                color: PdfColors.grey100,
                borderRadius: pw.BorderRadius.circular(8),
                border: pw.Border.all(color: PdfColors.grey300),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'Wallet Overview',
                    style: pw.TextStyle(
                      fontSize: 14,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.indigo900,
                    ),
                  ),
                  pw.SizedBox(height: 16),
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
                    children: [
                      _buildWalletCard(
                        'Wallet ID',
                        wallet.bookingId,
                        PdfColors.indigo900,
                      ),
                      _buildWalletCard(
                        'Current Balance',
                        currencyFormat.format(wallet.balance),
                        PdfColors.green700,
                      ),
                      _buildWalletCard(
                        'Total Credits',
                        currencyFormat.format(credits),
                        PdfColors.teal700,
                      ),
                      _buildWalletCard(
                        'Total Debits',
                        currencyFormat.format(debits),
                        PdfColors.orange700,
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Transactions Table
            pw.Text(
              'Transaction History',
              style: pw.TextStyle(
                fontSize: 12,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.indigo900,
              ),
            ),
            pw.SizedBox(height: 12),
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white,
              ),
              headerDecoration: const pw.BoxDecoration(
                color: PdfColors.indigo900,
              ),
              cellStyle: const pw.TextStyle(fontSize: 9),
              cellHeight: 28,
              headers: ['Date', 'Type', 'Description', 'Amount', 'Balance'],
              data: transactions.asMap().entries.map((entry) {
                final t = entry.value;
                return [
                  dateFormat.format(t.transactionDate),
                  t.type.displayName,
                  t.description ?? '-',
                  t.type.isCredit
                      ? '+${currencyFormat.format(t.amount)}'
                      : '-${currencyFormat.format(t.amount)}',
                  currencyFormat.format(t.balanceAfter),
                ];
              }).toList(),
            ),
          ],
        ),
      );

      final output = await getApplicationDocumentsDirectory();
      final fileName =
          'wallet_statement_${wallet.bookingId}_${DateTime.now().millisecondsSinceEpoch}.pdf';
      final file = File('${output.path}/$fileName');
      await file.writeAsBytes(await pdf.save());
      return file.path;
    } catch (e) {
      debugPrint('PDF export error: $e');
      return null;
    }
  }

  pw.Widget _buildWalletCard(String label, String value, PdfColor color) {
    return pw.Container(
      width: 110,
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        color: PdfColors.white,
        borderRadius: pw.BorderRadius.circular(6),
        border: pw.Border.all(color: color, width: 1.5),
      ),
      child: pw.Column(
        children: [
          pw.Text(
            label,
            style: pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: 10,
              fontWeight: pw.FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  /// Export wallet data to CSV
  Future<String?> exportToCsv({
    required String bookingId,
    required List<WalletTransaction> transactions,
    required BookingId wallet,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final excel = Excel.createExcel();
      final sheet = excel['Wallet Statement'];

      // Header row
      sheet.appendRow([TextCellValue('Wallet Statement')]);
      sheet.appendRow([TextCellValue('Wallet ID: ${wallet.bookingId}')]);
      sheet.appendRow([
        TextCellValue('Current Balance: ₹${wallet.balance.toStringAsFixed(2)}'),
      ]);
      sheet.appendRow([]);

      // Column headers
      sheet.appendRow([
        TextCellValue('Date'),
        TextCellValue('Time'),
        TextCellValue('Type'),
        TextCellValue('Description'),
        TextCellValue('Amount'),
        TextCellValue('Balance Before'),
        TextCellValue('Balance After'),
        TextCellValue('Reference'),
      ]);

      // Data rows
      final timeFormat = DateFormat('HH:mm:ss');
      final dateFormat = DateFormat('dd-MM-yyyy');

      for (final t in transactions) {
        sheet.appendRow([
          TextCellValue(dateFormat.format(t.transactionDate)),
          TextCellValue(timeFormat.format(t.transactionDate)),
          TextCellValue(t.type.displayName),
          TextCellValue(t.description ?? ''),
          TextCellValue(t.amount.toStringAsFixed(2)),
          TextCellValue(t.balanceBefore.toStringAsFixed(2)),
          TextCellValue(t.balanceAfter.toStringAsFixed(2)),
          TextCellValue(t.reference ?? ''),
        ]);
      }

      // Save to file
      final output = await getApplicationDocumentsDirectory();
      final fileName =
          'wallet_${wallet.bookingId}_${DateTime.now().millisecondsSinceEpoch}.csv';
      final file = File('${output.path}/$fileName');
      await file.writeAsBytes(excel.encode()!);

      return file.path;
    } catch (e) {
      debugPrint('CSV export error: $e');
      return null;
    }
  }

  // ==========================================================================
  // PAGINATION & FILTERING
  // ==========================================================================

  /// Get transactions with pagination
  Future<List<WalletTransaction>> getTransactionsPaginated({
    required String bookingId,
    required int page,
    required int pageSize,
    WalletTransactionType? typeFilter,
    String? searchQuery,
  }) async {
    var transactions = await _db.getWalletTransactionsByBookingId(bookingId);

    // Apply type filter
    if (typeFilter != null) {
      transactions = transactions.where((t) => t.type == typeFilter).toList();
    }

    // Apply search
    if (searchQuery != null && searchQuery.isNotEmpty) {
      final query = searchQuery.toLowerCase();
      transactions = transactions
          .where(
            (t) =>
                (t.description?.toLowerCase().contains(query) ?? false) ||
                (t.reference?.toLowerCase().contains(query) ?? false) ||
                t.amount.toString().contains(query),
          )
          .toList();
    }

    // Sort by date descending
    transactions.sort((a, b) => b.transactionDate.compareTo(a.transactionDate));

    // Paginate
    final startIndex = (page - 1) * pageSize;
    if (startIndex >= transactions.length) return [];

    final endIndex = (startIndex + pageSize).clamp(0, transactions.length);
    return transactions.sublist(startIndex, endIndex);
  }

  /// Get transaction count
  Future<int> getTransactionCount({
    required String bookingId,
    WalletTransactionType? typeFilter,
  }) async {
    var transactions = await _db.getWalletTransactionsByBookingId(bookingId);

    if (typeFilter != null) {
      transactions = transactions.where((t) => t.type == typeFilter).toList();
    }

    return transactions.length;
  }

  /// Get last N transactions for preview
  Future<List<WalletTransaction>> getLastTransactions(
    String bookingId,
    int count,
  ) async {
    final transactions = await _db.getWalletTransactionsByBookingId(bookingId);
    transactions.sort((a, b) => b.transactionDate.compareTo(a.transactionDate));
    return transactions.take(count).toList();
  }
}

/// Payment method for adding money
enum PaymentMethodAddMoney { upi, card, netBanking }

/// Withdraw method
enum WithdrawMethod { upi, bankTransfer }

/// Result of a wallet operation
class OperationResult {
  final bool success;
  final String message;
  final String? transactionId;
  final double? newBalance;

  OperationResult({
    required this.success,
    required this.message,
    this.transactionId,
    this.newBalance,
  });
}

/// Extension for amount formatting
extension AmountFormatter on double {
  String get formatted {
    final formatter = NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: 2,
    );
    return formatter.format(this);
  }
}
