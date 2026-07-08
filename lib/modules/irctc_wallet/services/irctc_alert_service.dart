/// Alert service for IRCTC Wallet notifications
/// Handles low balance alerts and other wallet notifications

library;

import '../data/irctc_model.dart';
import '../domain/irctc_usecases.dart';

/// Alert service for managing wallet notifications
class IRCTCAlertService {
  final IRCTCAlertConfig _config;
  final List<void Function(IRCTCAccount)> _listeners = [];

  IRCTCAlertService({
    IRCTCAlertConfig? config,
  }) : _config = config ?? const IRCTCAlertConfig(
          type: IRCTCAlertType.inApp,
          enabled: true,
        );

  /// Add a listener for low balance alerts
  void addListener(void Function(IRCTCAccount) listener) {
    _listeners.add(listener);
  }

  /// Remove a listener
  void removeListener(void Function(IRCTCAccount) listener) {
    _listeners.remove(listener);
  }

  /// Trigger low balance alert
  Future<void> triggerLowBalanceAlert(IRCTCAccount account) async {
    if (!_config.enabled) return;

    // Notify all listeners
    for (final listener in _listeners) {
      try {
        listener(account);
      } catch (e) {
        // Log error but continue with other listeners
        print('Error in alert listener: $e');
      }
    }

    // Trigger callback if configured
    if (_config.type == IRCTCAlertType.callback && _config.onAlert != null) {
      _config.onAlert!(account);
    }
  }

  /// Check if account is below threshold and trigger alert if needed
  Future<void> checkAndAlert(IRCTCAccount account) async {
    if (account.isLowBalance) {
      await triggerLowBalanceAlert(account);
    }
  }

  /// Get current configuration
  IRCTCAlertConfig get config => _config;
}

/// Manager for handling multiple alert configurations
class IRCTCAlertManager {
  final Map<String, IRCTCAlertService> _services = {};

  /// Get or create alert service for an account
  IRCTCAlertService getService(String accountId, {IRCTCAlertConfig? config}) {
    if (!_services.containsKey(accountId)) {
      _services[accountId] = IRCTCAlertService(config: config);
    }
    return _services[accountId]!;
  }

  /// Remove alert service for an account
  void removeService(String accountId) {
    _services.remove(accountId);
  }

  /// Clear all services
  void clear() {
    _services.clear();
  }
}