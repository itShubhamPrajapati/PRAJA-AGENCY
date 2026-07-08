/// IRCTC Wallet Module
/// 
/// A completely isolated wallet system providing offline local wallet functionality
/// with advanced transaction tracking, analytics, and balance management.
/// 
/// This module integrates with existing ticket operations through hooks without
/// modifying any existing code paths.
/// 
/// ## Features
/// - Create and manage multiple wallet accounts
/// - Add/withdraw money with full transaction history
/// - Ticket booking and cancellation integration hooks
/// - Low balance alerts with configurable thresholds
/// - Detailed reporting (daily, weekly, monthly, yearly)
/// - Transaction filtering and search
/// - Transaction reversal with audit trail

// Re-export all modules for easy import
export 'data/irctc_model.dart';
export 'data/irctc_local_datasource.dart';
export 'data/irctc_repository.dart';
export 'domain/irctc_usecases.dart';
export 'services/irctc_service.dart';
export 'services/irctc_alert_service.dart';
export 'services/irctc_ticket_hook_service.dart';
export 'utils/irctc_validators.dart';
export 'utils/irctc_formatters.dart';
export 'utils/irctc_constants.dart';
export 'presentation/irctc_controller.dart';
export 'presentation/irctc_screen.dart';

/// Module version
const String irctcWalletVersion = '1.0.0';