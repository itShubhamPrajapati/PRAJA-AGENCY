import 'package:get_it/get_it.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/database_service.dart';
import '../services/notification_service.dart';
import '../services/khata_service.dart';
import '../services/analytics_service.dart';
import '../services/auth_service.dart';
import '../services/wallet_service.dart';
import '../services/ticket_service.dart';
import '../services/financial_service.dart';
import '../services/transaction_service.dart';
import '../services/settings_service.dart';

final GetIt getIt = GetIt.instance;

Future<void> setupDependencies() async {
  getIt.registerLazySingleton<DatabaseService>(() => DatabaseService());
  getIt.registerLazySingleton<NotificationService>(() => NotificationService());
  getIt.registerLazySingleton<KhataService>(() => KhataService());
  getIt.registerLazySingleton<AnalyticsService>(() => AnalyticsService.instance);
  getIt.registerLazySingleton<AuthService>(() => AuthService());
  getIt.registerLazySingleton<WalletService>(() => WalletService());
  getIt.registerLazySingleton<TicketService>(() => TicketService());
  getIt.registerLazySingleton<FinancialService>(() => FinancialService());
  getIt.registerLazySingleton<TransactionService>(() => TransactionService());
  getIt.registerLazySingleton<SettingsService>(() => SettingsService());
}

class ServiceProviders {
  static DatabaseService get database => getIt<DatabaseService>();
  static NotificationService get notifications => getIt<NotificationService>();
  static KhataService get khata => getIt<KhataService>();
  static AnalyticsService get analytics => getIt<AnalyticsService>();
  static AuthService get auth => getIt<AuthService>();
  static WalletService get wallet => getIt<WalletService>();
  static TicketService get tickets => getIt<TicketService>();
  static FinancialService get financial => getIt<FinancialService>();
  static TransactionService get transactions => getIt<TransactionService>();
  static SettingsService get settings => getIt<SettingsService>();
}
