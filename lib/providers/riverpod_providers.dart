import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/app_provider.dart';
import '../services/database_service.dart';
import '../services/notification_service.dart';

final appProvider = ChangeNotifierProvider<AppProvider>((ref) {
  return AppProvider();
});

final databaseServiceProvider = Provider<DatabaseService>((ref) {
  return DatabaseService();
});

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService();
});
