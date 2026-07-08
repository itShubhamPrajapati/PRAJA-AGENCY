import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import '../models/models.dart';

/// Database service for SQLite local storage
/// Handles all CRUD operations for customers, tickets, payments, bookings, and settings
class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  static Database? _database;

  /// Get database instance
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  /// Initialize database
  Future<Database> _initDatabase() async {
    Directory documentsDirectory = await getApplicationDocumentsDirectory();
    String path = join(documentsDirectory.path, 'ticket_manager.db');
    
    return await openDatabase(
      path,
      version: 9,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  /// Create database tables
  Future<void> _onCreate(Database db, int version) async {
    // Customers table
    await db.execute('''
      CREATE TABLE customers (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        phoneNumber TEXT NOT NULL,
        aadharNumber TEXT,
        dateOfBirth TEXT,
        notes TEXT,
        totalPaid REAL DEFAULT 0,
        totalPending REAL DEFAULT 0,
        totalRefund REAL DEFAULT 0,
        totalTicketAmount REAL DEFAULT 0,
        totalProfit REAL DEFAULT 0,
        createdAt TEXT NOT NULL,
        updatedAt TEXT NOT NULL
      )
    ''');

    // Tickets table
    await db.execute('''
      CREATE TABLE tickets (
        id TEXT PRIMARY KEY,
        customerId TEXT NOT NULL,
        customerName TEXT NOT NULL,
        bookingId TEXT NOT NULL,
        travelDate TEXT NOT NULL,
        travelTime TEXT NOT NULL,
        fromStation TEXT NOT NULL,
        toStation TEXT NOT NULL,
        pnrNumber TEXT NOT NULL,
        ticketType INTEGER DEFAULT 0,
        status INTEGER DEFAULT 0,
        irctcStatus INTEGER DEFAULT 3,
        ticketPrice REAL DEFAULT 0,
        customerPaid REAL DEFAULT 0,
        totalAmount REAL DEFAULT 0,
        paidAmount REAL DEFAULT 0,
        refundAmount REAL DEFAULT 0,
        refundPending REAL DEFAULT 0,
        refundReceived REAL DEFAULT 0,
        cancellationData TEXT,
        notes TEXT,
        passengers TEXT,
        createdAt TEXT NOT NULL,
        updatedAt TEXT NOT NULL,
        FOREIGN KEY (customerId) REFERENCES customers (id)
      )
    ''');

    // Payments table
    await db.execute('''
      CREATE TABLE payments (
        id TEXT PRIMARY KEY,
        ticketId TEXT NOT NULL,
        customerId TEXT NOT NULL,
        paymentType INTEGER NOT NULL,
        method INTEGER NOT NULL,
        amount REAL NOT NULL,
        notes TEXT,
        paymentDate TEXT NOT NULL,
        createdAt TEXT NOT NULL,
        FOREIGN KEY (ticketId) REFERENCES tickets (id),
        FOREIGN KEY (customerId) REFERENCES customers (id)
      )
    ''');

    // Booking IDs table
    await db.execute('''
      CREATE TABLE booking_ids (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        bookingId TEXT NOT NULL,
        password TEXT,
        isActive INTEGER DEFAULT 1,
        ticketCount INTEGER DEFAULT 0,
        totalEarnings REAL DEFAULT 0,
        balance REAL DEFAULT 0,
        totalSpent REAL DEFAULT 0,
        totalRefund REAL DEFAULT 0,
        totalLoss REAL DEFAULT 0,
        threshold REAL DEFAULT 1000,
        createdAt TEXT NOT NULL,
        updatedAt TEXT NOT NULL
      )
    ''');
    
    // Add wallet columns if they don't exist (for existing databases)
    try {
      await db.rawQuery('ALTER TABLE booking_ids ADD COLUMN balance REAL DEFAULT 0');
    } catch (_) {}
    try {
      await db.rawQuery('ALTER TABLE booking_ids ADD COLUMN totalSpent REAL DEFAULT 0');
    } catch (_) {}
    try {
      await db.rawQuery('ALTER TABLE booking_ids ADD COLUMN totalRefund REAL DEFAULT 0');
    } catch (_) {}
    try {
      await db.rawQuery('ALTER TABLE booking_ids ADD COLUMN totalLoss REAL DEFAULT 0');
    } catch (_) {}
    try {
      await db.rawQuery('ALTER TABLE booking_ids ADD COLUMN threshold REAL DEFAULT 1000');
    } catch (_) {}

    // Reminders table
    await db.execute('''
      CREATE TABLE reminders (
        id TEXT PRIMARY KEY,
        ticketId TEXT NOT NULL,
        customerName TEXT NOT NULL,
        type INTEGER NOT NULL,
        title TEXT NOT NULL,
        body TEXT NOT NULL,
        reminderTime TEXT NOT NULL,
        isTriggered INTEGER DEFAULT 0,
        createdAt TEXT NOT NULL,
        FOREIGN KEY (ticketId) REFERENCES tickets (id)
      )
    ''');

    // Settings table
    await db.execute('''
      CREATE TABLE settings (
        id INTEGER PRIMARY KEY,
        isAppLockEnabled INTEGER DEFAULT 0,
        pinCode TEXT,
        isBiometricEnabled INTEGER DEFAULT 0,
        isDarkMode INTEGER DEFAULT 1,
        defaultReminderTime TEXT DEFAULT '6',
        autoMarkCompleted INTEGER DEFAULT 1,
        showNotifications INTEGER DEFAULT 1,
        dateFormat TEXT DEFAULT 'dd-MM-yyyy',
        currencySymbol TEXT DEFAULT '₹'
      )
    ''');

    // Insert default settings
    await db.insert('settings', {
      'id': 1,
      'isAppLockEnabled': 0,
      'isBiometricEnabled': 0,
      'isDarkMode': 1,
      'defaultReminderTime': '6',
      'autoMarkCompleted': 1,
      'showNotifications': 1,
      'dateFormat': 'dd-MM-yyyy',
      'currencySymbol': '₹',
    });

    // Transactions table for unified accounting
    await db.execute('''
      CREATE TABLE transactions (
        id TEXT PRIMARY KEY,
        type INTEGER NOT NULL,
        amount REAL NOT NULL,
        date TEXT NOT NULL,
        customerId TEXT NOT NULL,
        customerName TEXT,
        ticketId TEXT,
        note TEXT,
        createdAt TEXT NOT NULL
      )
    ''');
  }

  /// Handle database upgrades for schema migrations
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Version 2 or 3: Add passengers column to tickets table
    if (oldVersion < 3) {
      try {
        await db.execute('ALTER TABLE tickets ADD COLUMN passengers TEXT');
      } catch (e) {
        // Column may already exist, ignore error
      }
    }
    
    // Version 4: Add accounting columns to customers table
    if (oldVersion < 4) {
      try {
        await db.execute('ALTER TABLE customers ADD COLUMN totalTicketAmount REAL DEFAULT 0');
      } catch (e) {
        // Column may already exist
      }
      try {
        await db.execute('ALTER TABLE customers ADD COLUMN totalProfit REAL DEFAULT 0');
      } catch (e) {
        // Column may already exist
      }
      // Create transactions table if not exists
      try {
        await db.execute('''
          CREATE TABLE IF NOT EXISTS transactions (
            id TEXT PRIMARY KEY,
            type INTEGER NOT NULL,
            amount REAL NOT NULL,
            date TEXT NOT NULL,
            customerId TEXT NOT NULL,
            customerName TEXT,
            ticketId TEXT,
            note TEXT,
            createdAt TEXT NOT NULL
          )
        ''');
      } catch (e) {
        // Table may already exist
      }
    }
    
    // Version 5: Add irctcStatus column to tickets table
    if (oldVersion < 5) {
      try {
        await db.execute('ALTER TABLE tickets ADD COLUMN irctcStatus INTEGER DEFAULT 3');
      } catch (e) {
        // Column may already exist
      }
    }
    
    // Version 6: Add aadharNumber and dateOfBirth columns to customers table
    if (oldVersion < 7) {
      try {
        await db.execute('ALTER TABLE customers ADD COLUMN aadharNumber TEXT');
      } catch (e) {
        // Column may already exist
      }
      try {
        await db.execute('ALTER TABLE customers ADD COLUMN dateOfBirth TEXT');
      } catch (e) {
        // Column may already exist
      }
    }
    
    // Version 8: Add ticketPrice, customerPaid, and cancellationData columns to tickets table
    if (oldVersion < 8) {
      try {
        await db.execute('ALTER TABLE tickets ADD COLUMN ticketPrice REAL DEFAULT 0');
      } catch (e) {
        // Column may already exist
      }
      try {
        await db.execute('ALTER TABLE tickets ADD COLUMN customerPaid REAL DEFAULT 0');
      } catch (e) {
        // Column may already exist
      }
      try {
        await db.execute('ALTER TABLE tickets ADD COLUMN cancellationData TEXT');
      } catch (e) {
        // Column may already exist
      }
    }
    
    // Version 9: Add wallet transactions table
    if (oldVersion < 9) {
      await db.execute('''
        CREATE TABLE wallet_transactions (
          id TEXT PRIMARY KEY,
          bookingId TEXT NOT NULL,
          type INTEGER NOT NULL,
          amount REAL NOT NULL,
          balanceBefore REAL NOT NULL,
          balanceAfter REAL NOT NULL,
          relatedTicketId TEXT,
          description TEXT,
          reference TEXT,
          transactionDate TEXT NOT NULL,
          createdAt TEXT NOT NULL
        )
      ''');
    }
  }

  // ==================== CUSTOMER OPERATIONS ====================

  /// Insert a new customer
  Future<void> insertCustomer(Customer customer) async {
    final db = await database;
    await db.insert('customers', customer.toMap());
  }

  /// Get all customers
  Future<List<Customer>> getAllCustomers() async {
    final db = await database;
    final maps = await db.query('customers', orderBy: 'name ASC');
    return maps.map((map) => Customer.fromMap(map)).toList();
  }

  /// Get customer by ID
  Future<Customer?> getCustomerById(String id) async {
    final db = await database;
    final maps = await db.query('customers', where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    return Customer.fromMap(maps.first);
  }

  /// Update customer
  Future<void> updateCustomer(Customer customer) async {
    final db = await database;
    await db.update(
      'customers',
      customer.toMap(),
      where: 'id = ?',
      whereArgs: [customer.id],
    );
  }

  /// Delete customer
  Future<void> deleteCustomer(String id) async {
    final db = await database;
    await db.delete('customers', where: 'id = ?', whereArgs: [id]);
  }

  /// Search customers by name or phone
  Future<List<Customer>> searchCustomers(String query) async {
    final db = await database;
    final maps = await db.query(
      'customers',
      where: 'name LIKE ? OR phoneNumber LIKE ?',
      whereArgs: ['%$query%', '%$query%'],
      orderBy: 'name ASC',
    );
    return maps.map((map) => Customer.fromMap(map)).toList();
  }

  // ==================== TICKET OPERATIONS ====================

  /// Insert a new ticket
  Future<void> insertTicket(Ticket ticket) async {
    final db = await database;
    await db.insert('tickets', ticket.toMap());
  }

  /// Get all tickets
  Future<List<Ticket>> getAllTickets() async {
    final db = await database;
    final maps = await db.query('tickets', orderBy: 'travelDate DESC');
    return maps.map((map) => Ticket.fromMap(map)).toList();
  }

  /// Get ticket by ID
  Future<Ticket?> getTicketById(String id) async {
    final db = await database;
    final maps = await db.query('tickets', where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    return Ticket.fromMap(maps.first);
  }

  /// Get tickets by customer ID
  Future<List<Ticket>> getTicketsByCustomerId(String customerId) async {
    final db = await database;
    final maps = await db.query(
      'tickets',
      where: 'customerId = ?',
      whereArgs: [customerId],
      orderBy: 'travelDate DESC',
    );
    return maps.map((map) => Ticket.fromMap(map)).toList();
  }

  /// Get tickets by booking ID
  Future<List<Ticket>> getTicketsByBookingId(String bookingId) async {
    final db = await database;
    final maps = await db.query(
      'tickets',
      where: 'bookingId = ?',
      whereArgs: [bookingId],
      orderBy: 'travelDate DESC',
    );
    return maps.map((map) => Ticket.fromMap(map)).toList();
  }

  /// Get tickets by date range
  Future<List<Ticket>> getTicketsByDateRange(DateTime start, DateTime end) async {
    final db = await database;
    final maps = await db.query(
      'tickets',
      where: 'travelDate >= ? AND travelDate <= ?',
      whereArgs: [start.toIso8601String(), end.toIso8601String()],
      orderBy: 'travelDate DESC',
    );
    return maps.map((map) => Ticket.fromMap(map)).toList();
  }

  /// Get today's tickets
  Future<List<Ticket>> getTodaysTickets() async {
    final db = await database;
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));
    
    final maps = await db.query(
      'tickets',
      where: 'travelDate >= ? AND travelDate < ?',
      whereArgs: [startOfDay.toIso8601String(), endOfDay.toIso8601String()],
      orderBy: 'travelTime ASC',
    );
    return maps.map((map) => Ticket.fromMap(map)).toList();
  }

  /// Get upcoming tickets (future dates)
  Future<List<Ticket>> getUpcomingTickets() async {
    final db = await database;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    
    final maps = await db.query(
      'tickets',
      where: 'travelDate > ? AND status = ?',
      whereArgs: [today.toIso8601String(), TicketStatus.booked.index],
      orderBy: 'travelDate ASC, travelTime ASC',
    );
    return maps.map((map) => Ticket.fromMap(map)).toList();
  }

  /// Get pending payment tickets
  Future<List<Ticket>> getPendingPaymentTickets() async {
    final db = await database;
    final maps = await db.query(
      'tickets',
      where: 'paidAmount < totalAmount AND status = ?',
      whereArgs: [TicketStatus.booked.index],
      orderBy: 'travelDate ASC',
    );
    return maps.map((map) => Ticket.fromMap(map)).toList();
  }

  /// Get pending refund tickets
  Future<List<Ticket>> getPendingRefundTickets() async {
    final db = await database;
    final maps = await db.query(
      'tickets',
      where: 'refundPending > 0 AND status = ?',
      whereArgs: [TicketStatus.cancelled.index],
      orderBy: 'travelDate DESC',
    );
    return maps.map((map) => Ticket.fromMap(map)).toList();
  }

  /// Update ticket
  Future<void> updateTicket(Ticket ticket) async {
    final db = await database;
    await db.update(
      'tickets',
      ticket.toMap(),
      where: 'id = ?',
      whereArgs: [ticket.id],
    );
  }

  /// Delete ticket
  Future<void> deleteTicket(String id) async {
    final db = await database;
    await db.delete('tickets', where: 'id = ?', whereArgs: [id]);
  }

  /// Search tickets by PNR, customer name, or phone number
  Future<List<Ticket>> searchTickets(String query) async {
    final db = await database;
    // First, find customers matching the phone number
    final customerMaps = await db.query(
      'customers',
      columns: ['id'],
      where: 'phoneNumber LIKE ?',
      whereArgs: ['%$query%'],
    );
    
    // Extract customer IDs
    final customerIds = customerMaps.map((m) => m['id'] as String).toList();
    
    // Build query with PNR, customerName, or customerId (for phone number match)
    final whereClause = customerIds.isNotEmpty
        ? 'pnrNumber LIKE ? OR customerName LIKE ? OR customerId IN (${customerIds.map((_) => '?').join(',')})'
        : 'pnrNumber LIKE ? OR customerName LIKE ?';
    
    final whereArgs = customerIds.isNotEmpty
        ? ['%$query%', '%$query%', ...customerIds]
        : ['%$query%', '%$query%'];
    
    final maps = await db.query(
      'tickets',
      where: whereClause,
      whereArgs: whereArgs,
      orderBy: 'travelDate DESC',
    );
    return maps.map((map) => Ticket.fromMap(map)).toList();
  }

  /// Filter tickets
  Future<List<Ticket>> filterTickets({
    DateTime? startDate,
    DateTime? endDate,
    String? bookingId,
    TicketStatus? status,
    bool? isPaid,
  }) async {
    final db = await database;
    List<String> whereClauses = [];
    List<dynamic> whereArgs = [];

    if (startDate != null && endDate != null) {
      whereClauses.add('travelDate >= ?');
      whereArgs.add(startDate.toIso8601String());
      whereClauses.add('travelDate <= ?');
      whereArgs.add(endDate.toIso8601String());
    }

    if (bookingId != null) {
      whereClauses.add('bookingId = ?');
      whereArgs.add(bookingId);
    }

    if (status != null) {
      whereClauses.add('status = ?');
      whereArgs.add(status.index);
    }

    if (isPaid != null) {
      if (isPaid) {
        whereClauses.add('paidAmount >= totalAmount');
      } else {
        whereClauses.add('paidAmount < totalAmount');
      }
    }

    final maps = await db.query(
      'tickets',
      where: whereClauses.isEmpty ? null : whereClauses.join(' AND '),
      whereArgs: whereArgs.isEmpty ? null : whereArgs,
      orderBy: 'travelDate DESC',
    );
    return maps.map((map) => Ticket.fromMap(map)).toList();
  }

  // ==================== PAYMENT OPERATIONS ====================

  /// Insert a new payment
  Future<void> insertPayment(Payment payment) async {
    final db = await database;
    await db.insert('payments', payment.toMap());
  }

  /// Get all payments
  Future<List<Payment>> getAllPayments() async {
    final db = await database;
    final maps = await db.query('payments', orderBy: 'paymentDate DESC');
    return maps.map((map) => Payment.fromMap(map)).toList();
  }

  /// Get payments by ticket ID
  Future<List<Payment>> getPaymentsByTicketId(String ticketId) async {
    final db = await database;
    final maps = await db.query(
      'payments',
      where: 'ticketId = ?',
      whereArgs: [ticketId],
      orderBy: 'paymentDate DESC',
    );
    return maps.map((map) => Payment.fromMap(map)).toList();
  }

  /// Get payments by customer ID
  Future<List<Payment>> getPaymentsByCustomerId(String customerId) async {
    final db = await database;
    final maps = await db.query(
      'payments',
      where: 'customerId = ?',
      whereArgs: [customerId],
      orderBy: 'paymentDate DESC',
    );
    return maps.map((map) => Payment.fromMap(map)).toList();
  }

  /// Get payments by date range
  Future<List<Payment>> getPaymentsByDateRange(DateTime start, DateTime end) async {
    final db = await database;
    final maps = await db.query(
      'payments',
      where: 'paymentDate >= ? AND paymentDate <= ?',
      whereArgs: [start.toIso8601String(), end.toIso8601String()],
      orderBy: 'paymentDate DESC',
    );
    return maps.map((map) => Payment.fromMap(map)).toList();
  }

  /// Delete payment
  Future<void> deletePayment(String id) async {
    final db = await database;
    await db.delete('payments', where: 'id = ?', whereArgs: [id]);
  }

  // ==================== WALLET TRANSACTION OPERATIONS ====================

  /// Insert a new wallet transaction
  Future<void> insertWalletTransaction(WalletTransaction transaction) async {
    final db = await database;
    await db.insert('wallet_transactions', transaction.toMap());
  }

  /// Get all wallet transactions for a booking ID
  Future<List<WalletTransaction>> getWalletTransactionsByBookingId(String bookingId) async {
    final db = await database;
    final maps = await db.query(
      'wallet_transactions',
      where: 'bookingId = ?',
      whereArgs: [bookingId],
      orderBy: 'transactionDate DESC',
    );
    return maps.map((map) => WalletTransaction.fromMap(map)).toList();
  }

  /// Get wallet transactions by date range
  Future<List<WalletTransaction>> getWalletTransactionsByDateRange(
    String bookingId,
    DateTime start,
    DateTime end,
  ) async {
    final db = await database;
    final maps = await db.query(
      'wallet_transactions',
      where: 'bookingId = ? AND transactionDate >= ? AND transactionDate <= ?',
      whereArgs: [bookingId, start.toIso8601String(), end.toIso8601String()],
      orderBy: 'transactionDate DESC',
    );
    return maps.map((map) => WalletTransaction.fromMap(map)).toList();
  }

  /// Get wallet transactions for a specific ticket
  Future<List<WalletTransaction>> getWalletTransactionsByTicketId(String ticketId) async {
    final db = await database;
    final maps = await db.query(
      'wallet_transactions',
      where: 'relatedTicketId = ?',
      whereArgs: [ticketId],
      orderBy: 'transactionDate DESC',
    );
    return maps.map((map) => WalletTransaction.fromMap(map)).toList();
  }

  /// Get a wallet transaction by ID
  Future<WalletTransaction?> getWalletTransactionById(String id) async {
    final db = await database;
    final maps = await db.query(
      'wallet_transactions',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isEmpty) return null;
    return WalletTransaction.fromMap(maps.first);
  }

  /// Get all wallet transactions
  Future<List<WalletTransaction>> getAllWalletTransactions() async {
    final db = await database;
    final maps = await db.query(
      'wallet_transactions',
      orderBy: 'transactionDate DESC',
    );
    return maps.map((map) => WalletTransaction.fromMap(map)).toList();
  }

  /// Delete a wallet transaction
  Future<void> deleteWalletTransaction(String id) async {
    final db = await database;
    await db.delete('wallet_transactions', where: 'id = ?', whereArgs: [id]);
  }

  // ==================== BOOKING ID OPERATIONS ====================

  /// Insert a new booking ID
  Future<void> insertBookingId(BookingId bookingId) async {
    final db = await database;
    final map = bookingId.toMap();
    debugPrint('DB: Inserting booking_id: ${map}');
    await db.insert('booking_ids', map);
    debugPrint('DB: Booking ID inserted successfully: ${bookingId.name}, ID: ${bookingId.id}');
  }

  /// Get all booking IDs
  Future<List<BookingId>> getAllBookingIds() async {
    final db = await database;
    final maps = await db.query('booking_ids', orderBy: 'name ASC');
    debugPrint('DB: Fetched ${maps.length} booking IDs from database');
    for (var i = 0; i < maps.length; i++) {
      debugPrint('DB: Booking ID[$i]: ${maps[i]}');
    }
    return maps.map((map) => BookingId.fromMap(map)).toList();
  }

  /// Get active booking IDs
  Future<List<BookingId>> getActiveBookingIds() async {
    final db = await database;
    final maps = await db.query(
      'booking_ids',
      where: 'isActive = ?',
      whereArgs: [1],
      orderBy: 'name ASC',
    );
    return maps.map((map) => BookingId.fromMap(map)).toList();
  }

  /// Get booking ID by ID
  Future<BookingId?> getBookingIdById(String id) async {
    final db = await database;
    final maps = await db.query('booking_ids', where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    return BookingId.fromMap(maps.first);
  }

  /// Update booking ID
  Future<void> updateBookingId(BookingId bookingId) async {
    final db = await database;
    await db.update(
      'booking_ids',
      bookingId.toMap(),
      where: 'id = ?',
      whereArgs: [bookingId.id],
    );
  }

  /// Delete booking ID
  Future<void> deleteBookingId(String id) async {
    final db = await database;
    await db.delete('booking_ids', where: 'id = ?', whereArgs: [id]);
  }

  // ==================== REMINDER OPERATIONS ====================

  /// Insert a new reminder
  Future<void> insertReminder(Reminder reminder) async {
    final db = await database;
    await db.insert('reminders', reminder.toMap());
  }

  /// Get all reminders
  Future<List<Reminder>> getAllReminders() async {
    final db = await database;
    final maps = await db.query('reminders', orderBy: 'reminderTime ASC');
    return maps.map((map) => Reminder.fromMap(map)).toList();
  }

  /// Get pending reminders
  Future<List<Reminder>> getPendingReminders() async {
    final db = await database;
    final now = DateTime.now();
    final maps = await db.query(
      'reminders',
      where: 'isTriggered = ? AND reminderTime > ?',
      whereArgs: [0, now.toIso8601String()],
      orderBy: 'reminderTime ASC',
    );
    return maps.map((map) => Reminder.fromMap(map)).toList();
  }

  /// Get reminders by ticket ID
  Future<List<Reminder>> getRemindersByTicketId(String ticketId) async {
    final db = await database;
    final maps = await db.query(
      'reminders',
      where: 'ticketId = ?',
      whereArgs: [ticketId],
      orderBy: 'reminderTime ASC',
    );
    return maps.map((map) => Reminder.fromMap(map)).toList();
  }

  /// Update reminder
  Future<void> updateReminder(Reminder reminder) async {
    final db = await database;
    await db.update(
      'reminders',
      reminder.toMap(),
      where: 'id = ?',
      whereArgs: [reminder.id],
    );
  }

  /// Delete reminder
  Future<void> deleteReminder(String id) async {
    final db = await database;
    await db.delete('reminders', where: 'id = ?', whereArgs: [id]);
  }

  /// Delete reminders by ticket ID
  Future<void> deleteRemindersByTicketId(String ticketId) async {
    final db = await database;
    await db.delete('reminders', where: 'ticketId = ?', whereArgs: [ticketId]);
  }

  // ==================== SETTINGS OPERATIONS ====================

  /// Get app settings
  Future<AppSettings> getSettings() async {
    final db = await database;
    final maps = await db.query('settings', where: 'id = ?', whereArgs: [1]);
    if (maps.isEmpty) {
      return AppSettings();
    }
    return AppSettings.fromMap(maps.first);
  }

  /// Update settings
  Future<void> updateSettings(AppSettings settings) async {
    final db = await database;
    await db.update(
      'settings',
      settings.toMap(),
      where: 'id = ?',
      whereArgs: [1],
    );
  }

  // ==================== ANALYTICS & REPORTS ====================

  /// Get total earnings
  /// Includes all ticket payments (both active and cancelled)
  Future<double> getTotalEarnings({DateTime? startDate, DateTime? endDate}) async {
    final db = await database;
    // Include all tickets - both active and cancelled
    // For cancelled tickets, we include the paidAmount that was collected
    String query = 'SELECT SUM(paidAmount) as total FROM tickets';
    List<dynamic> args = [];

    if (startDate != null && endDate != null) {
      query += ' WHERE travelDate >= ? AND travelDate <= ?';
      args.add(startDate.toIso8601String());
      args.add(endDate.toIso8601String());
    }

    final result = await db.rawQuery(query, args);
    return (result.first['total'] as num?)?.toDouble() ?? 0.0;
  }

  /// Get total tickets count
  Future<int> getTotalTicketsCount({DateTime? startDate, DateTime? endDate}) async {
    final db = await database;
    String query = 'SELECT COUNT(*) as count FROM tickets';
    List<dynamic> args = [];

    if (startDate != null && endDate != null) {
      query += ' WHERE travelDate >= ? AND travelDate <= ?';
      args.add(startDate.toIso8601String());
      args.add(endDate.toIso8601String());
    }

    final result = await db.rawQuery(query, args);
    return (result.first['count'] as int?) ?? 0;
  }

  /// Get booking ID stats
  Future<Map<String, int>> getBookingIdStats() async {
    final db = await database;
    final result = await db.rawQuery('''
      SELECT bookingId, COUNT(*) as count 
      FROM tickets 
      GROUP BY bookingId 
      ORDER BY count DESC
    ''');
    
    Map<String, int> stats = {};
    for (var row in result) {
      stats[row['bookingId'] as String] = row['count'] as int;
    }
    return stats;
  }

  /// Get daily earnings
  Future<Map<String, double>> getDailyEarnings(int days) async {
    final now = DateTime.now();
    final startDate = now.subtract(Duration(days: days));
    
    final tickets = await getTicketsByDateRange(startDate, now);
    Map<String, double> dailyEarnings = {};
    
    for (var ticket in tickets) {
      String dateKey = '${ticket.travelDate.year}-${ticket.travelDate.month.toString().padLeft(2, '0')}-${ticket.travelDate.day.toString().padLeft(2, '0')}';
      dailyEarnings[dateKey] = (dailyEarnings[dateKey] ?? 0) + ticket.paidAmount;
    }
    
    return dailyEarnings;
  }

  // ==================== BACKUP & RESTORE ====================

  /// Export all data as JSON
  Future<String> exportDataAsJson() async {
    final db = await database;
    
    Map<String, dynamic> allData = {};
    
    // Export customers
    allData['customers'] = await db.query('customers');
    
    // Export tickets
    allData['tickets'] = await db.query('tickets');
    
    // Export payments
    allData['payments'] = await db.query('payments');
    
    // Export booking IDs
    allData['booking_ids'] = await db.query('booking_ids');
    
    // Export reminders
    allData['reminders'] = await db.query('reminders');
    
    // Export settings
    allData['settings'] = await db.query('settings');
    
    // Export transactions
    allData['transactions'] = await db.query('transactions');
    
    return jsonEncode(allData);
  }

  /// Import data from JSON
  Future<void> importDataFromJson(String jsonString) async {
    Map<String, dynamic> allData = jsonDecode(jsonString);
    final db = await database;
    
    // Clear existing data
    await db.delete('customers');
    await db.delete('tickets');
    await db.delete('payments');
    await db.delete('booking_ids');
    await db.delete('reminders');
    
    // Import customers
    if (allData['customers'] != null) {
      for (var customer in allData['customers']) {
        await db.insert('customers', Map<String, dynamic>.from(customer));
      }
    }
    
    // Import tickets
    if (allData['tickets'] != null) {
      for (var ticket in allData['tickets']) {
        await db.insert('tickets', Map<String, dynamic>.from(ticket));
      }
    }
    
    // Import payments
    if (allData['payments'] != null) {
      for (var payment in allData['payments']) {
        await db.insert('payments', Map<String, dynamic>.from(payment));
      }
    }
    
    // Import booking IDs
    if (allData['booking_ids'] != null) {
      for (var bookingId in allData['booking_ids']) {
        await db.insert('booking_ids', Map<String, dynamic>.from(bookingId));
      }
    }
    
    // Import reminders
    if (allData['reminders'] != null) {
      for (var reminder in allData['reminders']) {
        await db.insert('reminders', Map<String, dynamic>.from(reminder));
      }
    }
    
    // Import settings
    if (allData['settings'] != null && (allData['settings'] as List).isNotEmpty) {
      await db.update(
        'settings',
        Map<String, dynamic>.from((allData['settings'] as List).first),
        where: 'id = ?',
        whereArgs: [1],
      );
    }
    
    // Import transactions (skip if already exists to avoid duplicates)
    if (allData['transactions'] != null) {
      for (var transaction in allData['transactions']) {
        try {
          await db.insert('transactions', Map<String, dynamic>.from(transaction));
        } catch (e) {
          // Skip duplicate
        }
      }
    }
  }

  // ==================== TRANSACTION OPERATIONS ====================

  /// Insert a new transaction
  Future<void> insertTransaction(AppTransaction transaction) async {
    final db = await database;
    await db.insert('transactions', transaction.toMap());
  }

  /// Get all transactions
  Future<List<AppTransaction>> getAllTransactions() async {
    final db = await database;
    final maps = await db.query('transactions', orderBy: 'date DESC');
    return maps.map((map) => AppTransaction.fromMap(map)).toList();
  }

  /// Get transactions by customer ID
  Future<List<AppTransaction>> getTransactionsByCustomerId(String customerId) async {
    final db = await database;
    final maps = await db.query(
      'transactions',
      where: 'customerId = ?',
      whereArgs: [customerId],
      orderBy: 'date DESC',
    );
    return maps.map((map) => AppTransaction.fromMap(map)).toList();
  }

  /// Get transactions by date range
  Future<List<AppTransaction>> getTransactionsByDateRange(DateTime start, DateTime end) async {
    final db = await database;
    final maps = await db.query(
      'transactions',
      where: 'date >= ? AND date <= ?',
      whereArgs: [start.toIso8601String(), end.toIso8601String()],
      orderBy: 'date DESC',
    );
    return maps.map((map) => AppTransaction.fromMap(map)).toList();
  }

  /// Get today's transactions
  Future<List<AppTransaction>> getTodaysTransactions() async {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));
    return getTransactionsByDateRange(startOfDay, endOfDay);
  }

  /// Get transactions by type
  Future<List<AppTransaction>> getTransactionsByType(TransactionType type) async {
    final db = await database;
    final maps = await db.query(
      'transactions',
      where: 'type = ?',
      whereArgs: [type.index],
      orderBy: 'date DESC',
    );
    return maps.map((map) => AppTransaction.fromMap(map)).toList();
  }

  /// Get accounting summary
  Future<Map<String, double>> getAccountingSummary() async {
    final db = await database;
    
    // Get all tickets to calculate proper profit
    final ticketMaps = await db.query('tickets');
    final tickets = ticketMaps.map((map) => Ticket.fromMap(map)).toList();
    
    // Calculate profit from all tickets (completed + cancelled)
    double totalProfit = 0;
    double totalTicketCost = 0;
    
    for (final ticket in tickets) {
      // Base cost is the ticket totalAmount (what agent paid to book)
      totalTicketCost += ticket.totalAmount;
      
      if (ticket.status == TicketStatus.completed || 
          ticket.status == TicketStatus.booked) {
        // Completed ticket: profit = amount paid - ticket cost
        // If customer paid more than ticket cost, that's profit
        final profit = ticket.paidAmount - ticket.totalAmount;
        if (profit > 0) {
          totalProfit += profit;
        }
      } else if (ticket.status == TicketStatus.cancelled) {
        // Cancelled ticket: profit = amount retained from refund
        // If refund given < paid amount, agent kept the difference
        final refundGiven = ticket.refundAmount;
        final amountRetained = ticket.paidAmount - refundGiven;
        if (amountRetained > 0) {
          totalProfit += amountRetained;
        }
      }
    }
    
    // Total Income = Total payments received (completed tickets only for earnings display)
    // But for accounting purposes, use totalProfit as the actual earnings
    final totalIncome = totalProfit + totalTicketCost;
    
    // Total Refunds = Sum of refund amounts for cancelled tickets
    final refundResult = await db.rawQuery(
      'SELECT SUM(refundAmount) as total FROM tickets WHERE status = ?',
      [TicketStatus.cancelled.index],
    );
    final totalRefunds = (refundResult.first['total'] as num?)?.toDouble() ?? 0.0;
    
    debugPrint('Debug: Accounting Summary - Total Income: ₹${totalIncome.toStringAsFixed(2)}, Ticket Cost: ₹${totalTicketCost.toStringAsFixed(2)}, Profit: ₹${totalProfit.toStringAsFixed(2)}, Refunds: ₹${totalRefunds.toStringAsFixed(2)}');
    
    return {
      'totalIncome': totalIncome,
      'totalTicketCost': totalTicketCost,
      'totalRefunds': totalRefunds,
      'netProfit': totalProfit, // This is the actual earnings
    };
  }

  /// Get today's accounting summary
  Future<Map<String, double>> getTodaysAccountingSummary() async {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));
    
    final db = await database;
    
    // Get today's tickets to calculate proper profit
    final ticketMaps = await db.query(
      'tickets',
      where: 'createdAt >= ? AND createdAt < ?',
      whereArgs: [startOfDay.toIso8601String(), endOfDay.toIso8601String()],
    );
    final tickets = ticketMaps.map((map) => Ticket.fromMap(map)).toList();
    
    // Calculate today's profit from tickets
    double todayProfit = 0;
    double todayTicketCost = 0;
    
    for (final ticket in tickets) {
      todayTicketCost += ticket.totalAmount;
      
      if (ticket.status == TicketStatus.completed || 
          ticket.status == TicketStatus.booked) {
        final profit = ticket.paidAmount - ticket.totalAmount;
        if (profit > 0) {
          todayProfit += profit;
        }
      } else if (ticket.status == TicketStatus.cancelled) {
        final refundGiven = ticket.refundAmount;
        final amountRetained = ticket.paidAmount - refundGiven;
        if (amountRetained > 0) {
          todayProfit += amountRetained;
        }
      }
    }
    
    final todayIncome = todayProfit + todayTicketCost;
    
    // Get today's refunds
    final refundResult = await db.rawQuery(
      'SELECT SUM(refundAmount) as total FROM tickets WHERE status = ? AND createdAt >= ? AND createdAt < ?',
      [TicketStatus.cancelled.index, startOfDay.toIso8601String(), endOfDay.toIso8601String()],
    );
    final todayRefunds = (refundResult.first['total'] as num?)?.toDouble() ?? 0.0;
    
    debugPrint('Debug: Today\'s Summary - Income: ₹${todayIncome.toStringAsFixed(2)}, Cost: ₹${todayTicketCost.toStringAsFixed(2)}, Profit: ₹${todayProfit.toStringAsFixed(2)}, Refunds: ₹${todayRefunds.toStringAsFixed(2)}');
    
    return {
      'todayIncome': todayIncome,
      'todayTicketCost': todayTicketCost,
      'todayRefunds': todayRefunds,
      'todayProfit': todayProfit,
    };
  }

  /// Get monthly accounting summary
  Future<Map<String, double>> getMonthlyAccountingSummary(int year, int month) async {
    final startOfMonth = DateTime(year, month, 1);
    final endOfMonth = DateTime(year, month + 1, 1);
    
    final db = await database;
    
    // Get monthly tickets to calculate proper profit
    final ticketMaps = await db.query(
      'tickets',
      where: 'createdAt >= ? AND createdAt < ?',
      whereArgs: [startOfMonth.toIso8601String(), endOfMonth.toIso8601String()],
    );
    final tickets = ticketMaps.map((map) => Ticket.fromMap(map)).toList();
    
    // Calculate profit from monthly tickets
    double totalProfit = 0;
    double totalTicketCost = 0;
    
    for (final ticket in tickets) {
      totalTicketCost += ticket.totalAmount;
      
      if (ticket.status == TicketStatus.completed || 
          ticket.status == TicketStatus.booked) {
        final profit = ticket.paidAmount - ticket.totalAmount;
        if (profit > 0) {
          totalProfit += profit;
        }
      } else if (ticket.status == TicketStatus.cancelled) {
        final refundGiven = ticket.refundAmount;
        final amountRetained = ticket.paidAmount - refundGiven;
        if (amountRetained > 0) {
          totalProfit += amountRetained;
        }
      }
    }
    
    final monthIncome = totalProfit + totalTicketCost;
    
    // Total refunds for the month
    final refundResult = await db.rawQuery(
      'SELECT SUM(refundAmount) as total FROM tickets WHERE status = ? AND createdAt >= ? AND createdAt < ?',
      [TicketStatus.cancelled.index, startOfMonth.toIso8601String(), endOfMonth.toIso8601String()],
    );
    final monthRefunds = (refundResult.first['total'] as num?)?.toDouble() ?? 0.0;
    
    debugPrint('Debug: Monthly Summary ($year-$month) - Income: ₹${monthIncome.toStringAsFixed(2)}, Cost: ₹${totalTicketCost.toStringAsFixed(2)}, Profit: ₹${totalProfit.toStringAsFixed(2)}, Refunds: ₹${monthRefunds.toStringAsFixed(2)}');
    
    return {
      'monthIncome': monthIncome,
      'monthTicketCost': totalTicketCost,
      'monthRefunds': monthRefunds,
      'monthProfit': totalProfit,
    };
  }

  /// Delete transaction
  Future<void> deleteTransaction(String id) async {
    final db = await database;
    await db.delete('transactions', where: 'id = ?', whereArgs: [id]);
  }

  /// Close database
  Future<void> close() async {
    final db = await database;
    await db.close();
    _database = null;
  }
}

