import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'irctc_model.dart';

/// Local data source for IRCTC Wallet database operations
/// Handles all database CRUD operations for accounts and transactions
class IRCTCLocalDataSource {
  static final IRCTCLocalDataSource _instance = IRCTCLocalDataSource._internal();
  factory IRCTCLocalDataSource() => _instance;
  IRCTCLocalDataSource._internal();

  Database? _database;

  /// Get database instance
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  /// Initialize database with new tables for IRCTC Wallet
  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), 'irctc_wallet.db');
    
    return await openDatabase(
      path,
      version: 2,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  /// Create IRCTC Wallet tables
  Future<void> _onCreate(Database db, int version) async {
    // IRCTC Accounts table
    await db.execute('''
      CREATE TABLE irctc_accounts (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        booking_id TEXT,
        password TEXT,
        balance REAL NOT NULL DEFAULT 0,
        total_spent REAL NOT NULL DEFAULT 0,
        total_refund REAL NOT NULL DEFAULT 0,
        total_loss REAL NOT NULL DEFAULT 0,
        threshold REAL NOT NULL DEFAULT 1000,
        currency TEXT NOT NULL DEFAULT 'INR',
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,
        is_active INTEGER NOT NULL DEFAULT 1
      )
    ''');

    // IRCTC Transactions table
    await db.execute('''
      CREATE TABLE irctc_transactions (
        id TEXT PRIMARY KEY,
        account_id TEXT NOT NULL,
        type TEXT NOT NULL,
        amount REAL NOT NULL,
        reason TEXT NOT NULL,
        date INTEGER NOT NULL,
        ticket_id TEXT,
        previous_balance REAL NOT NULL,
        new_balance REAL NOT NULL,
        reference_number TEXT,
        notes TEXT,
        is_reversed INTEGER NOT NULL DEFAULT 0,
        reversed_by_transaction_id TEXT,
        created_at INTEGER NOT NULL,
        FOREIGN KEY (account_id) REFERENCES irctc_accounts(id)
      )
    ''');

    // Create indexes for performance
    await db.execute('CREATE INDEX idx_transactions_account_id ON irctc_transactions(account_id)');
    await db.execute('CREATE INDEX idx_transactions_date ON irctc_transactions(date)');
    await db.execute('CREATE INDEX idx_transactions_type ON irctc_transactions(type)');
    await db.execute('CREATE INDEX idx_transactions_ticket_id ON irctc_transactions(ticket_id)');
  }

  /// Upgrade database schema
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Add booking_id and password columns to irctc_accounts table
      try {
        await db.execute('ALTER TABLE irctc_accounts ADD COLUMN booking_id TEXT');
        await db.execute('ALTER TABLE irctc_accounts ADD COLUMN password TEXT');
      } catch (e) {
        // Columns might already exist, ignore error
      }
    }
  }

  // ==================== ACCOUNT OPERATIONS ====================

  /// Insert a new account
  Future<void> insertAccount(IRCTCAccount account) async {
    final db = await database;
    await db.insert(
      'irctc_accounts',
      account.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Get all accounts
  Future<List<IRCTCAccount>> getAllAccounts() async {
    final db = await database;
    final maps = await db.query('irctc_accounts', orderBy: 'name ASC');
    return maps.map((map) => IRCTCAccount.fromMap(map)).toList();
  }

  /// Get active accounts only
  Future<List<IRCTCAccount>> getActiveAccounts() async {
    final db = await database;
    final maps = await db.query(
      'irctc_accounts',
      where: 'is_active = ?',
      whereArgs: [1],
      orderBy: 'name ASC',
    );
    return maps.map((map) => IRCTCAccount.fromMap(map)).toList();
  }

  /// Get account by ID
  Future<IRCTCAccount?> getAccountById(String id) async {
    final db = await database;
    final maps = await db.query(
      'irctc_accounts',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isEmpty) return null;
    return IRCTCAccount.fromMap(maps.first);
  }

  /// Update account
  Future<void> updateAccount(IRCTCAccount account) async {
    final db = await database;
    await db.update(
      'irctc_accounts',
      account.toMap(),
      where: 'id = ?',
      whereArgs: [account.id],
    );
  }

  /// Delete account (soft delete - set is_active to false)
  Future<void> deactivateAccount(String id) async {
    final db = await database;
    await db.update(
      'irctc_accounts',
      {
        'is_active': 0,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Permanently delete account and all transactions
  Future<void> deleteAccount(String id) async {
    final db = await database;
    await db.transaction((txn) async {
      // Delete all transactions first
      await txn.delete(
        'irctc_transactions',
        where: 'account_id = ?',
        whereArgs: [id],
      );
      // Then delete the account
      await txn.delete(
        'irctc_accounts',
        where: 'id = ?',
        whereArgs: [id],
      );
    });
  }

  /// Get accounts below threshold
  Future<List<IRCTCAccount>> getAccountsBelowThreshold() async {
    final db = await database;
    final maps = await db.query(
      'irctc_accounts',
      where: 'is_active = ? AND balance < threshold',
      whereArgs: [1],
    );
    return maps.map((map) => IRCTCAccount.fromMap(map)).toList();
  }

  // ==================== TRANSACTION OPERATIONS ====================

  /// Insert a new transaction
  Future<void> insertTransaction(IRCTCTransaction transaction) async {
    final db = await database;
    await db.insert(
      'irctc_transactions',
      transaction.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Get transactions for an account
  Future<List<IRCTCTransaction>> getTransactionsByAccountId(
    String accountId, {
    int? limit,
    int? offset,
  }) async {
    final db = await database;
    final maps = await db.query(
      'irctc_transactions',
      where: 'account_id = ?',
      whereArgs: [accountId],
      orderBy: 'date DESC',
      limit: limit,
      offset: offset,
    );
    return maps.map((map) => IRCTCTransaction.fromMap(map)).toList();
  }

  /// Get transaction by ID
  Future<IRCTCTransaction?> getTransactionById(String id) async {
    final db = await database;
    final maps = await db.query(
      'irctc_transactions',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isEmpty) return null;
    return IRCTCTransaction.fromMap(maps.first);
  }

  /// Get transactions by ticket ID
  Future<List<IRCTCTransaction>> getTransactionsByTicketId(String ticketId) async {
    final db = await database;
    final maps = await db.query(
      'irctc_transactions',
      where: 'ticket_id = ?',
      whereArgs: [ticketId],
      orderBy: 'date DESC',
    );
    return maps.map((map) => IRCTCTransaction.fromMap(map)).toList();
  }

  /// Update transaction (for marking as reversed)
  Future<void> updateTransaction(IRCTCTransaction transaction) async {
    final db = await database;
    await db.update(
      'irctc_transactions',
      transaction.toMap(),
      where: 'id = ?',
      whereArgs: [transaction.id],
    );
  }

  /// Filter transactions with multiple criteria
  Future<List<IRCTCTransaction>> filterTransactions({
    required String accountId,
    DateTime? startDate,
    DateTime? endDate,
    List<IRCTCTransactionType>? types,
    double? minAmount,
    double? maxAmount,
    String? ticketId,
    bool includeReversed = true,
    int? limit,
    int? offset,
  }) async {
    final db = await database;
    List<String> whereClauses = ['account_id = ?'];
    List<dynamic> whereArgs = [accountId];

    if (startDate != null) {
      whereClauses.add('date >= ?');
      whereArgs.add(startDate.millisecondsSinceEpoch);
    }

    if (endDate != null) {
      whereClauses.add('date <= ?');
      whereArgs.add(endDate.millisecondsSinceEpoch);
    }

    if (types != null && types.isNotEmpty) {
      final typeValues = types.map((t) => t.value).toList();
      whereClauses.add('type IN (${typeValues.map((_) => '?').join(',')})');
      whereArgs.addAll(typeValues);
    }

    if (minAmount != null) {
      whereClauses.add('amount >= ?');
      whereArgs.add(minAmount);
    }

    if (maxAmount != null) {
      whereClauses.add('amount <= ?');
      whereArgs.add(maxAmount);
    }

    if (ticketId != null) {
      whereClauses.add('ticket_id = ?');
      whereArgs.add(ticketId);
    }

    if (!includeReversed) {
      whereClauses.add('is_reversed = 0');
    }

    final maps = await db.query(
      'irctc_transactions',
      where: whereClauses.join(' AND '),
      whereArgs: whereArgs,
      orderBy: 'date DESC',
      limit: limit,
      offset: offset,
    );
    return maps.map((map) => IRCTCTransaction.fromMap(map)).toList();
  }

  /// Search transactions by reason, notes, or reference
  Future<List<IRCTCTransaction>> searchTransactions(
    String accountId,
    String query, {
    int? limit,
    int? offset,
  }) async {
    final db = await database;
    final maps = await db.query(
      'irctc_transactions',
      where: 'account_id = ? AND (reason LIKE ? OR notes LIKE ? OR reference_number LIKE ?)',
      whereArgs: [accountId, '%$query%', '%$query%', '%$query%'],
      orderBy: 'date DESC',
      limit: limit,
      offset: offset,
    );
    return maps.map((map) => IRCTCTransaction.fromMap(map)).toList();
  }

  /// Get transaction count for an account
  Future<int> getTransactionCount(String accountId) async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM irctc_transactions WHERE account_id = ?',
      [accountId],
    );
    return result.first['count'] as int;
  }

  /// Get total credit amount for an account in a date range
  Future<double> getTotalCredit(String accountId, {DateTime? start, DateTime? end}) async {
    final db = await database;
    List<String> whereClauses = ['account_id = ? AND type = ?'];
    List<dynamic> whereArgs = [accountId, 'credit'];

    if (start != null) {
      whereClauses.add('date >= ?');
      whereArgs.add(start.millisecondsSinceEpoch);
    }
    if (end != null) {
      whereClauses.add('date <= ?');
      whereArgs.add(end.millisecondsSinceEpoch);
    }

    final result = await db.rawQuery(
      'SELECT SUM(amount) as total FROM irctc_transactions WHERE ${whereClauses.join(' AND ')}',
      whereArgs,
    );
    return (result.first['total'] as num?)?.toDouble() ?? 0.0;
  }

  /// Get total debit amount for an account in a date range
  Future<double> getTotalDebit(String accountId, {DateTime? start, DateTime? end}) async {
    final db = await database;
    List<String> whereClauses = ['account_id = ? AND type = ?'];
    List<dynamic> whereArgs = [accountId, 'debit'];

    if (start != null) {
      whereClauses.add('date >= ?');
      whereArgs.add(start.millisecondsSinceEpoch);
    }
    if (end != null) {
      whereClauses.add('date <= ?');
      whereArgs.add(end.millisecondsSinceEpoch);
    }

    final result = await db.rawQuery(
      'SELECT SUM(amount) as total FROM irctc_transactions WHERE ${whereClauses.join(' AND ')}',
      whereArgs,
    );
    return (result.first['total'] as num?)?.toDouble() ?? 0.0;
  }

  /// Get transactions for a specific date
  Future<List<IRCTCTransaction>> getTransactionsByDate(
    String accountId,
    DateTime date,
  ) async {
    final db = await database;
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));
    
    final maps = await db.query(
      'irctc_transactions',
      where: 'account_id = ? AND date >= ? AND date < ?',
      whereArgs: [
        accountId,
        startOfDay.millisecondsSinceEpoch,
        endOfDay.millisecondsSinceEpoch,
      ],
      orderBy: 'date DESC',
    );
    return maps.map((map) => IRCTCTransaction.fromMap(map)).toList();
  }

  /// Get daily totals for a date range
  Future<Map<DateTime, double>> getDailyTotals(
    String accountId,
    DateTime start,
    DateTime end,
  ) async {
    final db = await database;
    final maps = await db.rawQuery('''
      SELECT date, SUM(amount) as total 
      FROM irctc_transactions 
      WHERE account_id = ? AND date >= ? AND date < ?
      GROUP BY date / 86400000
      ORDER BY date ASC
    ''', [accountId, start.millisecondsSinceEpoch, end.millisecondsSinceEpoch]);

    final result = <DateTime, double>{};
    for (final map in maps) {
      final timestamp = map['date'] as int;
      final date = DateTime.fromMillisecondsSinceEpoch(timestamp);
      final dateKey = DateTime(date.year, date.month, date.day);
      result[dateKey] = (map['total'] as num).toDouble();
    }
    return result;
  }

  /// Close database connection
  Future<void> close() async {
    final db = await database;
    await db.close();
    _database = null;
  }
}
