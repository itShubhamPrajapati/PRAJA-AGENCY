import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/models.dart';
import 'accounting_service.dart';
import 'auth_service.dart';
import 'firestore_service.dart';

/// Database service mapped to Hive local NoSQL storage
/// Replaces SQLite implementation with offline-first Hive boxes.
class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  bool _isInitialized = false;

  Future<String> _getCurrentOwnerId() async {
    return await AuthService.getCurrentUserId();
  }

  Future<void> init() async {
    if (_isInitialized) return;

    await Hive.initFlutter();

    // Register all Adapters (check if not already registered)
    if (!Hive.isAdapterRegistered(0)) Hive.registerAdapter(CustomerAdapter());
    if (!Hive.isAdapterRegistered(1)) Hive.registerAdapter(TicketAdapter());
    if (!Hive.isAdapterRegistered(2))
      Hive.registerAdapter(TicketStatusAdapter());
    if (!Hive.isAdapterRegistered(3))
      Hive.registerAdapter(IrctcStatusAdapter());
    if (!Hive.isAdapterRegistered(4)) Hive.registerAdapter(TicketTypeAdapter());
    if (!Hive.isAdapterRegistered(5))
      Hive.registerAdapter(CancellationDataAdapter());
    if (!Hive.isAdapterRegistered(6)) Hive.registerAdapter(PaymentAdapter());
    if (!Hive.isAdapterRegistered(7))
      Hive.registerAdapter(PaymentMethodAdapter());
    if (!Hive.isAdapterRegistered(8))
      Hive.registerAdapter(PaymentTypeAdapter());
    if (!Hive.isAdapterRegistered(9)) Hive.registerAdapter(BookingIdAdapter());
    if (!Hive.isAdapterRegistered(10))
      Hive.registerAdapter(WalletTransactionAdapter());
    if (!Hive.isAdapterRegistered(11))
      Hive.registerAdapter(WalletTransactionTypeAdapter());
    if (!Hive.isAdapterRegistered(12))
      Hive.registerAdapter(TimelineEventAdapter());
    if (!Hive.isAdapterRegistered(13))
      Hive.registerAdapter(TimelineEventTypeAdapter());
    if (!Hive.isAdapterRegistered(14)) Hive.registerAdapter(PassengerAdapter());
    if (!Hive.isAdapterRegistered(15)) Hive.registerAdapter(GenderAdapter());
    if (!Hive.isAdapterRegistered(16))
      Hive.registerAdapter(AppTransactionAdapter());
    if (!Hive.isAdapterRegistered(17))
      Hive.registerAdapter(TransactionTypeAdapter());
    if (!Hive.isAdapterRegistered(18)) Hive.registerAdapter(ReminderAdapter());
    if (!Hive.isAdapterRegistered(19))
      Hive.registerAdapter(ReminderTypeAdapter());
    if (!Hive.isAdapterRegistered(20))
      Hive.registerAdapter(ReminderTimeAdapter());
    if (!Hive.isAdapterRegistered(21))
      Hive.registerAdapter(AppSettingsAdapter());
    if (!Hive.isAdapterRegistered(22))
      Hive.registerAdapter(AutoLockTimerAdapter());
    if (!Hive.isAdapterRegistered(23))
      Hive.registerAdapter(LedgerTypeAdapter());
    if (!Hive.isAdapterRegistered(24))
      Hive.registerAdapter(LedgerEntryAdapter());
    if (!Hive.isAdapterRegistered(30))
      Hive.registerAdapter(BackupFrequencyAdapter());
    if (!Hive.isAdapterRegistered(31)) Hive.registerAdapter(ThemeModeAdapter());
    if (!Hive.isAdapterRegistered(32))
      Hive.registerAdapter(AccentColorAdapter());
    if (!Hive.isAdapterRegistered(33)) Hive.registerAdapter(FontSizeAdapter());

    // Open all required boxes
    await Hive.openBox<Customer>('customers');
    await Hive.openBox<Ticket>('tickets');
    await Hive.openBox<Payment>('payments');
    await Hive.openBox<BookingId>('booking_ids');
    await Hive.openBox<WalletTransaction>('wallet_transactions');
    await Hive.openBox<Reminder>('reminders');
    await Hive.openBox<AppSettings>('settings');
    await Hive.openBox<AppTransaction>('transactions');
    await Hive.openBox<LedgerEntry>('ledger_entries');
    await Hive.openBox<Passenger>('passengers');

    // Create default settings if empty
    final settingsBox = Hive.box<AppSettings>('settings');
    if (settingsBox.isEmpty) {
      await settingsBox.put('default', AppSettings());
    }

    _isInitialized = true;
  }

  // Make sure it's initialized before usage
  Future<void> _ensureInitialized() async {
    if (!_isInitialized) {
      await init();
    }
  }

  // --- BOX ACCESSORS ---
  Box<Customer> get _customersBox => Hive.box<Customer>('customers');
  Box<Ticket> get _ticketsBox => Hive.box<Ticket>('tickets');
  Box<Payment> get _paymentsBox => Hive.box<Payment>('payments');
  Box<BookingId> get _bookingIdsBox => Hive.box<BookingId>('booking_ids');
  Box<WalletTransaction> get _walletTxBox =>
      Hive.box<WalletTransaction>('wallet_transactions');
  Box<Reminder> get _remindersBox => Hive.box<Reminder>('reminders');
  Box<AppSettings> get _settingsBox => Hive.box<AppSettings>('settings');
  Box<AppTransaction> get _transactionsBox =>
      Hive.box<AppTransaction>('transactions');
  Box<LedgerEntry> get _ledgerBox => Hive.box<LedgerEntry>('ledger_entries');

  // ==================== CUSTOMER OPERATIONS ====================

  Future<void> insertCustomer(
    Customer customer, {
    bool syncToCloud = true,
  }) async {
    await _ensureInitialized();
    final ownerId = await _getCurrentOwnerId();
    customer.ownerId = ownerId;
    await _customersBox.put(customer.id, customer);
    if (syncToCloud) _syncCustomerToFirestore(customer);
  }

  Future<void> insertAllCustomers(List<Customer> customers) async {
    await _ensureInitialized();
    final ownerId = await _getCurrentOwnerId();
    final Map<String, Customer> map = {for (var c in customers) c.id: c};
    for (var c in map.values) {
      c.ownerId = ownerId;
    }
    await _customersBox.putAll(map);
  }

  Future<List<Customer>> getAllCustomers() async {
    await _ensureInitialized();
    final ownerId = await _getCurrentOwnerId();
    final list = _customersBox.values
        .where((c) => c.ownerId == ownerId)
        .toList();
    list.sort((a, b) => a.name.compareTo(b.name));
    return list;
  }

  Future<Customer?> getCustomerById(String id) async {
    await _ensureInitialized();
    return _customersBox.get(id);
  }

  Future<void> updateCustomer(
    Customer customer, {
    bool syncToCloud = true,
  }) async {
    await _ensureInitialized();
    await _customersBox.put(customer.id, customer);
    if (syncToCloud) _syncCustomerToFirestore(customer);
  }

  Future<void> deleteCustomer(String id, {bool syncToCloud = true}) async {
    await _ensureInitialized();
    await _customersBox.delete(id);
  }

  Future<List<Customer>> searchCustomers(String query) async {
    await _ensureInitialized();
    final ownerId = await _getCurrentOwnerId();
    final q = query.toLowerCase();
    final list = _customersBox.values.where((c) {
      return c.ownerId == ownerId &&
          (c.name.toLowerCase().contains(q) || c.phoneNumber.contains(q));
    }).toList();
    list.sort((a, b) => a.name.compareTo(b.name));
    return list;
  }

  Future<void> deleteTicket(String id, {bool syncToCloud = true}) async {
    await _ensureInitialized();
    await _ticketsBox.delete(id);
  }

  // ==================== TICKET OPERATIONS ====================

  Future<void> insertTicket(Ticket ticket, {bool syncToCloud = true}) async {
    await _ensureInitialized();
    final ownerId = await _getCurrentOwnerId();
    ticket.ownerId = ownerId;
    await _ticketsBox.put(ticket.id, ticket);
    if (syncToCloud) _syncTicketToFirestore(ticket);
  }

  Future<void> insertAllTickets(List<Ticket> tickets) async {
    await _ensureInitialized();
    final ownerId = await _getCurrentOwnerId();
    final Map<String, Ticket> map = {for (var t in tickets) t.id: t};
    for (var t in map.values) {
      t.ownerId = ownerId;
    }
    await _ticketsBox.putAll(map);
  }

  Future<List<Ticket>> getAllTickets() async {
    await _ensureInitialized();
    final ownerId = await _getCurrentOwnerId();
    final list = _ticketsBox.values.where((t) => t.ownerId == ownerId).toList();
    list.sort((a, b) => b.travelDate.compareTo(a.travelDate));
    return list;
  }

  Future<Ticket?> getTicketById(String id) async {
    await _ensureInitialized();
    return _ticketsBox.get(id);
  }

  Future<List<Ticket>> getTicketsByCustomerId(String customerId) async {
    await _ensureInitialized();
    final ownerId = await _getCurrentOwnerId();
    final list = _ticketsBox.values
        .where((t) => t.ownerId == ownerId && t.customerId == customerId)
        .toList();
    list.sort((a, b) => b.travelDate.compareTo(a.travelDate));
    return list;
  }

  Future<List<Ticket>> getTicketsByBookingId(String bookingId) async {
    await _ensureInitialized();
    final ownerId = await _getCurrentOwnerId();
    final list = _ticketsBox.values
        .where((t) => t.ownerId == ownerId && t.bookingId == bookingId)
        .toList();
    list.sort((a, b) => b.travelDate.compareTo(a.travelDate));
    return list;
  }

  Future<List<Ticket>> getTicketsByDateRange(
    DateTime start,
    DateTime end,
  ) async {
    await _ensureInitialized();
    final ownerId = await _getCurrentOwnerId();
    final list = _ticketsBox.values.where((t) {
      return t.ownerId == ownerId &&
          t.travelDate.isAfter(start.subtract(const Duration(seconds: 1))) &&
          t.travelDate.isBefore(end.add(const Duration(seconds: 1)));
    }).toList();
    list.sort((a, b) => b.travelDate.compareTo(a.travelDate));
    return list;
  }

  Future<List<Ticket>> getTicketsByTransactionDateRange(
    DateTime start,
    DateTime end,
  ) async {
    await _ensureInitialized();
    final ownerId = await _getCurrentOwnerId();
    final list = _ticketsBox.values.where((t) {
      return t.ownerId == ownerId &&
          t.createdAt.isAfter(start.subtract(const Duration(seconds: 1))) &&
          t.createdAt.isBefore(end.add(const Duration(seconds: 1)));
    }).toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  Future<List<Ticket>> getTodaysTickets() async {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));
    await _ensureInitialized();
    final ownerId = await _getCurrentOwnerId();
    final list = _ticketsBox.values.where((t) {
      return t.ownerId == ownerId &&
          t.travelDate.isAfter(
            startOfDay.subtract(const Duration(seconds: 1)),
          ) &&
          t.travelDate.isBefore(endOfDay);
    }).toList();
    list.sort((a, b) => a.travelTime.compareTo(b.travelTime));
    return list;
  }

  Future<List<Ticket>> getUpcomingTickets() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    await _ensureInitialized();
    final ownerId = await _getCurrentOwnerId();
    final list = _ticketsBox.values.where((t) {
      return t.ownerId == ownerId &&
          t.travelDate.isAfter(today) &&
          t.status == TicketStatus.booked;
    }).toList();
    list.sort((a, b) => a.travelDate.compareTo(b.travelDate));
    return list;
  }

  Future<List<Ticket>> getPendingPaymentTickets() async {
    await _ensureInitialized();
    final ownerId = await _getCurrentOwnerId();
    final list = _ticketsBox.values.where((t) {
      return t.ownerId == ownerId &&
          t.paidAmount < t.totalAmount &&
          t.status == TicketStatus.booked;
    }).toList();
    list.sort((a, b) => a.travelDate.compareTo(b.travelDate));
    return list;
  }

  Future<List<Ticket>> getPendingRefundTickets() async {
    await _ensureInitialized();
    final ownerId = await _getCurrentOwnerId();
    final list = _ticketsBox.values.where((t) {
      return t.ownerId == ownerId &&
          t.refundPending > 0 &&
          t.status == TicketStatus.cancelled;
    }).toList();
    list.sort((a, b) => b.travelDate.compareTo(a.travelDate));
    return list;
  }

  Future<void> updateTicket(Ticket ticket, {bool syncToCloud = true}) async {
    await _ensureInitialized();
    await _ticketsBox.put(ticket.id, ticket);
    if (syncToCloud) _syncTicketToFirestore(ticket);
  }

  Future<List<Ticket>> searchTickets(String query) async {
    await _ensureInitialized();
    final q = query.toLowerCase();

    // Find customer matches first to filter tickets by customer phone
    final matchingCustomerIds = _customersBox.values
        .where((c) => c.phoneNumber.contains(q))
        .map((c) => c.id)
        .toSet();

    final list = _ticketsBox.values.where((t) {
      return t.pnrNumber.toLowerCase().contains(q) ||
          t.customerName.toLowerCase().contains(q) ||
          matchingCustomerIds.contains(t.customerId);
    }).toList();

    list.sort((a, b) => b.travelDate.compareTo(a.travelDate));
    return list;
  }

  Future<List<Ticket>> filterTickets({
    DateTime? startDate,
    DateTime? endDate,
    String? bookingId,
    TicketStatus? status,
    bool? isPaid,
  }) async {
    await _ensureInitialized();
    final list = _ticketsBox.values.where((t) {
      if (startDate != null && endDate != null) {
        if (t.travelDate.isBefore(startDate) || t.travelDate.isAfter(endDate))
          return false;
      }
      if (bookingId != null && t.bookingId != bookingId) return false;
      if (status != null && t.status != status) return false;
      if (isPaid != null) {
        if (isPaid && t.paidAmount < t.totalAmount) return false;
        if (!isPaid && t.paidAmount >= t.totalAmount) return false;
      }
      return true;
    }).toList();
    list.sort((a, b) => b.travelDate.compareTo(a.travelDate));
    return list;
  }

  // ==================== PAYMENT OPERATIONS ====================

  Future<void> insertPayment(Payment payment, {bool syncToCloud = true}) async {
    await _ensureInitialized();
    await _paymentsBox.put(payment.id, payment);
  }

  Future<List<Payment>> getAllPayments() async {
    await _ensureInitialized();
    final list = _paymentsBox.values.toList();
    list.sort((a, b) => b.paymentDate.compareTo(a.paymentDate));
    return list;
  }

  Future<List<Payment>> getPaymentsByTicketId(String ticketId) async {
    await _ensureInitialized();
    final list = _paymentsBox.values
        .where((p) => p.ticketId == ticketId)
        .toList();
    list.sort((a, b) => b.paymentDate.compareTo(a.paymentDate));
    return list;
  }

  Future<List<Payment>> getPaymentsByCustomerId(String customerId) async {
    await _ensureInitialized();
    final list = _paymentsBox.values
        .where((p) => p.customerId == customerId)
        .toList();
    list.sort((a, b) => b.paymentDate.compareTo(a.paymentDate));
    return list;
  }

  Future<List<Payment>> getPaymentsByDateRange(
    DateTime start,
    DateTime end,
  ) async {
    await _ensureInitialized();
    final list = _paymentsBox.values.where((p) {
      return p.paymentDate.isAfter(
            start.subtract(const Duration(seconds: 1)),
          ) &&
          p.paymentDate.isBefore(end.add(const Duration(seconds: 1)));
    }).toList();
    list.sort((a, b) => b.paymentDate.compareTo(a.paymentDate));
    return list;
  }

  Future<void> deletePayment(String id, {bool syncToCloud = true}) async {
    await _ensureInitialized();
    await _paymentsBox.delete(id);
  }

  // ==================== WALLET TRANSACTION OPERATIONS ====================

  Future<void> insertWalletTransaction(
    WalletTransaction transaction, {
    bool syncToCloud = true,
  }) async {
    await _ensureInitialized();
    final ownerId = await _getCurrentOwnerId();
    transaction.ownerId = ownerId;
    await _walletTxBox.put(transaction.id, transaction);
    if (syncToCloud) _syncWalletTransactionToFirestore(transaction);
  }

  Future<void> insertAllWalletTransactions(
    List<WalletTransaction> transactions,
  ) async {
    await _ensureInitialized();
    final ownerId = await _getCurrentOwnerId();
    final Map<String, WalletTransaction> map = {
      for (var w in transactions) w.id: w,
    };
    for (var w in map.values) {
      w.ownerId = ownerId;
    }
    await _walletTxBox.putAll(map);
  }

  Future<List<WalletTransaction>> getWalletTransactionsByBookingId(
    String bookingId,
  ) async {
    await _ensureInitialized();
    final ownerId = await _getCurrentOwnerId();
    final list = _walletTxBox.values
        .where((w) => w.ownerId == ownerId && w.bookingId == bookingId)
        .toList();
    list.sort((a, b) => b.transactionDate.compareTo(a.transactionDate));
    return list;
  }

  Future<List<WalletTransaction>> getWalletTransactionsByDateRange(
    String bookingId,
    DateTime start,
    DateTime end,
  ) async {
    await _ensureInitialized();
    final ownerId = await _getCurrentOwnerId();
    final list = _walletTxBox.values.where((w) {
      return w.ownerId == ownerId &&
          w.bookingId == bookingId &&
          w.transactionDate.isAfter(
            start.subtract(const Duration(seconds: 1)),
          ) &&
          w.transactionDate.isBefore(end.add(const Duration(seconds: 1)));
    }).toList();
    list.sort((a, b) => b.transactionDate.compareTo(a.transactionDate));
    return list;
  }

  Future<List<WalletTransaction>> getWalletTransactionsByTicketId(
    String ticketId,
  ) async {
    await _ensureInitialized();
    final ownerId = await _getCurrentOwnerId();
    final list = _walletTxBox.values
        .where((w) => w.ownerId == ownerId && w.relatedTicketId == ticketId)
        .toList();
    list.sort((a, b) => b.transactionDate.compareTo(a.transactionDate));
    return list;
  }

  Future<WalletTransaction?> getWalletTransactionById(String id) async {
    await _ensureInitialized();
    return _walletTxBox.get(id);
  }

  Future<List<WalletTransaction>> getAllWalletTransactions() async {
    await _ensureInitialized();
    final ownerId = await _getCurrentOwnerId();
    final list = _walletTxBox.values
        .where((w) => w.ownerId == ownerId)
        .toList();
    list.sort((a, b) => b.transactionDate.compareTo(a.transactionDate));
    return list;
  }

  Future<void> deleteWalletTransaction(
    String id, {
    bool syncToCloud = true,
  }) async {
    await _ensureInitialized();
    await _walletTxBox.delete(id);
  }

  Future<void> updateWalletTransaction(
    WalletTransaction transaction, {
    bool syncToCloud = true,
  }) async {
    await _ensureInitialized();
    await _walletTxBox.put(transaction.id, transaction);
    if (syncToCloud) _syncWalletTransactionToFirestore(transaction);
  }

  // ==================== BOOKING ID OPERATIONS ====================

  Future<void> insertBookingId(
    BookingId bookingId, {
    bool syncToCloud = true,
  }) async {
    await _ensureInitialized();
    await _bookingIdsBox.put(bookingId.id, bookingId);
    if (syncToCloud) {
      try {
        final firestoreService = FirestoreService();
        firestoreService.syncBookingId(bookingId);
      } catch (e) {
        debugPrint('Firestore Sync Failed (BookingId): $e');
      }
    }
  }

  Future<void> insertAllBookingIds(List<BookingId> bookingIds) async {
    await _ensureInitialized();
    final Map<String, BookingId> map = {for (var b in bookingIds) b.id: b};
    await _bookingIdsBox.putAll(map);
  }

  Future<List<BookingId>> getAllBookingIds() async {
    await _ensureInitialized();
    final list = _bookingIdsBox.values.toList();
    list.sort((a, b) => a.name.compareTo(b.name));
    return list;
  }

  Future<List<BookingId>> getActiveBookingIds() async {
    await _ensureInitialized();
    final list = _bookingIdsBox.values.where((b) => b.isActive).toList();
    list.sort((a, b) => a.name.compareTo(b.name));
    return list;
  }

  Future<BookingId?> getBookingIdById(String id) async {
    await _ensureInitialized();
    return _bookingIdsBox.get(id);
  }

  Future<void> updateBookingId(BookingId bookingId) async {
    await _ensureInitialized();
    await _bookingIdsBox.put(bookingId.id, bookingId);
  }

  Future<void> deleteBookingId(String id, {bool syncToCloud = true}) async {
    await _ensureInitialized();
    await _bookingIdsBox.delete(id);
  }

  // ==================== REMINDER OPERATIONS ====================

  Future<void> insertReminder(Reminder reminder) async {
    await _ensureInitialized();
    await _remindersBox.put(reminder.id, reminder);
  }

  Future<List<Reminder>> getAllReminders() async {
    await _ensureInitialized();
    final list = _remindersBox.values.toList();
    list.sort((a, b) => a.reminderTime.compareTo(b.reminderTime));
    return list;
  }

  Future<List<Reminder>> getPendingReminders() async {
    await _ensureInitialized();
    final now = DateTime.now();
    final list = _remindersBox.values.where((r) {
      return !r.isTriggered && r.reminderTime.isAfter(now);
    }).toList();
    list.sort((a, b) => a.reminderTime.compareTo(b.reminderTime));
    return list;
  }

  Future<List<Reminder>> getRemindersByTicketId(String ticketId) async {
    await _ensureInitialized();
    final list = _remindersBox.values
        .where((r) => r.ticketId == ticketId)
        .toList();
    list.sort((a, b) => a.reminderTime.compareTo(b.reminderTime));
    return list;
  }

  Future<void> updateReminder(Reminder reminder) async {
    await _ensureInitialized();
    await _remindersBox.put(reminder.id, reminder);
  }

  Future<void> deleteReminder(String id) async {
    await _ensureInitialized();
    await _remindersBox.delete(id);
  }

  Future<void> deleteRemindersByTicketId(String ticketId) async {
    await _ensureInitialized();
    final keys = _remindersBox.values
        .where((r) => r.ticketId == ticketId)
        .map((e) => e.id)
        .toList();
    for (var k in keys) {
      await _remindersBox.delete(k);
    }
  }

  // ==================== SETTINGS OPERATIONS ====================

  Future<AppSettings> getSettings() async {
    await _ensureInitialized();
    return _settingsBox.get('default') ?? AppSettings();
  }

  Future<void> updateSettings(AppSettings settings) async {
    await _ensureInitialized();
    await _settingsBox.put('default', settings);
  }

  // ==================== ANALYTICS & REPORTS ====================

  Future<double> getTotalEarnings({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    await _ensureInitialized();
    final tickets = _ticketsBox.values.where((t) {
      if (startDate != null && endDate != null) {
        if (t.travelDate.isBefore(startDate) || t.travelDate.isAfter(endDate))
          return false;
      }
      return true;
    });

    return tickets.fold<double>(0.0, (sum, t) => sum + t.paidAmount);
  }

  Future<int> getTotalTicketsCount({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    await _ensureInitialized();
    final tickets = _ticketsBox.values.where((t) {
      if (startDate != null && endDate != null) {
        if (t.travelDate.isBefore(startDate) || t.travelDate.isAfter(endDate))
          return false;
      }
      return true;
    });
    return tickets.length;
  }

  Future<Map<String, int>> getBookingIdStats() async {
    await _ensureInitialized();
    Map<String, int> stats = {};
    for (var t in _ticketsBox.values) {
      stats[t.bookingId] = (stats[t.bookingId] ?? 0) + 1;
    }
    return stats;
  }

  Future<Map<String, double>> getDailyEarnings(int days) async {
    await _ensureInitialized();
    final now = DateTime.now();
    final startDate = now.subtract(Duration(days: days));

    final tickets = _ticketsBox.values.where((t) {
      return t.createdAt.isAfter(
            startDate.subtract(const Duration(seconds: 1)),
          ) &&
          t.createdAt.isBefore(now.add(const Duration(seconds: 1)));
    });

    Map<String, double> dailyEarnings = {};
    for (var ticket in tickets) {
      String dateKey =
          '${ticket.createdAt.year}-${ticket.createdAt.month.toString().padLeft(2, '0')}-${ticket.createdAt.day.toString().padLeft(2, '0')}';
      dailyEarnings[dateKey] =
          (dailyEarnings[dateKey] ?? 0) + ticket.paidAmount;
    }
    return dailyEarnings;
  }

  // ==================== BACKUP & RESTORE ====================

  Future<String> exportDataAsJson() async {
    await _ensureInitialized();
    Map<String, dynamic> allData = {
      'customers': _customersBox.values.map((e) => e.toMap()).toList(),
      'tickets': _ticketsBox.values.map((e) => e.toMap()).toList(),
      'payments': _paymentsBox.values.map((e) => e.toMap()).toList(),
      'booking_ids': _bookingIdsBox.values.map((e) => e.toMap()).toList(),
      'reminders': _remindersBox.values.map((e) => e.toMap()).toList(),
      'settings': [
        _settingsBox.get('default')?.toMap() ?? AppSettings().toMap(),
      ],
      'transactions': _transactionsBox.values.map((e) => e.toMap()).toList(),
    };
    return jsonEncode(allData);
  }

  Future<void> importDataFromJson(String jsonString) async {
    await _ensureInitialized();
    Map<String, dynamic> allData = jsonDecode(jsonString);

    await _customersBox.clear();
    await _ticketsBox.clear();
    await _paymentsBox.clear();
    await _bookingIdsBox.clear();
    await _remindersBox.clear();
    await _transactionsBox.clear();

    if (allData['customers'] != null) {
      for (var map in allData['customers']) {
        final item = Customer.fromMap(Map<String, dynamic>.from(map));
        await _customersBox.put(item.id, item);
      }
    }

    if (allData['tickets'] != null) {
      for (var map in allData['tickets']) {
        final item = Ticket.fromMap(Map<String, dynamic>.from(map));
        await _ticketsBox.put(item.id, item);
      }
    }

    if (allData['payments'] != null) {
      for (var map in allData['payments']) {
        final item = Payment.fromMap(Map<String, dynamic>.from(map));
        await _paymentsBox.put(item.id, item);
      }
    }

    if (allData['booking_ids'] != null) {
      for (var map in allData['booking_ids']) {
        final item = BookingId.fromMap(Map<String, dynamic>.from(map));
        await _bookingIdsBox.put(item.id, item);
      }
    }

    if (allData['reminders'] != null) {
      for (var map in allData['reminders']) {
        final item = Reminder.fromMap(Map<String, dynamic>.from(map));
        await _remindersBox.put(item.id, item);
      }
    }

    if (allData['settings'] != null &&
        (allData['settings'] as List).isNotEmpty) {
      final sMap = Map<String, dynamic>.from(
        (allData['settings'] as List).first,
      );
      final item = AppSettings.fromMap(sMap);
      await _settingsBox.put('default', item);
    }

    if (allData['transactions'] != null) {
      for (var map in allData['transactions']) {
        final item = AppTransaction.fromMap(Map<String, dynamic>.from(map));
        await _transactionsBox.put(item.id, item);
      }
    }
  }

  // ==================== TRANSACTION OPERATIONS ====================

  Future<void> insertTransaction(AppTransaction transaction) async {
    await _ensureInitialized();
    await _transactionsBox.put(transaction.id, transaction);
  }

  Future<List<AppTransaction>> getAllTransactions() async {
    await _ensureInitialized();
    final list = _transactionsBox.values.toList();
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  Future<List<AppTransaction>> getTransactionsByCustomerId(
    String customerId,
  ) async {
    await _ensureInitialized();
    final list = _transactionsBox.values
        .where((t) => t.customerId == customerId)
        .toList();
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  Future<List<AppTransaction>> getTransactionsByDateRange(
    DateTime start,
    DateTime end,
  ) async {
    await _ensureInitialized();
    final list = _transactionsBox.values.where((t) {
      return t.date.isAfter(start.subtract(const Duration(seconds: 1))) &&
          t.date.isBefore(end.add(const Duration(seconds: 1)));
    }).toList();
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  Future<List<AppTransaction>> getTodaysTransactions() async {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));
    return getTransactionsByDateRange(startOfDay, endOfDay);
  }

  Future<List<AppTransaction>> getTransactionsByType(
    TransactionType type,
  ) async {
    await _ensureInitialized();
    final list = _transactionsBox.values.where((t) => t.type == type).toList();
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  Future<Map<String, double>> _calculateAccounting(List<Ticket> tickets) async {
    // STEP 4 FIX: Use centralized AccountingService for consistent calculations
    // This ensures Dashboard = Reports = History (same values)
    double totalProfit = 0;
    double totalTicketCost = 0;
    double totalRefunds = 0;

    for (final ticket in tickets) {
      totalTicketCost += ticket.totalAmount;

      if (ticket.status == TicketStatus.cancelled) {
        // For cancelled tickets: amount retained = paidAmount - refundAmount
        final amountRetained = ticket.paidAmount - ticket.refundAmount;
        if (amountRetained > 0) totalProfit += amountRetained;
        totalRefunds += ticket.refundAmount;
      } else {
        // For active tickets: use AccountingService for consistent calculation
        // This prevents negative pending values
        final financials = AccountingService.calculateFinancials(
          ticket.totalAmount,
          ticket.paidAmount,
        );
        totalProfit += financials['profit']!;
      }
    }

    return {
      'totalIncome': totalProfit + totalTicketCost,
      'totalTicketCost': totalTicketCost,
      'totalRefunds': totalRefunds,
      'netProfit': totalProfit,
    };
  }

  Future<Map<String, double>> getAccountingSummary() async {
    await _ensureInitialized();
    final tickets = _ticketsBox.values.toList();
    return _calculateAccounting(tickets);
  }

  Future<Map<String, double>> getTodaysAccountingSummary() async {
    await _ensureInitialized();
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    final tickets = _ticketsBox.values.where((t) {
      return t.createdAt.isAfter(
            startOfDay.subtract(const Duration(seconds: 1)),
          ) &&
          t.createdAt.isBefore(endOfDay);
    }).toList();

    final r = await _calculateAccounting(tickets);
    return {
      'todayIncome': r['totalIncome'] ?? 0.0,
      'todayTicketCost': r['totalTicketCost'] ?? 0.0,
      'todayRefunds': r['totalRefunds'] ?? 0.0,
      'todayProfit': r['netProfit'] ?? 0.0,
    };
  }

  Future<Map<String, double>> getMonthlyAccountingSummary(
    int year,
    int month,
  ) async {
    await _ensureInitialized();
    final startOfMonth = DateTime(year, month, 1);
    final endOfMonth = DateTime(year, month + 1, 1);

    final tickets = _ticketsBox.values.where((t) {
      return t.createdAt.isAfter(
            startOfMonth.subtract(const Duration(seconds: 1)),
          ) &&
          t.createdAt.isBefore(endOfMonth);
    }).toList();

    final r = await _calculateAccounting(tickets);
    return {
      'monthIncome': r['totalIncome'] ?? 0.0,
      'monthTicketCost': r['totalTicketCost'] ?? 0.0,
      'monthRefunds': r['totalRefunds'] ?? 0.0,
      'monthProfit': r['netProfit'] ?? 0.0,
    };
  }

  Future<void> deleteTransaction(String id) async {
    await _ensureInitialized();
    await _transactionsBox.delete(id);
  }

  // ==================== LEDGER OPERATIONS ====================

  Future<void> insertLedgerEntry(LedgerEntry entry) async {
    await _ensureInitialized();
    final ownerId = await _getCurrentOwnerId();
    entry.ownerId = ownerId;
    await _ledgerBox.put(entry.id, entry);
  }

  Future<List<LedgerEntry>> getAllLedgerEntries() async {
    await _ensureInitialized();
    final ownerId = await _getCurrentOwnerId();
    final list = _ledgerBox.values.where((e) => e.ownerId == ownerId).toList();
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  Future<List<LedgerEntry>> getLedgerEntriesByCustomerId(
    String customerId,
  ) async {
    await _ensureInitialized();
    final ownerId = await _getCurrentOwnerId();
    final list = _ledgerBox.values
        .where((e) => e.ownerId == ownerId && e.customerId == customerId)
        .toList();
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  Future<List<LedgerEntry>> getLedgerEntriesByTicketId(String ticketId) async {
    await _ensureInitialized();
    final ownerId = await _getCurrentOwnerId();
    final list = _ledgerBox.values
        .where((e) => e.ownerId == ownerId && e.ticketId == ticketId)
        .toList();
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  Future<List<LedgerEntry>> getLedgerEntriesByDateRange(
    DateTime start,
    DateTime end,
  ) async {
    await _ensureInitialized();
    final ownerId = await _getCurrentOwnerId();
    final list = _ledgerBox.values.where((e) {
      return e.ownerId == ownerId &&
          e.date.isAfter(start.subtract(const Duration(seconds: 1))) &&
          e.date.isBefore(end.add(const Duration(seconds: 1)));
    }).toList();
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  Future<void> updateLedgerEntry(LedgerEntry entry) async {
    await _ensureInitialized();
    await _ledgerBox.put(entry.id, entry);
  }

  Future<void> deleteLedgerEntry(String id) async {
    await _ensureInitialized();
    await _ledgerBox.delete(id);
  }

  Future<double> getLedgerBalanceByCustomer(String customerId) async {
    await _ensureInitialized();
    final entries = await getLedgerEntriesByCustomerId(customerId);
    double balance = 0;
    for (final entry in entries) {
      if (entry.type == LedgerType.credit) {
        balance += entry.amount;
      } else {
        balance -= entry.amount;
      }
    }
    return balance;
  }

  Future<void> close() async {
    await Hive.close();
    _isInitialized = false;
  }

  void _syncCustomerToFirestore(Customer customer) {
    try {
      final firestoreService = FirestoreService();
      firestoreService.syncCustomer(customer);
    } catch (e) {
      debugPrint('Firestore Sync Failed (Customer): $e');
    }
  }

  Future<void> clearAllLocalData() async {
    await _ensureInitialized();
    await _customersBox.clear();
    await _ticketsBox.clear();
    await _walletTxBox.clear();
  }

  void _syncTicketToFirestore(Ticket ticket) {
    try {
      final firestoreService = FirestoreService();
      firestoreService.syncTicket(ticket);
    } catch (e) {
      debugPrint('Firestore Sync Failed (Ticket): $e');
    }
  }

  void _syncWalletTransactionToFirestore(WalletTransaction transaction) {
    try {
      final firestoreService = FirestoreService();
      firestoreService.syncWalletTransaction(transaction);
    } catch (e) {
      debugPrint('Firestore Sync Failed (Wallet): $e');
    }
  }
}
