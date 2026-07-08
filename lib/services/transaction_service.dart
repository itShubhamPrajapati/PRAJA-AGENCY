import '../models/unified_transaction.dart';
import '../models/ticket.dart';
import 'calculation_service.dart';

/// Transaction Service - Wrapper for unified transaction operations
/// Works with existing database but provides calculation functions
class TransactionService {
  static final TransactionService _instance = TransactionService._internal();
  factory TransactionService() => _instance;
  TransactionService._internal();

  // In-memory cache for unified transactions
  final List<UnifiedTransaction> _transactions = [];

  // ==================== CRUD OPERATIONS ====================

  /// Get all transactions
  List<UnifiedTransaction> getAll() => List.unmodifiable(_transactions);

  /// Get transaction by ID
  UnifiedTransaction? getById(String id) {
    try {
      return _transactions.firstWhere((t) => t.id == id);
    } catch (e) {
      return null;
    }
  }

  /// Get transactions by ticket ID
  List<UnifiedTransaction> getByTicketId(String ticketId) {
    return _transactions
        .where((t) => t.relatedTicketId == ticketId)
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  /// Get transactions by customer ID
  List<UnifiedTransaction> getByCustomerId(String customerId) {
    return _transactions
        .where((t) => t.customerId == customerId)
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  /// Get transactions by booking ID (wallet)
  List<UnifiedTransaction> getByBookingId(String bookingId) {
    return _transactions
        .where((t) => t.bookingId == bookingId)
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  /// Get transactions by date range
  List<UnifiedTransaction> getByDateRange(DateTime start, DateTime end) {
    return _transactions
        .where((t) =>
            t.date.isAfter(start.subtract(const Duration(days: 1))) &&
            t.date.isBefore(end.add(const Duration(days: 1))))
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  /// Get transactions by type
  List<UnifiedTransaction> getByType(UnifiedTransactionType type) {
    return _transactions.where((t) => t.type == type).toList();
  }

  /// Get transactions by category
  List<UnifiedTransaction> getByCategory(TransactionCategory category) {
    return _transactions.where((t) => t.category == category).toList();
  }

  // ==================== ADD/REMOVE OPERATIONS ====================

  /// Add transaction to cache
  void add(UnifiedTransaction transaction) {
    _transactions.insert(0, transaction);
  }

  /// Remove transaction from cache
  void remove(String id) {
    _transactions.removeWhere((t) => t.id == id);
  }

  /// Clear cache
  void clear() {
    _transactions.clear();
  }

  /// Load from existing transactions
  void loadFromExisting(List<UnifiedTransaction> transactions) {
    _transactions.clear();
    _transactions.addAll(transactions);
  }

  // ==================== HELPER METHODS ====================

  /// Get wallet balance for a booking ID
  double getWalletBalance(String bookingId) {
    return CalculationService.calculateWalletBalance(
      transactions: _transactions,
      bookingId: bookingId,
    );
  }

  /// Get total profit
  double getTotalProfit() {
    return CalculationService.calculateTotalProfit(transactions: _transactions);
  }

  /// Get total earnings
  double getTotalEarnings() {
    return CalculationService.calculateTotalEarnings(transactions: _transactions);
  }

  /// Get total expenses
  double getTotalExpenses() {
    return CalculationService.calculateTotalExpenses(transactions: _transactions);
  }

  /// Get dashboard aggregation
  DashboardAggregation getDashboardStats() {
    return CalculationService.aggregateDashboardStats(transactions: _transactions);
  }

  // ==================== CALCULATION HELPERS ====================

  /// Calculate ticket profit (Selling - Cost)
  double calculateTicketProfit(Ticket ticket) {
    return CalculationService.calculateProfit(
      sellingPrice: ticket.paid,
      costPrice: ticket.price,
    );
  }

  /// Calculate ticket pending
  double calculateTicketPending(Ticket ticket) {
    return CalculationService.calculatePending(
      sellingPrice: ticket.price,
      amountPaid: ticket.paid,
    );
  }

  /// Get cancellation breakdown
  CancellationBreakdown getCancellationBreakdown({
    required Ticket ticket,
    required double refundToCustomer,
    required double refundFromIRCTC,
    double? customCancellationFee,
  }) {
    return CalculationService.calculateCancellationBreakdown(
      ticket: ticket,
      refundToCustomer: refundToCustomer,
      refundFromIRCTC: refundFromIRCTC,
      customCancellationFee: customCancellationFee,
    );
  }

  // ==================== SEARCH & FILTER ====================

  /// Search transactions
  List<UnifiedTransaction> search(String query) {
    if (query.isEmpty) return getAll();

    final lowerQuery = query.toLowerCase();
    return _transactions.where((t) {
      if (t.customerName?.toLowerCase().contains(lowerQuery) ?? false) {
        return true;
      }
      if (t.notes?.toLowerCase().contains(lowerQuery) ?? false) {
        return true;
      }
      if (t.relatedTicketId?.toLowerCase().contains(lowerQuery) ?? false) {
        return true;
      }
      return false;
    }).toList();
  }

  /// Filter transactions
  List<UnifiedTransaction> filter({
    UnifiedTransactionType? type,
    TransactionCategory? category,
    DateTime? startDate,
    DateTime? endDate,
    String? customerId,
    String? ticketId,
  }) {
    return _transactions.where((t) {
      if (type != null && t.type != type) return false;
      if (category != null && t.category != category) return false;
      if (startDate != null && t.date.isBefore(startDate)) return false;
      if (endDate != null && t.date.isAfter(endDate)) return false;
      if (customerId != null && t.customerId != customerId) return false;
      if (ticketId != null && t.relatedTicketId != ticketId) return false;
      return true;
    }).toList();
  }
}

/// Global instance
final transactionService = TransactionService();