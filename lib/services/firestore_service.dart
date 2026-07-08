import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../models/customer.dart';
import '../models/ticket.dart';
import '../models/wallet_transaction.dart';
import '../models/booking_id.dart';
import '../models/payment.dart';
import '../providers/app_provider.dart';
import '../services/database_service.dart';
import 'encryption_service.dart';

class FirestoreService {
  final _encryptionService = EncryptionService();

  String get _uid {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      throw Exception('User must be logged in to sync data.');
    }
    return uid;
  }

  Future<void> syncCustomer(Customer customer) async {
    final data = customer.toMap();
    final encryptedData = _encryptionService.encryptCustomerData(data);
    await FirebaseFirestore.instance
        .collection('users')
        .doc(_uid)
        .collection('customers')
        .doc(customer.id)
        .set(encryptedData, SetOptions(merge: true));
  }

  Future<void> syncTicket(Ticket ticket) async {
    final data = ticket.toMap();
    final encryptedData = _encryptionService.encryptTicketData(data);
    await FirebaseFirestore.instance
        .collection('users')
        .doc(_uid)
        .collection('tickets')
        .doc(ticket.id)
        .set(encryptedData, SetOptions(merge: true));
  }

  Future<void> syncWalletTransaction(WalletTransaction transaction) async {
    final data = transaction.toMap();
    final encryptedData = _encryptionService.encryptWalletTransactionData(data);
    await FirebaseFirestore.instance
        .collection('users')
        .doc(_uid)
        .collection('wallet_transactions')
        .doc(transaction.id)
        .set(encryptedData, SetOptions(merge: true));
  }

  Future<List<Customer>> fetchAllCustomers() async {
    final snapshot = await FirebaseFirestore.instance
        .collection('users')
        .doc(_uid)
        .collection('customers')
        .get();
    return snapshot.docs.map((doc) {
      final data = Map<String, dynamic>.from(doc.data());
      data['id'] = doc.id;
      final decryptedData = _encryptionService.decryptCustomerData(data);
      return Customer.fromMap(decryptedData);
    }).toList();
  }

  Future<List<Ticket>> fetchAllTickets() async {
    final snapshot = await FirebaseFirestore.instance
        .collection('users')
        .doc(_uid)
        .collection('tickets')
        .get();
    return snapshot.docs.map((doc) {
      final data = Map<String, dynamic>.from(doc.data());
      data['id'] = doc.id;
      final decryptedData = _encryptionService.decryptTicketData(data);
      return Ticket.fromMap(decryptedData);
    }).toList();
  }

  Future<List<WalletTransaction>> fetchAllWalletTransactions() async {
    final snapshot = await FirebaseFirestore.instance
        .collection('users')
        .doc(_uid)
        .collection('wallet_transactions')
        .get();
    return snapshot.docs.map((doc) {
      final data = Map<String, dynamic>.from(doc.data());
      data['id'] = doc.id;
      final decryptedData = _encryptionService.decryptWalletTransactionData(
        data,
      );
      return WalletTransaction.fromMap(decryptedData);
    }).toList();
  }

  Future<void> syncBookingId(BookingId bookingId) async {
    final data = bookingId.toMap();
    await FirebaseFirestore.instance
        .collection('users')
        .doc(_uid)
        .collection('booking_ids')
        .doc(bookingId.id)
        .set(data, SetOptions(merge: true));
  }

  Future<void> syncPayment(Payment payment) async {
    final data = payment.toMap();
    final encryptedData = _encryptionService.encryptPaymentData(data);
    await FirebaseFirestore.instance
        .collection('users')
        .doc(_uid)
        .collection('payments')
        .doc(payment.id)
        .set(encryptedData, SetOptions(merge: true));
  }

  Future<List<Payment>> fetchAllPayments() async {
    final snapshot = await FirebaseFirestore.instance
        .collection('users')
        .doc(_uid)
        .collection('payments')
        .get();
    return snapshot.docs.map((doc) {
      final data = Map<String, dynamic>.from(doc.data());
      data['id'] = doc.id;
      final decryptedData = _encryptionService.decryptPaymentData(data);
      return Payment.fromMap(decryptedData);
    }).toList();
  }

  Future<List<BookingId>> fetchAllBookingIds() async {
    final snapshot = await FirebaseFirestore.instance
        .collection('users')
        .doc(_uid)
        .collection('booking_ids')
        .get();
    return snapshot.docs.map((doc) {
      final data = Map<String, dynamic>.from(doc.data());
      data['id'] = doc.id;
      return BookingId.fromMap(data);
    }).toList();
  }

  Future<TicketsPageResult> fetchTicketsPage({
    DocumentSnapshot? lastDocument,
    int limit = 20,
  }) async {
    var query = FirebaseFirestore.instance
        .collection('users')
        .doc(_uid)
        .collection('tickets')
        .orderBy('createdAt', descending: true)
        .limit(limit);

    if (lastDocument != null) {
      query = query.startAfterDocument(lastDocument);
    }

    final snapshot = await query.get();

    final tickets = snapshot.docs.map((doc) {
      final data = Map<String, dynamic>.from(doc.data());
      data['id'] = doc.id;
      final decryptedData = _encryptionService.decryptTicketData(data);
      return Ticket.fromMap(decryptedData);
    }).toList();

    final newLastDocument = snapshot.docs.isNotEmpty
        ? snapshot.docs.last
        : null;

    return TicketsPageResult(
      tickets: tickets,
      lastDocument: newLastDocument,
      hasMore: snapshot.docs.length >= limit,
    );
  }

  Future<CustomersPageResult> fetchCustomersPage({
    DocumentSnapshot? lastDocument,
    int limit = 20,
  }) async {
    var query = FirebaseFirestore.instance
        .collection('users')
        .doc(_uid)
        .collection('customers')
        .orderBy('createdAt', descending: true)
        .limit(limit);

    if (lastDocument != null) {
      query = query.startAfterDocument(lastDocument);
    }

    final snapshot = await query.get();

    final customers = snapshot.docs.map((doc) {
      final data = Map<String, dynamic>.from(doc.data());
      data['id'] = doc.id;
      final decryptedData = _encryptionService.decryptCustomerData(data);
      return Customer.fromMap(decryptedData);
    }).toList();

    final newLastDocument = snapshot.docs.isNotEmpty
        ? snapshot.docs.last
        : null;

    return CustomersPageResult(
      customers: customers,
      lastDocument: newLastDocument,
      hasMore: snapshot.docs.length >= limit,
    );
  }
}

class TicketsPageResult {
  final List<Ticket> tickets;
  final DocumentSnapshot? lastDocument;
  final bool hasMore;

  TicketsPageResult({
    required this.tickets,
    this.lastDocument,
    this.hasMore = false,
  });
}

class CustomersPageResult {
  final List<Customer> customers;
  final DocumentSnapshot? lastDocument;
  final bool hasMore;

  CustomersPageResult({
    required this.customers,
    this.lastDocument,
    this.hasMore = false,
  });
}

// ==================== REAL-TIME LISTENERS ====================

void attachRealtimeListeners({
  required AppProvider provider,
  required DatabaseService dbService,
}) {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) {
    debugPrint('❌ REAL-TIME: No user logged in');
    return;
  }

  debugPrint('🚀 REAL-TIME: Initializing for user: $uid');

  final encryptionService = EncryptionService();

  final ticketsRef = FirebaseFirestore.instance
      .collection('users')
      .doc(uid)
      .collection('tickets');

  final customersRef = FirebaseFirestore.instance
      .collection('users')
      .doc(uid)
      .collection('customers');

  final walletRef = FirebaseFirestore.instance
      .collection('users')
      .doc(uid)
      .collection('wallet_transactions');

  final bookingIdsRef = FirebaseFirestore.instance
      .collection('users')
      .doc(uid)
      .collection('booking_ids');

  final paymentsRef = FirebaseFirestore.instance
      .collection('users')
      .doc(uid)
      .collection('payments');

  debugPrint('📡 REAL-TIME: Setting up Tickets listener...');
  ticketsRef.snapshots().listen((snapshot) async {
    debugPrint(
      '📡 FIREBASE: Received ${snapshot.docChanges.length} ticket changes',
    );
    for (var change in snapshot.docChanges) {
      debugPrint(
        '🔍 TICKET CHANGE: ${change.type.name} for ID: ${change.doc.id}',
      );
      try {
        if (change.type == DocumentChangeType.added ||
            change.type == DocumentChangeType.modified) {
          var data = Map<String, dynamic>.from(change.doc.data()!);
          data['id'] = change.doc.id;
          final decrypted = encryptionService.decryptTicketData(data);
          final ticket = Ticket.fromMap(decrypted);
          debugPrint('💾 SAVING TICKET TO HIVE: ${ticket.id}');
          await dbService.insertTicket(ticket, syncToCloud: false);
          debugPrint('✅ TICKET SAVED TO HIVE: ${ticket.id}');
          provider.syncTicketToMemory(ticket);
          debugPrint('🔄 UI UPDATED with ticket: ${ticket.id}');
        } else if (change.type == DocumentChangeType.removed) {
          debugPrint('🗑️ DELETING TICKET: ${change.doc.id}');
          await dbService.deleteTicket(change.doc.id, syncToCloud: false);
          debugPrint('✅ TICKET DELETED FROM HIVE: ${change.doc.id}');
          provider.removeTicketFromMemory(change.doc.id);
          debugPrint('🔄 UI UPDATED - ticket removed: ${change.doc.id}');
        }
      } catch (e) {
        debugPrint('❌ SYNC CRASH on Ticket ${change.doc.id}: $e');
      }
    }
  });

  debugPrint('📡 REAL-TIME: Setting up Customers listener...');
  customersRef.snapshots().listen((snapshot) async {
    for (var change in snapshot.docChanges) {
      try {
        if (change.type == DocumentChangeType.added ||
            change.type == DocumentChangeType.modified) {
          var data = Map<String, dynamic>.from(change.doc.data()!);
          data['id'] = change.doc.id;
          final decrypted = encryptionService.decryptCustomerData(data);
          final customer = Customer.fromMap(decrypted);
          debugPrint('💾 SAVING CUSTOMER TO HIVE: ${customer.id}');
          await dbService.insertCustomer(customer, syncToCloud: false);
          debugPrint('✅ CUSTOMER SAVED TO HIVE: ${customer.id}');
          provider.syncCustomerToMemory(customer);
          debugPrint('🔄 UI UPDATED with customer: ${customer.id}');
        } else if (change.type == DocumentChangeType.removed) {
          debugPrint('🗑️ DELETING CUSTOMER: ${change.doc.id}');
          await dbService.deleteCustomer(change.doc.id, syncToCloud: false);
          debugPrint('✅ CUSTOMER DELETED FROM HIVE: ${change.doc.id}');
          provider.removeCustomerFromMemory(change.doc.id);
          debugPrint('🔄 UI UPDATED - customer removed: ${change.doc.id}');
        }
      } catch (e) {
        debugPrint('❌ SYNC CRASH on Customer ${change.doc.id}: $e');
      }
    }
  });

  debugPrint('📡 REAL-TIME: Setting up Wallet listener...');
  walletRef.snapshots().listen((snapshot) async {
    for (var change in snapshot.docChanges) {
      try {
        if (change.type == DocumentChangeType.added ||
            change.type == DocumentChangeType.modified) {
          var data = Map<String, dynamic>.from(change.doc.data()!);
          data['id'] = change.doc.id;
          final decrypted = encryptionService.decryptWalletTransactionData(
            data,
          );
          final walletTx = WalletTransaction.fromMap(decrypted);
          debugPrint('💾 SAVING WALLET TO HIVE: ${walletTx.id}');
          await dbService.insertWalletTransaction(walletTx, syncToCloud: false);
          debugPrint('✅ WALLET SAVED TO HIVE: ${walletTx.id}');
          provider.syncWalletTransactionToMemory(walletTx);
          debugPrint('🔄 UI UPDATED with wallet: ${walletTx.id}');
        } else if (change.type == DocumentChangeType.removed) {
          debugPrint('🗑️ DELETING WALLET: ${change.doc.id}');
          await dbService.deleteWalletTransaction(
            change.doc.id,
            syncToCloud: false,
          );
          debugPrint('✅ WALLET DELETED FROM HIVE: ${change.doc.id}');
          provider.removeWalletTransactionFromMemory(change.doc.id);
          debugPrint('🔄 UI UPDATED - wallet removed: ${change.doc.id}');
        }
      } catch (e) {
        debugPrint('❌ SYNC CRASH on Wallet ${change.doc.id}: $e');
      }
    }
  });

  debugPrint('📡 REAL-TIME: Setting up BookingIds listener...');
  bookingIdsRef.snapshots().listen((snapshot) async {
    for (var change in snapshot.docChanges) {
      try {
        if (change.type == DocumentChangeType.added ||
            change.type == DocumentChangeType.modified) {
          var data = Map<String, dynamic>.from(change.doc.data()!);
          data['id'] = change.doc.id;
          final bookingId = BookingId.fromMap(data);
          debugPrint('💾 SAVING BOOKING ID TO HIVE: ${bookingId.id}');
          await dbService.insertBookingId(bookingId, syncToCloud: false);
          debugPrint('✅ BOOKING ID SAVED TO HIVE: ${bookingId.id}');
          provider.syncBookingIdToMemory(bookingId);
          debugPrint('🔄 UI UPDATED with bookingId: ${bookingId.id}');
        } else if (change.type == DocumentChangeType.removed) {
          debugPrint('🗑️ DELETING BOOKING ID: ${change.doc.id}');
          await dbService.deleteBookingId(change.doc.id, syncToCloud: false);
          debugPrint('✅ BOOKING ID DELETED FROM HIVE: ${change.doc.id}');
          provider.removeBookingId(change.doc.id);
          debugPrint('🔄 UI UPDATED - bookingId removed: ${change.doc.id}');
        }
      } catch (e) {
        debugPrint('❌ SYNC CRASH on BookingId ${change.doc.id}: $e');
      }
    }
  });

  debugPrint('📡 REAL-TIME: Setting up Payments/Khata listener...');
  paymentsRef.snapshots().listen((snapshot) async {
    for (var change in snapshot.docChanges) {
      try {
        if (change.type == DocumentChangeType.added ||
            change.type == DocumentChangeType.modified) {
          var data = Map<String, dynamic>.from(change.doc.data()!);
          data['id'] = change.doc.id;
          final payment = Payment.fromMap(data);
          debugPrint('💾 SAVING PAYMENT TO HIVE: ${payment.id}');
          await dbService.insertPayment(payment, syncToCloud: false);
          debugPrint('✅ PAYMENT SAVED TO HIVE: ${payment.id}');
          provider.updatePayment(payment);
          debugPrint('🔄 UI UPDATED with payment: ${payment.id}');
        } else if (change.type == DocumentChangeType.removed) {
          debugPrint('🗑️ DELETING PAYMENT: ${change.doc.id}');
          await dbService.deletePayment(change.doc.id, syncToCloud: false);
          debugPrint('✅ PAYMENT DELETED FROM HIVE: ${change.doc.id}');
          provider.removePayment(change.doc.id);
          debugPrint('🔄 UI UPDATED - payment removed: ${change.doc.id}');
        }
      } catch (e) {
        debugPrint('❌ SYNC CRASH on Payment ${change.doc.id}: $e');
      }
    }
  });

  debugPrint('✅ REAL-TIME: All listeners attached successfully');
}
