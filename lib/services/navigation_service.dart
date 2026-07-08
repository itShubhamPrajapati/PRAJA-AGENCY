import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Centralized Navigation Service
/// Provides consistent navigation across the app
class NavigationService {
  static final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
  
  static bool _isNavigating = false;
  static DateTime? _lastNavigationTime;

  /// Navigate to a screen with MaterialPageRoute
  static Future<void> navigateTo(BuildContext context, Widget screen) {
    if (_isNavigating) return Future.value();
    _isNavigating = true;
    HapticFeedback.selectionClick();
    
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => screen),
    ).whenComplete(() {
      _isNavigating = false;
      _lastNavigationTime = DateTime.now();
    });
    return Future.value();
  }

  /// Navigate with delay to prevent rapid-tap bugs
  static Future<void> safeNavigateTo(BuildContext context, Widget screen, {int delayMs = 300}) async {
    if (_isNavigating) return;
    if (_lastNavigationTime != null && 
        DateTime.now().difference(_lastNavigationTime!).inMilliseconds < delayMs) {
      return;
    }
    _isNavigating = true;
    HapticFeedback.selectionClick();
    
    await Future.delayed(Duration(milliseconds: delayMs));
    if (!context.mounted) {
      _isNavigating = false;
      return;
    }
    
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => screen),
    );
    _isNavigating = false;
    _lastNavigationTime = DateTime.now();
  }

  /// Navigate and replace current screen
  static Future<void> navigateAndReplace(BuildContext context, Widget screen) async {
    _isNavigating = true;
    await Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => screen),
    );
    _isNavigating = false;
  }

  /// Navigate to screen and remove all previous routes
  static Future<void> navigateAndClear(BuildContext context, Widget screen) async {
    _isNavigating = true;
    await Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => screen),
      (route) => false,
    );
    _isNavigating = false;
  }

  /// Pop current screen
  static void pop(BuildContext context) {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    }
  }

  /// Pop with result
  static void popWithResult(BuildContext context, dynamic result) {
    if (Navigator.canPop(context)) {
      Navigator.pop(context, result);
    }
  }

  /// Check if can pop
  static bool canPop(BuildContext context) {
    return Navigator.canPop(context);
  }

  /// Show bottom sheet with options
  static void showBottomSheet(
    BuildContext context, {
    required Widget child,
    Color? backgroundColor,
    double? radius,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: backgroundColor ?? Theme.of(context).scaffoldBackgroundColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(radius ?? 20),
        ),
      ),
      builder: (_) => child,
    );
  }
}

/// Common app routes
class AppRoutes {
  static const String addTicket = '/add-ticket';
  static const String addCustomer = '/add-customer';
  static const String tickets = '/tickets';
  static const String customers = '/customers';
  static const String wallet = '/wallet';
  static const String settings = '/settings';
}