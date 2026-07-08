import '../models/models.dart';
import '../services/database_service.dart';
import '../services/auth_service.dart';

class MigrationService {
  static Future<void> migrateGuestData(String newUserId) async {
    final db = DatabaseService();
    
    final tickets = await db.getAllTickets();
    for (final ticket in tickets) {
      if (ticket.ownerId == AuthService.guestUserId) {
        ticket.ownerId = newUserId;
        await db.updateTicket(ticket);
      }
    }

    final customers = await db.getAllCustomers();
    for (final customer in customers) {
      if (customer.ownerId == AuthService.guestUserId) {
        customer.ownerId = newUserId;
        await db.updateCustomer(customer);
      }
    }

    final transactions = await db.getAllWalletTransactions();
    for (final transaction in transactions) {
      if (transaction.ownerId == AuthService.guestUserId) {
        transaction.ownerId = newUserId;
        await db.updateWalletTransaction(transaction);
      }
    }
  }

  static Future<void> migrateAndLogin({
    required String email,
    required String name,
  }) async {
    final newUserId = AuthService.generateUserId();
    
    await migrateGuestData(newUserId);
    
    await AuthService.upgradeFromGuest(email: email, name: name);
    await AuthService.setUserId(newUserId);
  }
}