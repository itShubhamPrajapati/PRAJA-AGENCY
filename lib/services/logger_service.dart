import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:intl/intl.dart';

/// Log levels for categorizing log messages
enum LogLevel {
  debug,
  info,
  warning,
  error,
  fatal,
}

/// Categories for organizing logs
enum LogCategory {
  general,
  database,
  network,
  payment,
  ticket,
  customer,
  notification,
  ui,
  analytics,
  security,
}

/// Logger service for comprehensive application logging
/// Provides structured logging with file persistence and error tracking
class LoggerService {
  static final LoggerService _instance = LoggerService._internal();
  factory LoggerService() => _instance;
  LoggerService._internal();
  
  // Log file configuration
  static const String _logFileName = 'app_logs.json';
  static const int _maxLogFileSize = 5 * 1024 * 1024; // 5MB
  static const int _maxLogEntries = 1000;
  
  // In-memory log buffer for quick access
  final List<LogEntry> _logBuffer = [];
  
  // Log listeners for real-time updates
  final List<void Function(LogEntry)> _listeners = [];
  
  // Error tracking
  int _errorCount = 0;
  int _warningCount = 0;
  
  /// Initialize the logger service
  Future<void> initialize() async {
    // Load existing logs from file
    await _loadLogsFromFile();
    
    // Log app startup
    info('LoggerService initialized', category: LogCategory.general);
  }
  
  /// Add a log listener
  void addListener(void Function(LogEntry) listener) {
    _listeners.add(listener);
  }
  
  /// Remove a log listener
  void removeListener(void Function(LogEntry) listener) {
    _listeners.remove(listener);
  }
  
  /// Log a debug message
  void debug(String message, {
    dynamic data,
    LogCategory category = LogCategory.general,
    String? method,
    String? filePath,
    int? lineNumber,
  }) {
    _log(LogLevel.debug, message, 
      data: data, 
      category: category, 
      method: method,
      filePath: filePath,
      lineNumber: lineNumber,
    );
  }
  
  /// Log an info message
  void info(String message, {
    dynamic data,
    LogCategory category = LogCategory.general,
    String? method,
    String? filePath,
    int? lineNumber,
  }) {
    _log(LogLevel.info, message, 
      data: data, 
      category: category, 
      method: method,
      filePath: filePath,
      lineNumber: lineNumber,
    );
  }
  
  /// Log a warning message
  void warning(String message, {
    dynamic data,
    LogCategory category = LogCategory.general,
    String? method,
    String? filePath,
    int? lineNumber,
  }) {
    _log(LogLevel.warning, message, 
      data: data, 
      category: category, 
      method: method,
      filePath: filePath,
      lineNumber: lineNumber,
    );
  }
  
  /// Log an error message
  void error(String message, {
    dynamic data,
    LogCategory category = LogCategory.general,
    String? method,
    String? filePath,
    int? lineNumber,
    Object? error,
    StackTrace? stackTrace,
  }) {
    _log(LogLevel.error, message, 
      data: data, 
      category: category, 
      method: method,
      filePath: filePath,
      lineNumber: lineNumber,
      error: error,
      stackTrace: stackTrace,
    );
  }
  
  /// Log a fatal error message
  void fatal(String message, {
    dynamic data,
    LogCategory category = LogCategory.general,
    String? method,
    String? filePath,
    int? lineNumber,
    Object? error,
    StackTrace? stackTrace,
  }) {
    _log(LogLevel.fatal, message, 
      data: data, 
      category: category, 
      method: method,
      filePath: filePath,
      lineNumber: lineNumber,
      error: error,
      stackTrace: stackTrace,
    );
  }
  
  /// Core logging method
  void _log(
    LogLevel level,
    String message, {
    dynamic data,
    required LogCategory category,
    String? method,
    String? filePath,
    int? lineNumber,
    Object? error,
    StackTrace? stackTrace,
  }) {
    // Update error/warning counts
    if (level == LogLevel.error || level == LogLevel.fatal) {
      _errorCount++;
    } else if (level == LogLevel.warning) {
      _warningCount++;
    }
    
    // Create log entry
    final entry = LogEntry(
      timestamp: DateTime.now(),
      level: level,
      category: category,
      message: message,
      data: data,
      method: method,
      filePath: filePath,
      lineNumber: lineNumber,
      error: error?.toString(),
      stackTrace: stackTrace?.toString(),
    );
    
    // Add to buffer
    _logBuffer.insert(0, entry);
    
    // Trim buffer if needed
    if (_logBuffer.length > _maxLogEntries) {
      _logBuffer.removeRange(_maxLogEntries, _logBuffer.length);
    }
    
    // Notify listeners
    for (final listener in _listeners) {
      listener(entry);
    }
    
    // Print to console in debug mode
    if (kDebugMode) {
      _printToConsole(entry);
    }
    
    // Persist to file (async, don't await)
    _persistLog(entry);
  }
  
  /// Print log entry to console with color coding
  void _printToConsole(LogEntry entry) {
    final timestamp = DateFormat('HH:mm:ss.SSS').format(entry.timestamp);
    final levelStr = entry.level.name.toUpperCase().padRight(7);
    final categoryStr = entry.category.name.toUpperCase().padRight(12);
    
    String prefix = '[$timestamp] $levelStr $categoryStr';
    
    switch (entry.level) {
      case LogLevel.debug:
        debugPrint('$prefix ${entry.message}');
        break;
      case LogLevel.info:
        debugPrint('$prefix ${entry.message}');
        break;
      case LogLevel.warning:
        debugPrint('$prefix ⚠️ ${entry.message}');
        break;
      case LogLevel.error:
      case LogLevel.fatal:
        debugPrint('$prefix ❌ ${entry.message}');
        if (entry.error != null) {
          debugPrint('   Error: ${entry.error}');
        }
        if (entry.stackTrace != null && kDebugMode) {
          debugPrint('   Stack: ${entry.stackTrace}');
        }
        break;
    }
    
    if (entry.data != null) {
      debugPrint('   Data: ${entry.data}');
    }
  }
  
  /// Persist log entry to file
  Future<void> _persistLog(LogEntry entry) async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final file = File('${directory.path}/$_logFileName');
      
      // Check file size
      if (await file.exists()) {
        final size = await file.length();
        if (size > _maxLogFileSize) {
          // Rotate logs
          await _rotateLogs(file);
        }
      }
      
      // Append to file
      final entryJson = jsonEncode(entry.toJson());
      await file.writeAsString('$entryJson\n', mode: FileMode.append);
    } catch (e) {
      // Silently fail - don't crash the app for logging errors
      debugPrint('Failed to persist log: $e');
    }
  }
  
  /// Rotate logs when file gets too large
  Future<void> _rotateLogs(File currentFile) async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
      final archiveFile = File('${directory.path}/logs_$timestamp.json');
      
      // Archive current file
      await currentFile.rename(archiveFile.path);
      
      // Clean up old archives (keep last 5)
      final files = directory.listSync()
          .whereType<File>()
          .where((f) => f.path.contains('logs_') && f.path.endsWith('.json'))
          .toList()
        ..sort((a, b) => b.path.compareTo(a.path));
      
      if (files.length > 5) {
        for (var i = 5; i < files.length; i++) {
          await files[i].delete();
        }
      }
    } catch (e) {
      debugPrint('Failed to rotate logs: $e');
    }
  }
  
  /// Load logs from file on startup
  Future<void> _loadLogsFromFile() async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final file = File('${directory.path}/$_logFileName');
      
      if (await file.exists()) {
        final lines = await file.readAsLines();
        final entries = lines
            .map((line) => LogEntry.fromJson(jsonDecode(line)))
            .toList();
        
        // Add to buffer (most recent first)
        _logBuffer.addAll(entries.reversed.take(_maxLogEntries));
      }
    } catch (e) {
      debugPrint('Failed to load logs: $e');
    }
  }
  
  /// Get all log entries
  List<LogEntry> get logs => List.unmodifiable(_logBuffer);
  
  /// Get logs filtered by level
  List<LogEntry> getLogsByLevel(LogLevel level) {
    return _logBuffer.where((entry) => entry.level == level).toList();
  }
  
  /// Get logs filtered by category
  List<LogEntry> getLogsByCategory(LogCategory category) {
    return _logBuffer.where((entry) => entry.category == category).toList();
  }
  
  /// Get logs within a date range
  List<LogEntry> getLogsByDateRange(DateTime start, DateTime end) {
    return _logBuffer.where((entry) => 
      entry.timestamp.isAfter(start) && entry.timestamp.isBefore(end)
    ).toList();
  }
  
  /// Get error count
  int get errorCount => _errorCount;
  
  /// Get warning count
  int get warningCount => _warningCount;
  
  /// Get recent errors
  List<LogEntry> get recentErrors => 
      _logBuffer.where((e) => e.level == LogLevel.error || e.level == LogLevel.fatal).take(10).toList();
  
  /// Clear all logs
  Future<void> clearLogs() async {
    _logBuffer.clear();
    _errorCount = 0;
    _warningCount = 0;
    
    try {
      final directory = await getApplicationDocumentsDirectory();
      final file = File('${directory.path}/$_logFileName');
      if (await file.exists()) {
        await file.delete();
      }
    } catch (e) {
      debugPrint('Failed to clear logs: $e');
    }
    
    info('Logs cleared', category: LogCategory.general);
  }
  
  /// Export logs to string
  String exportLogs() {
    return _logBuffer.map((e) => jsonEncode(e.toJson())).join('\n');
  }
  
  /// Log payment operation
  void logPayment({
    required String operation,
    required String paymentId,
    required double amount,
    required bool success,
    String? error,
    Map<String, dynamic>? details,
  }) {
    _log(
      success ? LogLevel.info : LogLevel.error,
      'Payment $operation: $paymentId, Amount: ₹${amount.toStringAsFixed(2)}',
      category: LogCategory.payment,
      data: {
        'operation': operation,
        'paymentId': paymentId,
        'amount': amount,
        'success': success,
        'error': error,
        ...?details,
      },
    );
  }
  
  /// Log ticket operation
  void logTicket({
    required String operation,
    required String ticketId,
    String? pnrNumber,
    required bool success,
    String? error,
    Map<String, dynamic>? details,
  }) {
    _log(
      success ? LogLevel.info : LogLevel.error,
      'Ticket $operation: $ticketId ${pnrNumber != null ? "(PNR: $pnrNumber)" : ""}',
      category: LogCategory.ticket,
      data: {
        'operation': operation,
        'ticketId': ticketId,
        'pnrNumber': pnrNumber,
        'success': success,
        'error': error,
        ...?details,
      },
    );
  }
  
  /// Log refund operation
  void logRefund({
    required String ticketId,
    required double refundAmount,
    required double profitLoss,
    required bool success,
    String? error,
  }) {
    _log(
      success ? LogLevel.info : LogLevel.error,
      'Refund processed: Ticket $ticketId, Amount: ₹${refundAmount.toStringAsFixed(2)}, P/L: ₹${profitLoss.toStringAsFixed(2)}',
      category: LogCategory.payment,
      data: {
        'ticketId': ticketId,
        'refundAmount': refundAmount,
        'profitLoss': profitLoss,
        'success': success,
        'error': error,
      },
    );
  }
  
  /// Log database operation
  void logDatabase({
    required String operation,
    required String table,
    required String id,
    required bool success,
    String? error,
    Duration? duration,
  }) {
    _log(
      success ? LogLevel.debug : LogLevel.error,
      'Database $operation on $table: $id',
      category: LogCategory.database,
      data: {
        'operation': operation,
        'table': table,
        'id': id,
        'success': success,
        'error': error,
        'durationMs': duration?.inMilliseconds,
      },
    );
  }
}

/// Log entry model
class LogEntry {
  final DateTime timestamp;
  final LogLevel level;
  final LogCategory category;
  final String message;
  final dynamic data;
  final String? method;
  final String? filePath;
  final int? lineNumber;
  final String? error;
  final String? stackTrace;
  
  LogEntry({
    required this.timestamp,
    required this.level,
    required this.category,
    required this.message,
    this.data,
    this.method,
    this.filePath,
    this.lineNumber,
    this.error,
    this.stackTrace,
  });
  
  Map<String, dynamic> toJson() {
    return {
      'timestamp': timestamp.toIso8601String(),
      'level': level.index,
      'category': category.index,
      'message': message,
      'data': data != null ? data.toString() : null,
      'method': method,
      'filePath': filePath,
      'lineNumber': lineNumber,
      'error': error,
      'stackTrace': stackTrace,
    };
  }
  
  factory LogEntry.fromJson(Map<String, dynamic> json) {
    return LogEntry(
      timestamp: DateTime.parse(json['timestamp'] as String),
      level: LogLevel.values[json['level'] as int],
      category: LogCategory.values[json['category'] as int],
      message: json['message'] as String,
      data: json['data'],
      method: json['method'] as String?,
      filePath: json['filePath'] as String?,
      lineNumber: json['lineNumber'] as int?,
      error: json['error'] as String?,
      stackTrace: json['stackTrace'] as String?,
    );
  }
}

/// Global logger instance
final logger = LoggerService();
