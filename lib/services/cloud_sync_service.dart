import 'package:flutter/foundation.dart';
import '../models/models.dart';

/// Interface for synchronizing local data with a cloud backend
abstract class CloudSyncInterface {
  /// Synchronize all local offline data to the cloud
  Future<void> syncData();
  
  /// Sync a specific customer record
  Future<void> syncCustomer(Customer customer);
  
  /// Sync a specific ticket record
  Future<void> syncTicket(Ticket ticket);
  
  /// Sync a specific payment record
  Future<void> syncPayment(Payment payment);
  
  /// Sync analytics or ledger data
  Future<void> syncLedger();
}

/// A mock implementation of CloudSyncInterface that simulates cloud syncing via debug prints.
/// Later, this can be swapped with FirebaseCloudSyncService or SupabaseCloudSyncService.
class MockCloudSyncService implements CloudSyncInterface {
  static final MockCloudSyncService _instance = MockCloudSyncService._internal();
  factory MockCloudSyncService() => _instance;
  MockCloudSyncService._internal();

  @override
  Future<void> syncData() async {
    debugPrint('[MockCloudSync] Initializing full data sync to cloud backend...');
    await Future.delayed(const Duration(seconds: 2));
    debugPrint('[MockCloudSync] Full data sync completed successfully.');
  }

  @override
  Future<void> syncCustomer(Customer customer) async {
    debugPrint('[MockCloudSync] Syncing Customer to cloud: ${customer.id} (${customer.name})');
    await Future.delayed(const Duration(milliseconds: 500));
    debugPrint('[MockCloudSync] Customer ${customer.name} synced successfully.');
  }

  @override
  Future<void> syncTicket(Ticket ticket) async {
    debugPrint('[MockCloudSync] Syncing Ticket to cloud: ${ticket.id} (${ticket.pnrNumber})');
    await Future.delayed(const Duration(milliseconds: 500));
    debugPrint('[MockCloudSync] Ticket PNR ${ticket.pnrNumber} synced successfully.');
  }

  @override
  Future<void> syncPayment(Payment payment) async {
    debugPrint('[MockCloudSync] Syncing Payment to cloud: ₹${payment.amount} for ticket ${payment.ticketId}');
    await Future.delayed(const Duration(milliseconds: 300));
    debugPrint('[MockCloudSync] Payment synced successfully.');
  }
  
  @override
  Future<void> syncLedger() async {
    debugPrint('[MockCloudSync] Syncing automated Ledger calculations to cloud...');
    await Future.delayed(const Duration(seconds: 1));
    debugPrint('[MockCloudSync] Ledger successfully synced.');
  }
}
