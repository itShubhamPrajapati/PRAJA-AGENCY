import 'dart:io';
import 'package:flutter/material.dart' show DateUtils;
import 'package:path_provider/path_provider.dart';
import 'package:intl/intl.dart';
import '../models/models.dart';

/// Service for automated daily backups of the database
/// Exports data to CSV files and saves to local storage
class BackupService {
  static BackupService? _instance;
  static BackupService get instance => _instance ??= BackupService._();
  
  BackupService._();

  /// Last backup date stored in memory
  DateTime? _lastBackupDate;

  /// Check if backup is needed (runs daily)
  Future<bool> shouldRunBackup() async {
    final now = DateTime.now();
    final lastBackup = _lastBackupDate;
    
    if (lastBackup == null) {
      return true;
    }
    
    // Check if it's a new day
    return !DateUtils.isSameDay(lastBackup, now);
  }

  /// Run daily backup if needed
  Future<BackupResult> runDailyBackup(List<Ticket> tickets, List<Customer> customers) async {
    if (!await shouldRunBackup()) {
      return BackupResult(success: false, message: 'Backup already run today');
    }

    return await createBackup(tickets, customers);
  }

  /// Create a full backup of tickets and customers to CSV
  Future<BackupResult> createBackup(List<Ticket> tickets, List<Customer> customers) async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final backupDir = Directory('${directory.path}/backups');
      
      // Create backup directory if it doesn't exist
      if (!await backupDir.exists()) {
        await backupDir.create(recursive: true);
      }

      final timestamp = DateFormat('yyyy-MM-dd_HHmmss').format(DateTime.now());

      // Backup tickets
      final ticketsFile = await _exportTicketsToCsv(tickets, backupDir.path, timestamp);
      
      // Backup customers
      final customersFile = await _exportCustomersToCsv(customers, backupDir.path, timestamp);

      _lastBackupDate = DateTime.now();

      return BackupResult(
        success: true,
        message: 'Backup completed successfully',
        ticketsFilePath: ticketsFile,
        customersFilePath: customersFile,
        backupDate: DateTime.now(),
      );
    } catch (e) {
      return BackupResult(success: false, message: 'Backup failed: $e');
    }
  }

  /// Export tickets to CSV file
  Future<String> _exportTicketsToCsv(List<Ticket> tickets, String directory, String timestamp) async {
    final filePath = '$directory/tickets_$timestamp.csv';
    final file = File(filePath);
    
    // CSV Header
    final buffer = StringBuffer();
    buffer.writeln('ID,Customer Name,PNR,From Station,To Station,Travel Date,Ticket Price,Paid Amount,Remaining Amount,Status,Booking ID,Created At');
    
    // Data rows
    for (final ticket in tickets) {
      buffer.writeln([
        _escapeCsv(ticket.id),
        _escapeCsv(ticket.customerName),
        _escapeCsv(ticket.pnrNumber),
        _escapeCsv(ticket.fromStation),
        _escapeCsv(ticket.toStation),
        DateFormat('yyyy-MM-dd').format(ticket.travelDate),
        ticket.totalAmount.toStringAsFixed(2),
        ticket.paidAmount.toStringAsFixed(2),
        ticket.remainingAmount.toStringAsFixed(2),
        ticket.status.name,
        _escapeCsv(ticket.bookingId),
        DateFormat('yyyy-MM-dd HH:mm:ss').format(ticket.createdAt),
      ].join(','));
    }
    
    await file.writeAsString(buffer.toString());
    return filePath;
  }

  /// Export customers to CSV file
  Future<String> _exportCustomersToCsv(List<Customer> customers, String directory, String timestamp) async {
    final filePath = '$directory/customers_$timestamp.csv';
    final file = File(filePath);
    
    // CSV Header
    final buffer = StringBuffer();
    buffer.writeln('ID,Name,Phone Number,Aadhar Number,Notes,Total Paid,Total Pending,Total Ticket Amount,Total Profit,Created At');
    
    // Data rows
    for (final customer in customers) {
      buffer.writeln([
        _escapeCsv(customer.id),
        _escapeCsv(customer.name),
        _escapeCsv(customer.phoneNumber),
        _escapeCsv(customer.notes),
        customer.totalPaid.toStringAsFixed(2),
        customer.totalPending.toStringAsFixed(2),
        customer.totalTicketAmount.toStringAsFixed(2),
        customer.totalProfit.toStringAsFixed(2),
        DateFormat('yyyy-MM-dd HH:mm:ss').format(customer.createdAt),
      ].join(','));
    }
    
    await file.writeAsString(buffer.toString());
    return filePath;
  }

  /// Escape special characters in CSV
  String _escapeCsv(String value) {
    if (value.contains(',') || value.contains('"') || value.contains('\n')) {
      return '"${value.replaceAll('"', '""')}"';
    }
    return value;
  }

  /// Get list of backup files
  Future<List<BackupFile>> getBackupFiles() async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final backupDir = Directory('${directory.path}/backups');
      
      if (!await backupDir.exists()) {
        return [];
      }

      final files = await backupDir.list().toList();
      final backupFiles = <BackupFile>[];

      for (final entity in files) {
        if (entity is File) {
          final path = entity.path;
          final name = path.split('/').last;
          final stat = await entity.stat();
          
          if (name.endsWith('.csv')) {
            backupFiles.add(BackupFile(
              name: name,
              path: path,
              size: stat.size,
              createdAt: stat.modified,
            ));
          }
        }
      }

      // Sort by date (newest first)
      backupFiles.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      
      return backupFiles;
    } catch (e) {
      return [];
    }
  }

  /// Delete old backup files (keep last 30 days)
  Future<int> cleanupOldBackups() async {
    try {
      final files = await getBackupFiles();
      final thirtyDaysAgo = DateTime.now().subtract(const Duration(days: 30));
      int deletedCount = 0;

      for (final file in files) {
        if (file.createdAt.isBefore(thirtyDaysAgo)) {
          await File(file.path).delete();
          deletedCount++;
        }
      }

      return deletedCount;
    } catch (e) {
      return 0;
    }
  }

  /// Get the latest backup info
  Future<BackupFile?> getLatestBackup() async {
    final files = await getBackupFiles();
    return files.isNotEmpty ? files.first : null;
  }

  /// Read backup file content
  Future<String?> readBackupFile(String path) async {
    try {
      final file = File(path);
      if (await file.exists()) {
        return await file.readAsString();
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  /// Delete a specific backup file
  Future<bool> deleteBackupFile(String path) async {
    try {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }
}

/// Result class for backup operations
class BackupResult {
  final bool success;
  final String message;
  final String? ticketsFilePath;
  final String? customersFilePath;
  final DateTime? backupDate;

  BackupResult({
    required this.success,
    required this.message,
    this.ticketsFilePath,
    this.customersFilePath,
    this.backupDate,
  });
}

/// Backup file info
class BackupFile {
  final String name;
  final String path;
  final int size;
  final DateTime createdAt;

  BackupFile({
    required this.name,
    required this.path,
    required this.size,
    required this.createdAt,
  });

  String get formattedSize {
    if (size < 1024) return '$size B';
    if (size < 1024 * 1024) return '${(size / 1024).toStringAsFixed(1)} KB';
    return '${(size / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}