import 'package:flutter/foundation.dart';
import '../models/models.dart';
import '../services/services.dart';
import '../services/khata_service.dart';
import '../services/analytics_service.dart';
import '../services/financial_engine_controller.dart';

/// Main app provider for state management
/// Handles all CRUD operations and manages application state
class AppProvider with ChangeNotifier {
  final DatabaseService _db = DatabaseService();
  final NotificationService _notifications = NotificationService();
  final KhataService _khata = KhataService();
  final AnalyticsService _analyticsService = AnalyticsService.instance;

  // Central Brain for financial calculations
  final FinancialEngineController financialEngine = FinancialEngineController();

  // Loading state
  bool _isLoading = false;
  bool get isLoading => _isLoading;

  // Data lists
  List<Customer> _customers = [];
  List<Ticket> _tickets = [];
  List<BookingId> _bookingIds = [];
  List<Payment> _payments = [];
  List<WalletTransaction> _walletTransactions = []; // Wallet transactions list
  AppSettings _settings = AppSettings();

  // Dashboard stats
  int _todaysBookings = 0;
  int _upcomingTrains = 0;
  int _pendingPayments = 0;
  int _pendingRefunds = 0;
  double _dailyEarnings = 0;
  double _monthlyEarnings = 0;

  // Accounting stats
  List<AppTransaction> _transactions = [];
  double _totalIncome = 0;
  double _totalExpense = 0; // Total ticket cost
  double _totalRefunds = 0;
  double _netProfit = 0;
  double _todayIncome = 0;
  double _todayProfit = 0;
  double _monthIncome = 0;
  double _monthProfit = 0;
  double _totalPendingAmount = 0;

  // Filter/search state
  String _searchQuery = '';
  TicketStatus? _statusFilter;
  TicketFilter? _ticketFilter; // New TicketService filter for search UI
  DateTime? _startDate;
  DateTime? _endDate;
  String? _bookingIdFilter;

  // Getters
  List<Customer> get customers => _customers;
  List<Ticket> get tickets => _tickets;
  List<BookingId> get bookingIds => _bookingIds;
  List<Payment> get payments => _payments;
  List<WalletTransaction> get walletTransactions => _walletTransactions;
  AppSettings get settings => _settings;

  // Setters for cloud sync
  void setWalletTransactions(List<WalletTransaction> list) {
    _walletTransactions = list;
    notifyListeners();
  }

  void prependWalletTransaction(WalletTransaction tx) {
    _walletTransactions.insert(0, tx);
    notifyListeners();
  }

  void setCustomers(List<Customer> list) {
    _customers = list;
    notifyListeners();
  }

  void setTickets(List<Ticket> list) {
    _tickets = list;
    notifyListeners();
  }

  void setBookingIds(List<BookingId> list) {
    _bookingIds = list;
    notifyListeners();
  }

  void removeBookingId(String id) {
    _bookingIds.removeWhere((b) => b.id == id);
    notifyListeners();
  }

  void syncTicketToMemory(Ticket ticket) {
    final idx = _tickets.indexWhere((t) => t.id == ticket.id);
    if (idx >= 0) {
      _tickets[idx] = ticket;
    } else {
      _tickets.insert(0, ticket);
    }
    notifyListeners();
  }

  void removeTicketFromMemory(String id) {
    _tickets.removeWhere((t) => t.id == id);
    notifyListeners();
  }

  void syncCustomerToMemory(Customer customer) {
    final idx = _customers.indexWhere((c) => c.id == customer.id);
    if (idx >= 0) {
      _customers[idx] = customer;
    } else {
      _customers.insert(0, customer);
    }
    notifyListeners();
  }

  void removeCustomerFromMemory(String id) {
    _customers.removeWhere((c) => c.id == id);
    notifyListeners();
  }

  void syncWalletTransactionToMemory(WalletTransaction tx) {
    final idx = _walletTransactions.indexWhere((w) => w.id == tx.id);
    if (idx >= 0) {
      _walletTransactions[idx] = tx;
    } else {
      _walletTransactions.insert(0, tx);
    }
    notifyListeners();
  }

  void removeWalletTransactionFromMemory(String id) {
    _walletTransactions.removeWhere((w) => w.id == id);
    notifyListeners();
  }

  void syncBookingIdToMemory(BookingId bookingId) {
    final idx = _bookingIds.indexWhere((b) => b.id == bookingId.id);
    if (idx >= 0) {
      _bookingIds[idx] = bookingId;
    } else {
      _bookingIds.insert(0, bookingId);
    }
    notifyListeners();
  }

  int get todaysBookings => _todaysBookings;
  int get upcomingTrains => _upcomingTrains;
  int get pendingPayments => _pendingPayments;
  int get pendingRefunds => _pendingRefunds;
  double get dailyEarnings => _dailyEarnings;
  double get monthlyEarnings => _monthlyEarnings;

  // Accounting getters
  List<AppTransaction> get transactions => _transactions;
  double get totalIncome => _totalIncome;
  double get totalExpense => _totalExpense;
  double get totalRefunds => _totalRefunds;
  double get netProfit => _netProfit;
  double get todayIncome => _todayIncome;
  double get todayProfit => _todayProfit;
  double get monthIncome => _monthIncome;
  double get monthProfit => _monthProfit;
  double get totalPendingAmount => _totalPendingAmount;

  /// Get dynamic dashboard stats using TicketService (excludes cancelled tickets)
  DashboardStats get dashboardStats =>
      TicketService.getDashboardStats(_tickets);

  /// Get total earnings (sum of paidAmount, excluding cancelled)
  double get totalEarnings => dashboardStats.totalEarnings;

  /// Get total pending (excluding cancelled)
  double get totalPending => dashboardStats.totalPending;

  /// Get total profit (excluding cancelled)
  double get totalProfit => dashboardStats.totalProfit;

  /// Get weekly earnings
  double get weeklyEarnings => TicketService.getWeeklyEarnings(_tickets);

  // ==================== ANALYTICS STATE ====================

  AnalyticsOutput? _cachedAnalytics;
  bool _isCalculatingAnalytics = false;
  DateTime? _lastAnalyticsCalc;

  bool get isCalculatingAnalytics => _isCalculatingAnalytics;
  AnalyticsOutput? get cachedAnalytics => _cachedAnalytics;

  /// Get analytics data with background calculation
  Future<AnalyticsOutput> getAnalyticsData({
    bool forceRefresh = false,
    DateTime? customStartDate,
    DateTime? customEndDate,
  }) async {
    final now = DateTime.now();
    final startDate = customStartDate ?? now.subtract(const Duration(days: 30));
    final endDate = customEndDate ?? now;

    // Check if we need to recalculate
    final needsRecalculation =
        _cachedAnalytics == null ||
        forceRefresh ||
        _lastAnalyticsCalc == null ||
        now.difference(_lastAnalyticsCalc!).inSeconds > 30;

    if (!needsRecalculation && !forceRefresh) {
      return _cachedAnalytics!;
    }

    // Prevent multiple simultaneous calculations
    if (_isCalculatingAnalytics && _cachedAnalytics != null) {
      return _cachedAnalytics!;
    }

    _isCalculatingAnalytics = true;
    notifyListeners();

    try {
      final result = await _analyticsService.calculateAnalytics(
        tickets: _tickets,
        payments: _payments,
        customers: _customers,
        startDate: startDate,
        endDate: endDate,
        forceRefresh: forceRefresh,
      );

      _cachedAnalytics = result;
      _lastAnalyticsCalc = DateTime.now();

      return result;
    } catch (e) {
      debugPrint('Error calculating analytics: $e');
      return AnalyticsOutput.error(e.toString());
    } finally {
      _isCalculatingAnalytics = false;
      notifyListeners();
    }
  }

  /// Clear analytics cache (call when data changes)
  void clearAnalyticsCache() {
    _analyticsService.clearCache();
    _cachedAnalytics = null;
    _lastAnalyticsCalc = null;
  }

  /// Old analytics data getter (for backward compatibility)
  AnalyticsData get analyticsData => AnalyticsData(
    totalTickets: dashboardStats.totalTickets,
    completedTickets: dashboardStats.completedTickets,
    pendingTickets: dashboardStats.pendingTickets,
    cancelledTickets: dashboardStats.cancelledTickets,
    weeklyEarnings: weeklyEarnings,
  );

  /// Get customers with pending payments
  List<Customer> get customersWithPending =>
      _customers.where((c) => c.totalPending > 0).toList()
        ..sort((a, b) => b.totalPending.compareTo(a.totalPending));

  /// Get total pending from customers
  double get totalCustomerPending =>
      _customers.fold(0.0, (sum, c) => sum + c.totalPending);

  String get searchQuery => _searchQuery;
  TicketStatus? get statusFilter => _statusFilter;
  TicketFilter? get ticketFilter => _ticketFilter;
  DateTime? get startDate => _startDate;
  DateTime? get endDate => _endDate;
  String? get bookingIdFilter => _bookingIdFilter;

  /// Initialize app and load all data
  Future<void> initialize() async {
    _setLoading(true);
    try {
      await _notifications.initialize();
      await loadSettings();
      // Load stations for autocomplete
      await StationService.instance.loadStations();
      await loadAllData();
      await _syncFinancialEngine(); // Sync FinancialEngine with existing data
      await _fixNegativePending();
      await refreshDashboardStats();
      await loadAccountingData();
    } catch (e) {
      debugPrint('Error initializing app: $e');
    } finally {
      _setLoading(false);
    }
  }

  /// Fix customers with negative pending values
  Future<void> _fixNegativePending() async {
    bool hasChanges = false;
    for (var customer in _customers) {
      if (customer.totalPending < 0) {
        // Convert negative pending to profit
        final profit = customer.totalPending.abs();
        final fixedCustomer = customer.copyWith(
          totalPending: 0,
          totalProfit: customer.totalProfit + profit,
        );
        await _db.updateCustomer(fixedCustomer);

        // Update local list
        final index = _customers.indexWhere((c) => c.id == customer.id);
        if (index != -1) {
          _customers[index] = fixedCustomer;
        }
        hasChanges = true;
      }
    }
    if (hasChanges) {
      notifyListeners();
    }
  }

  /// Sync FinancialEngine with existing ticket data on app startup
  Future<void> _syncFinancialEngine() async {
    financialEngine.reset();

    for (final ticket in _tickets) {
      if (ticket.status == TicketStatus.cancelled) continue;

      financialEngine.addTicket(
        ticketId: ticket.id,
        costPrice: ticket.costPrice,
        sellingPrice: ticket.sellingPrice,
        initialPaid: ticket.paid,
      );

      if (ticket.paid > 0) {
        financialEngine.receivePayment(
          ticketId: ticket.id,
          amountReceived: ticket.paid,
          costPrice: ticket.costPrice,
        );
      }
    }

    debugPrint('🔄 FinancialEngine synced with ${_tickets.length} tickets');
  }

  // ==================== STATE MANAGEMENT SAFETY ====================

  /// Set loading state with mounted check
  void _setLoading(bool value) {
    if (_isLoading != value) {
      _isLoading = value;
      notifyListeners();
    }
  }

  /// Load all data from database
  Future<void> loadAllData() async {
    await Future.wait([
      loadCustomers(),
      loadTickets(),
      loadBookingIds(),
      loadPayments(),
      loadWalletTransactions(), // Load wallet transactions on startup
    ]);
  }

  // ==================== ACCOUNTING OPERATIONS ====================

  /// Load all accounting data
  Future<void> loadAccountingData() async {
    // Load all transactions
    _transactions = await _db.getAllTransactions();

    // Get accounting summary
    final summary = await _db.getAccountingSummary();
    _totalIncome = summary['totalIncome'] ?? 0;
    _totalExpense = summary['totalTicketCost'] ?? 0;
    _totalRefunds = summary['totalRefunds'] ?? 0;
    _netProfit = summary['netProfit'] ?? 0;

    // Get today's summary
    final todaySummary = await _db.getTodaysAccountingSummary();
    _todayIncome = todaySummary['todayIncome'] ?? 0;
    _todayProfit = todaySummary['todayProfit'] ?? 0;

    // Get current month summary
    final now = DateTime.now();
    final monthSummary = await _db.getMonthlyAccountingSummary(
      now.year,
      now.month,
    );
    _monthIncome = monthSummary['monthIncome'] ?? 0;
    _monthProfit = monthSummary['monthProfit'] ?? 0;

    // Calculate total pending from customers
    _totalPendingAmount = _customers.fold(
      0.0,
      (sum, c) => sum + c.totalPending,
    );

    notifyListeners();
  }

  /// Load transactions for a specific customer
  Future<List<AppTransaction>> getCustomerTransactions(
    String customerId,
  ) async {
    return await _db.getTransactionsByCustomerId(customerId);
  }

  /// Get ledger entries for a specific customer
  Future<List<LedgerEntry>> getLedgerEntriesByCustomerId(
    String customerId,
  ) async {
    final entries = await _db.getLedgerEntriesByCustomerId(customerId);
    entries.sort((a, b) => b.date.compareTo(a.date));
    return entries;
  }

  /// Add a transaction
  Future<void> addTransaction(AppTransaction transaction) async {
    await _db.insertTransaction(transaction);
    _transactions.insert(0, transaction);
    await loadAccountingData();
    notifyListeners();
  }

  /// Create ticket transaction and update customer
  Future<void> createTicketTransaction({
    required Ticket ticket,
    required double profit,
  }) async {
    // Create ticket transaction (expense - agent pays for ticket)
    final ticketTransaction = AppTransaction(
      type: TransactionType.ticket,
      amount: ticket.totalAmount,
      date: ticket.createdAt,
      customerId: ticket.customerId,
      customerName: ticket.customerName,
      ticketId: ticket.id,
      note: 'Ticket booking - ${ticket.pnrNumber}',
    );

    await addTransaction(ticketTransaction);

    // Update customer ticket amount and profit
    final customer = getCustomerById(ticket.customerId);
    if (customer != null) {
      final updatedCustomer = customer.copyWith(
        totalTicketAmount: customer.totalTicketAmount + ticket.totalAmount,
        totalProfit: customer.totalProfit + profit,
        totalPending: customer.totalPending + ticket.remainingAmount,
      );
      await updateCustomer(updatedCustomer);
    }
  }

  /// Create payment transaction and update customer
  Future<void> createPaymentTransaction({
    required String customerId,
    required double amount,
    String? note,
  }) async {
    final customer = getCustomerById(customerId);

    // Create payment transaction (income)
    final paymentTransaction = AppTransaction(
      type: TransactionType.payment,
      amount: amount,
      date: DateTime.now(),
      customerId: customerId,
      customerName: customer?.name,
      note: note ?? 'Payment received',
    );

    await addTransaction(paymentTransaction);

    // Update customer paid amount using AccountingService
    if (customer != null) {
      final newPaid = customer.totalPaid + amount;
      final financials = AccountingService.calculateFinancials(
        customer.totalTicketAmount,
        newPaid,
      );
      final updatedCustomer = customer.copyWith(
        totalPaid: newPaid,
        totalPending: financials['pending']!,
        totalProfit: customer.totalProfit + financials['profit']!,
      );
      await updateCustomer(updatedCustomer);
    }
  }

  /// Create refund transaction and update customer
  Future<void> createRefundTransaction({
    required String customerId,
    required double amount,
    required String ticketId,
    String? note,
  }) async {
    final customer = getCustomerById(customerId);

    // Create refund transaction (expense)
    final refundTransaction = AppTransaction(
      type: TransactionType.refund,
      amount: amount,
      date: DateTime.now(),
      customerId: customerId,
      customerName: customer?.name,
      ticketId: ticketId,
      note: note ?? 'Refund given',
    );

    await addTransaction(refundTransaction);

    // Update customer refund amount
    if (customer != null) {
      final updatedCustomer = customer.copyWith(
        totalRefund: customer.totalRefund + amount,
        totalPending: customer.totalPending + amount,
      );
      await updateCustomer(updatedCustomer);
    }
  }

  // ==================== CUSTOMER OPERATIONS ====================

  /// Load all customers
  Future<void> loadCustomers() async {
    _customers = await _db.getAllCustomers();
    notifyListeners();
  }

  /// Add new customer
  Future<void> addCustomer(Customer customer) async {
    await _db.insertCustomer(customer);
    _customers.add(customer);
    _customers.sort((a, b) => a.name.compareTo(b.name));
    notifyListeners();
  }

  /// Update customer
  Future<void> updateCustomer(Customer customer) async {
    await _db.updateCustomer(customer);
    final index = _customers.indexWhere((c) => c.id == customer.id);
    if (index != -1) {
      _customers[index] = customer;
      notifyListeners();
    }
  }

  /// Delete customer
  Future<void> deleteCustomer(String id) async {
    await _db.deleteCustomer(id);
    _customers.removeWhere((c) => c.id == id);
    notifyListeners();
  }

  /// Search customers
  Future<void> searchCustomers(String query) async {
    if (query.isEmpty) {
      await loadCustomers();
    } else {
      _customers = await _db.searchCustomers(query);
      notifyListeners();
    }
  }

  /// Get customer by ID
  Customer? getCustomerById(String id) {
    try {
      return _customers.firstWhere((c) => c.id == id);
    } catch (e) {
      return null;
    }
  }

  // ==================== TICKET OPERATIONS ====================

  /// Load all tickets
  Future<void> loadTickets() async {
    _tickets = await _db.getAllTickets();
    notifyListeners();
  }

  /// Add new ticket
  Future<void> addTicket(Ticket ticket) async {
    await _db.insertTicket(ticket);
    _tickets.insert(0, ticket);

    // Sync with FinancialEngine (Central Brain)
    // sellingPrice = what customer SHOULD pay (ticket price)
    // If customer paid at booking time, use that as sellingPrice too
    final double sellingPrice = ticket.price > 0 ? ticket.price : ticket.paid;

    financialEngine.addTicket(
      ticketId: ticket.id,
      costPrice: ticket.price,
      sellingPrice: sellingPrice,
      initialPaid: ticket.paid,
    );

    // If customer already paid something at ticket creation, receive that payment
    if (ticket.paid > 0) {
      financialEngine.receivePayment(
        ticketId: ticket.id,
        amountReceived: ticket.paid,
        costPrice: ticket.price,
      );
    }

    // Update customer stats
    await _updateCustomerStats(ticket.customerId);

    // Refresh accounting data to update totals
    await loadAccountingData();

    // Schedule notifications
    await _scheduleTicketNotifications(ticket);

    notifyListeners();
  }

  /// Update ticket
  Future<void> updateTicket(Ticket ticket) async {
    await _db.updateTicket(ticket);
    final index = _tickets.indexWhere((t) => t.id == ticket.id);
    if (index != -1) {
      _tickets[index] = ticket;
      await _updateCustomerStats(ticket.customerId);

      // Refresh accounting data after ticket update
      await loadAccountingData();

      notifyListeners();
    }
  }

  /// Delete ticket
  Future<void> deleteTicket(String id) async {
    final ticket = _tickets.firstWhere((t) => t.id == id);
    await _db.deleteTicket(id);
    await _db.deleteRemindersByTicketId(id);
    await _notifications.cancelTicketNotifications(id);
    _tickets.removeWhere((t) => t.id == id);
    await _updateCustomerStats(ticket.customerId);
    notifyListeners();
  }

  /// Search tickets
  Future<void> searchTickets(String query) async {
    _searchQuery = query;
    if (query.isEmpty) {
      await loadTickets();
    } else {
      _tickets = await _db.searchTickets(query);
      notifyListeners();
    }
  }

  /// Filter tickets
  Future<void> filterTickets({
    DateTime? startDate,
    DateTime? endDate,
    String? bookingId,
    TicketStatus? status,
    bool? isPaid,
  }) async {
    _startDate = startDate;
    _endDate = endDate;
    _bookingIdFilter = bookingId;
    _statusFilter = status;

    _tickets = await _db.filterTickets(
      startDate: startDate,
      endDate: endDate,
      bookingId: bookingId,
      status: status,
      isPaid: isPaid,
    );
    notifyListeners();
  }

  /// Search and filter tickets using TicketService
  /// This provides in-memory filtering without database queries
  void searchAndFilterTickets({
    String? searchQuery,
    TicketFilter? statusFilter,
  }) {
    // Get all tickets from database
    // Update search query and filter
    _searchQuery = searchQuery ?? '';
    _ticketFilter = statusFilter;

    // Note: This keeps filtered tickets in memory
    // For database-backed filtering, use filterTickets() method
    notifyListeners();
  }

  /// Clear all search and filters
  void clearSearchAndFilters() {
    _searchQuery = '';
    _ticketFilter = null;
    _statusFilter = null;
    _startDate = null;
    _endDate = null;
    _bookingIdFilter = null;
    loadTickets();
  }

  /// Get filtered tickets based on current filters
  List<Ticket> get filteredTickets {
    return TicketService.searchAndFilter(
      tickets: _tickets,
      searchQuery: _searchQuery.isEmpty ? null : _searchQuery,
      statusFilter: _ticketFilter,
    );
  }

  /// Clear filters
  Future<void> clearFilters() async {
    _searchQuery = '';
    _startDate = null;
    _endDate = null;
    _bookingIdFilter = null;
    _statusFilter = null;
    await loadTickets();
  }

  /// Get ticket by ID
  Ticket? getTicketById(String id) {
    try {
      return _tickets.firstWhere((t) => t.id == id);
    } catch (e) {
      return null;
    }
  }

  /// Get tickets by customer ID
  List<Ticket> getTicketsByCustomerId(String customerId) {
    return _tickets.where((t) => t.customerId == customerId).toList();
  }

  /// Cancel ticket
  /// Updates ticket status and recalculates customer financials
  /// Uses TicketService for consistent calculation logic
  Future<void> cancelTicket(String id, double refundAmount) async {
    final index = _tickets.indexWhere((t) => t.id == id);
    if (index != -1) {
      final ticket = _tickets[index];

      final cancelledTicket = TicketService.cancelTicket(
        ticket: ticket,
        refundToCustomer: refundAmount,
        refundFromIRCTC: refundAmount,
      );

      await updateTicket(cancelledTicket);

      await _notifications.scheduleRefundReminder(ticket: cancelledTicket);

      if (refundAmount > 0) {
        final ledgerEntry = LedgerEntry(
          customerId: ticket.customerId,
          ticketId: ticket.id,
          amount: refundAmount,
          type: LedgerType.debit,
          date: DateTime.now(),
          description: 'Refund for cancelled ticket ${ticket.pnrNumber}',
        );
        await _db.insertLedgerEntry(ledgerEntry);
      }

      await _updateCustomerStats(cancelledTicket.customerId);

      financialEngine.removeTicket(
        ticketId: ticket.id,
        refundAmount: refundAmount,
      );

      await refreshDashboardStats();

      await loadAccountingData();

      notifyListeners();
    }
  }

  /// Mark ticket as completed
  Future<void> completeTicket(String id) async {
    final index = _tickets.indexWhere((t) => t.id == id);
    if (index != -1) {
      final ticket = _tickets[index].copyWith(status: TicketStatus.completed);
      await updateTicket(ticket);
      await _notifications.cancelTicketNotifications(id);
    }
  }

  /// Auto complete past tickets
  Future<void> autoCompleteTickets() async {
    if (!_settings.autoMarkCompleted) return;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    for (var ticket in _tickets) {
      if (ticket.status == TicketStatus.booked) {
        final travelDate = DateTime(
          ticket.travelDate.year,
          ticket.travelDate.month,
          ticket.travelDate.day,
        );

        if (travelDate.isBefore(today)) {
          await completeTicket(ticket.id);
        }
      }
    }
  }

  // ==================== PAYMENT OPERATIONS ====================

  /// Load all payments
  Future<void> loadPayments() async {
    _payments = await _db.getAllPayments();
    notifyListeners();
  }

  /// Add payment
  Future<void> addPayment(Payment payment) async {
    // Validate payment amount to prevent negative values
    final validation = TicketService.validatePayment(payment.amount);
    if (!validation.isValid) {
      debugPrint('Error: ${validation.error}');
      return;
    }

    await _db.insertPayment(payment);
    _payments.insert(0, payment);

    // CRITICAL FIX: Recalculate ticket's paid amount from ALL payments for this ticket
    // This ensures accurate values even if there were missed updates
    final ticketIndex = _tickets.indexWhere((t) => t.id == payment.ticketId);
    if (ticketIndex != -1) {
      final ticket = _tickets[ticketIndex];

      // Sum ALL payments for this ticket from _payments collection
      final allTicketPayments = _payments.where(
        (p) => p.ticketId == payment.ticketId,
      );
      double totalPaidFromPayments = 0;
      for (final p in allTicketPayments) {
        if (p.paymentType == PaymentType.payment) {
          totalPaidFromPayments += p.amount;
        } else if (p.paymentType == PaymentType.refund) {
          totalPaidFromPayments -= p.amount;
        }
      }
      totalPaidFromPayments = totalPaidFromPayments.clamp(0, double.infinity);

      // Update ticket with calculated paid amount (amountPaid property)
      // Apply auto-markup logic: if amountPaid > costPrice, update sellingPrice
      double newSellingPrice = ticket.sellingPrice;
      if (totalPaidFromPayments > ticket.costPrice &&
          totalPaidFromPayments > ticket.sellingPrice) {
        newSellingPrice = totalPaidFromPayments;
      }

      final updatedTicket = ticket.copyWith(
        amountPaid: totalPaidFromPayments,
        customerPaid: totalPaidFromPayments,
        paidAmount: totalPaidFromPayments,
        sellingPrice: newSellingPrice,
      );
      await updateTicket(updatedTicket);

      // Sync with FinancialEngine (Central Brain)
      // Use updateTicketPayment which takes TOTAL received, not delta
      // Use the original costPrice for correct profit calculation
      financialEngine.updateTicketPayment(
        ticketId: payment.ticketId,
        totalReceived: totalPaidFromPayments,
        costPrice: ticket.costPrice,
      );

      // Create LedgerEntry for payment tracking (Firestore-ready)
      // This creates a CREDIT entry when payment is received
      final ledgerEntry = LedgerEntry(
        customerId: ticket.customerId,
        ticketId: ticket.id,
        amount: payment.amount,
        type: LedgerType.credit,
        date: DateTime.now(),
        description: 'Payment received for ticket ${ticket.pnrNumber}',
      );
      await _db.insertLedgerEntry(ledgerEntry);
    }

    // Update customer stats
    final ticket = _tickets.firstWhere((t) => t.id == payment.ticketId);
    await _updateCustomerStats(ticket.customerId);

    // Refresh dashboard stats to update UI immediately
    await refreshDashboardStats();

    notifyListeners();
  }

  /// Get payments by ticket ID
  List<Payment> getPaymentsByTicketId(String ticketId) {
    return _payments.where((p) => p.ticketId == ticketId).toList();
  }

  /// Add ledger entry
  Future<void> addLedgerEntry(LedgerEntry entry) async {
    await _db.insertLedgerEntry(entry);
    notifyListeners();
  }

  /// Delete payment
  Future<void> deletePayment(String id) async {
    final payment = _payments.firstWhere((p) => p.id == id);
    await _db.deletePayment(id);
    _payments.removeWhere((p) => p.id == id);

    // CRITICAL FIX: Recalculate ticket's paid amount from ALL remaining payments
    final ticketIndex = _tickets.indexWhere((t) => t.id == payment.ticketId);
    if (ticketIndex != -1) {
      final ticket = _tickets[ticketIndex];

      // Sum ALL remaining payments for this ticket
      final allTicketPayments = _payments.where(
        (p) => p.ticketId == payment.ticketId,
      );
      double totalPaidFromPayments = 0;
      for (final p in allTicketPayments) {
        if (p.paymentType == PaymentType.payment) {
          totalPaidFromPayments += p.amount;
        } else if (p.paymentType == PaymentType.refund) {
          totalPaidFromPayments -= p.amount;
        }
      }
      totalPaidFromPayments = totalPaidFromPayments.clamp(0, double.infinity);

      final updatedTicket = ticket.copyWith(
        paidAmount: totalPaidFromPayments,
        customerPaid: totalPaidFromPayments,
      );
      await updateTicket(updatedTicket);
    }

    // Re-sync customer using KhataService to ensure accuracy
    final ticket = _tickets.firstWhere((t) => t.id == payment.ticketId);
    await _khata.syncCustomerFinancials(ticket.customerId);
    await loadAllData(); // Refresh seamlessly

    notifyListeners();
  }

  /// Update a payment in memory (for real-time sync from cloud)
  Future<void> updatePayment(Payment payment) async {
    final index = _payments.indexWhere((p) => p.id == payment.id);
    if (index != -1) {
      _payments[index] = payment;
    } else {
      _payments.insert(0, payment);
    }
    notifyListeners();
  }

  /// Remove a payment from memory (for real-time sync from cloud)
  Future<void> removePayment(String id) async {
    _payments.removeWhere((p) => p.id == id);
    notifyListeners();
  }

  // ==================== KHATA LEDGER OPERATIONS ====================

  /// Process a global Khata payment where water-fall allocation spans multiple tickets.
  Future<void> processKhataPayment({
    required String customerId,
    required double amount,
    required PaymentMethod method,
    String? notes,
  }) async {
    _setLoading(true);
    try {
      // 1. Process payment logic natively via Khata service
      final resultingPayments = await _khata.allocatePayment(
        customerId: customerId,
        paymentAmount: amount,
        method: method,
        notes: notes,
      );

      // 2. Sync each payment with FinancialEngine and update tickets in Hive
      for (final payment in resultingPayments) {
        final ticketIndex = _tickets.indexWhere(
          (t) => t.id == payment.ticketId,
        );
        if (ticketIndex != -1) {
          final ticket = _tickets[ticketIndex];
          // Calculate total received for this ticket
          final allPayments = _payments.where(
            (p) => p.ticketId == payment.ticketId,
          );
          double totalReceived = 0;
          for (final p in allPayments) {
            if (p.paymentType == PaymentType.payment) {
              totalReceived += p.amount;
            } else if (p.paymentType == PaymentType.refund) {
              totalReceived -= p.amount;
            }
          }
          totalReceived = totalReceived.clamp(0, double.infinity);

          // Apply auto-markup logic: if amountPaid > costPrice, update sellingPrice
          double newSellingPrice = ticket.sellingPrice;
          if (totalReceived > ticket.costPrice &&
              totalReceived > ticket.sellingPrice) {
            newSellingPrice = totalReceived;
          }

          // Update ticket in Hive with new amountPaid and sellingPrice
          final updatedTicket = ticket.copyWith(
            amountPaid: totalReceived,
            customerPaid: totalReceived,
            paidAmount: totalReceived,
            sellingPrice: newSellingPrice,
          );
          await updateTicket(updatedTicket);

          // Sync with FinancialEngine using updateTicketPayment (takes total)
          // Use original costPrice to preserve IRCTC base price
          financialEngine.updateTicketPayment(
            ticketId: payment.ticketId,
            totalReceived: totalReceived,
            costPrice: ticket.costPrice,
          );
        }
      }

      // 3. Refresh local state seamlessly
      await loadAllData();
      await refreshDashboardStats();
      await loadAccountingData();

      // 4. CRITICAL: Sync updated customer to Firestore
      // Get the updated customer from memory and force cloud sync
      final updatedCustomer = _customers.firstWhere(
        (c) => c.id == customerId,
        orElse: () => throw Exception('Customer not found'),
      );
      debugPrint('💾 SYNCING CUSTOMER TO CLOUD: ${updatedCustomer.id}');
      await _db.insertCustomer(updatedCustomer, syncToCloud: true);
      debugPrint('✅ CUSTOMER SYNCED TO CLOUD: ${updatedCustomer.id}');

      if (resultingPayments.isNotEmpty) {
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error processing Khata Payment: $e');
    } finally {
      _setLoading(false);
    }
  }

  // ==================== BOOKING ID OPERATIONS ====================

  /// Load all booking IDs
  Future<void> loadBookingIds() async {
    debugPrint('Provider: Loading booking IDs from database...');
    _bookingIds = await _db.getAllBookingIds();
    debugPrint(
      'Provider: Loaded ${_bookingIds.length} booking IDs into memory',
    );
    for (var i = 0; i < _bookingIds.length; i++) {
      debugPrint(
        'Provider: Booking ID[$i]: ${_bookingIds[i].name}, Balance: ${_bookingIds[i].balance}',
      );
    }
    notifyListeners();
  }

  /// Add booking ID
  Future<void> addBookingId(BookingId bookingId) async {
    try {
      debugPrint('Provider: addBookingId called for ${bookingId.name}');

      // CRITICAL FIX: Don't add initial balance via transaction since balance is already set
      // The transaction will be shown in history but we skip redundant balance update
      // This prevents the bug where entering 5000 adds 10000

      // Save booking ID with its initial balance directly
      await _db.insertBookingId(bookingId);

      // Add to local list immediately for UI
      _bookingIds.add(bookingId);
      _bookingIds.sort((a, b) => a.name.compareTo(b.name));
      notifyListeners();
      debugPrint(
        'Provider: Booking ID added to local list with balance ${bookingId.balance}',
      );

      // NOTE: We intentionally DON'T create initial balance transaction here
      // because the balance is already correct in the bookingId object.
      // Transactions will be created when actual wallet operations occur.
      // This prevents duplicate balance addition (5000 -> 10000 bug)

      debugPrint('Provider: addBookingId completed for ${bookingId.name}');
    } catch (e) {
      debugPrint('Provider: Error in addBookingId: $e');
      rethrow;
    }
  }

  /// Update booking ID
  Future<void> updateBookingId(BookingId bookingId) async {
    await _db.updateBookingId(bookingId);
    final index = _bookingIds.indexWhere((b) => b.id == bookingId.id);
    if (index != -1) {
      _bookingIds[index] = bookingId;
      notifyListeners();
    }
  }

  /// Delete booking ID
  Future<void> deleteBookingId(String id) async {
    await _db.deleteBookingId(id);
    _bookingIds.removeWhere((b) => b.id == id);
    notifyListeners();
  }

  /// Get active booking IDs
  List<BookingId> get activeBookingIds =>
      _bookingIds.where((b) => b.isActive).toList();

  // ==================== WALLET TRANSACTION OPERATIONS ====================

  /// Load all wallet transactions
  Future<void> loadWalletTransactions() async {
    debugPrint('Provider: Loading wallet transactions from database...');
    _walletTransactions = await _db.getAllWalletTransactions();
    debugPrint(
      'Provider: Loaded ${_walletTransactions.length} wallet transactions',
    );
    notifyListeners();
  }

  /// Load transactions for a specific booking ID
  /// Call this after wallet operations to refresh UI
  Future<void> loadTransactions(String bookingId) async {
    debugPrint('Provider: Loading transactions for booking ID: $bookingId');
    try {
      // Fetch transactions for this booking ID from database
      final transactions = await _db.getWalletTransactionsByBookingId(
        bookingId,
      );

      debugPrint(
        'Provider: Fetched ${transactions.length} transactions from DB',
      );
      for (var tx in transactions) {
        debugPrint(
          'Provider:   - TX: id=${tx.id}, type=${tx.type}, amount=${tx.amount}, bookingId=${tx.bookingId}',
        );
      }

      // Remove existing transactions for this booking ID
      _walletTransactions.removeWhere((t) => t.bookingId == bookingId);
      debugPrint(
        'Provider: Removed existing transactions for bookingId=$bookingId',
      );

      // Add new transactions (sorted by date, newest first)
      transactions.sort(
        (a, b) => b.transactionDate.compareTo(a.transactionDate),
      );
      _walletTransactions.addAll(transactions);

      debugPrint(
        'Provider: Added ${transactions.length} transactions, total in memory: ${_walletTransactions.length}',
      );
      notifyListeners();
    } catch (e, stackTrace) {
      debugPrint(
        'Provider: Error loading transactions for booking ID $bookingId: $e',
      );
      debugPrint('Provider: Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Reload all transactions (for screen init)
  Future<void> reloadAllTransactions() async {
    debugPrint('Provider: Reloading all wallet transactions...');
    await loadWalletTransactions();
  }

  /// Load transactions for a specific booking ID
  Future<List<WalletTransaction>> getWalletTransactionsByBookingId(
    String bookingId,
  ) async {
    return await _db.getWalletTransactionsByBookingId(bookingId);
  }

  /// Add a wallet transaction (synchronous - for immediate UI update)
  void addWalletTransactionLocal(WalletTransaction transaction) {
    debugPrint(
      'Provider: addWalletTransactionLocal called - adding directly to memory list',
    );
    debugPrint('Provider:   Transaction ID: ${transaction.id}');
    debugPrint('Provider:   bookingId: ${transaction.bookingId}');
    debugPrint('Provider:   type: ${transaction.type}');
    debugPrint('Provider:   amount: ${transaction.amount}');
    _walletTransactions.insert(
      0,
      transaction,
    ); // Add to beginning (newest first)
    debugPrint(
      'Provider: addWalletTransactionLocal success - total now: ${_walletTransactions.length}',
    );
    notifyListeners();
  }

  /// Add a wallet transaction (async - database insert with in-memory sync)
  Future<void> addWalletTransaction(WalletTransaction transaction) async {
    try {
      debugPrint('Provider: addWalletTransaction called');
      // Insert into database (optional backup - don't wait for result to update UI)
      await _db.insertWalletTransaction(transaction).catchError((e) {
        debugPrint('Provider: DB insert failed but continuing: $e');
        return null; // Continue even if DB fails
      });
      // Add to in-memory list immediately for UI (even if DB failed)
      addWalletTransactionLocal(transaction);
      debugPrint(
        'Provider: Wallet transaction added: ${transaction.type}, Amount: ${transaction.amount}',
      );
    } catch (e) {
      debugPrint('Provider: Error adding wallet transaction: $e');
      // Still add to memory even if there was an error
      addWalletTransactionLocal(transaction);
    }
  }

  /// Get recent wallet transactions (for display)
  List<WalletTransaction> getRecentWalletTransactions({int limit = 20}) {
    final sorted = List<WalletTransaction>.from(_walletTransactions)
      ..sort((a, b) => b.transactionDate.compareTo(a.transactionDate));
    return sorted.take(limit).toList();
  }

  /// Get transactions for a specific booking ID (sorted by newest)
  List<WalletTransaction> getWalletTransactionsForBookingId(String bookingId) {
    return _walletTransactions.where((t) => t.bookingId == bookingId).toList()
      ..sort((a, b) => b.transactionDate.compareTo(a.transactionDate));
  }

  /// Get transactions by ticket ID
  List<WalletTransaction> getWalletTransactionsByTicketId(String ticketId) {
    return _walletTransactions
        .where((t) => t.relatedTicketId == ticketId)
        .toList()
      ..sort((a, b) => b.transactionDate.compareTo(a.transactionDate));
  }

  // ==================== SETTINGS OPERATIONS ====================

  /// Load settings
  Future<void> loadSettings() async {
    _settings = await _db.getSettings();
    notifyListeners();
  }

  /// Update settings
  Future<void> updateSettings(AppSettings newSettings) async {
    await _db.updateSettings(newSettings);
    _settings = newSettings;
    notifyListeners();
  }

  // ==================== DASHBOARD STATS ====================

  /// Refresh dashboard stats
  Future<void> refreshDashboardStats() async {
    // Today's bookings
    final todaysTickets = await _db.getTodaysTickets();
    _todaysBookings = todaysTickets.length;

    // Upcoming trains
    final upcomingTickets = await _db.getUpcomingTickets();
    _upcomingTrains = upcomingTickets.length;

    // Pending payments
    final pendingPaymentsList = await _db.getPendingPaymentTickets();
    _pendingPayments = pendingPaymentsList.length;

    // Pending refunds
    final pendingRefundsList = await _db.getPendingRefundTickets();
    _pendingRefunds = pendingRefundsList.length;

    // Daily earnings
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));
    _dailyEarnings = await _db.getTotalEarnings(
      startDate: startOfDay,
      endDate: endOfDay,
    );

    // Monthly earnings
    final startOfMonth = DateTime(now.year, now.month, 1);
    final endOfMonth = DateTime(now.year, now.month + 1, 1);
    _monthlyEarnings = await _db.getTotalEarnings(
      startDate: startOfMonth,
      endDate: endOfMonth,
    );

    // Auto complete tickets
    await autoCompleteTickets();

    // Refresh accounting data
    await loadAccountingData();

    notifyListeners();
  }

  // ==================== HELPER METHODS ====================

  /// Update customer stats based on their tickets
  /// Includes both active and cancelled tickets for accurate financial calculations
  Future<void> _updateCustomerStats(String customerId) async {
    // Include all tickets in calculations
    final customerTickets = _tickets
        .where((t) => t.customerId == customerId)
        .toList();

    double totalPaid = 0;
    double totalPending = 0;
    double totalRefund = 0;
    double totalTicketAmount = 0;
    double totalProfit = 0;

    for (var ticket in customerTickets) {
      totalPaid += ticket.paidAmount;
      totalRefund += ticket.refundAmount;
      totalTicketAmount += ticket.totalAmount;

      if (ticket.status == TicketStatus.cancelled) {
        // For cancelled tickets:
        // - Profit = amount retained from refund (paidAmount - refundAmount)
        // - If refundGiven > paidAmount, it's a loss (handled separately)
        final amountRetained = ticket.paidAmount - ticket.refundAmount;
        if (amountRetained > 0) {
          totalProfit += amountRetained;
        }

        // For cancelled tickets, pending is reduced by the refund amount
        // since the customer received money back
        final pendingAfterRefund =
            ticket.totalAmount - (ticket.paidAmount - ticket.refundAmount);
        if (pendingAfterRefund > 0) {
          totalPending += pendingAfterRefund;
        }
      } else {
        // For active tickets (booked/completed):
        // Use AccountingService to calculate pending and profit correctly
        final financials = AccountingService.calculateFinancials(
          ticket.totalAmount,
          ticket.paidAmount,
        );
        totalPending += financials['pending']!;
        totalProfit += financials['profit']!;
      }
    }

    final customerIndex = _customers.indexWhere((c) => c.id == customerId);
    if (customerIndex != -1) {
      final updatedCustomer = _customers[customerIndex].copyWith(
        totalPaid: totalPaid,
        totalPending: totalPending.clamp(0, double.infinity),
        totalRefund: totalRefund,
        totalTicketAmount: totalTicketAmount,
        totalProfit: totalProfit,
      );
      await updateCustomer(updatedCustomer);
    }
  }

  /// Schedule notifications for a ticket
  Future<void> _scheduleTicketNotifications(Ticket ticket) async {
    if (!_settings.showNotifications) return;

    // Get reminder time from settings
    final reminderHours = int.tryParse(_settings.defaultReminderTime) ?? 6;
    ReminderTime reminderTime;

    switch (reminderHours) {
      case 1:
        reminderTime = ReminderTime.oneHour;
        break;
      case 24:
        reminderTime = ReminderTime.oneDay;
        break;
      default:
        reminderTime = ReminderTime.sixHours;
    }

    // Schedule train reminder
    await _notifications.scheduleTrainReminder(
      ticket: ticket,
      reminderTime: reminderTime,
    );

    // Schedule payment reminder
    if (ticket.hasPendingPayment) {
      await _notifications.schedulePaymentReminder(ticket: ticket);
    }
  }

  // ==================== BACKUP & RESTORE ====================

  /// Export data
  Future<String> exportData() async {
    return await _db.exportDataAsJson();
  }

  /// Import data
  Future<void> importData(String jsonString) async {
    await _db.importDataFromJson(jsonString);
    await loadAllData();
    await refreshDashboardStats();
  }

  // ==================== ANALYTICS ====================

  /// Get booking ID stats
  Future<Map<String, int>> getBookingIdStats() async {
    return await _db.getBookingIdStats();
  }

  /// Get daily earnings for chart
  Future<Map<String, double>> getDailyEarnings(int days) async {
    return await _db.getDailyEarnings(days);
  }

  /// Get total earnings for period
  Future<double> getTotalEarnings({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    return await _db.getTotalEarnings(startDate: startDate, endDate: endDate);
  }

  /// Get total tickets count for period
  Future<int> getTotalTicketsCount({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    return await _db.getTotalTicketsCount(
      startDate: startDate,
      endDate: endDate,
    );
  }
}
