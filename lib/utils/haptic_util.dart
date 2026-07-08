import 'package:flutter/services.dart';

/// Utility class for haptic feedback
class HapticUtil {
  /// Light haptic feedback for selection
  static void light() {
    HapticFeedback.selectionClick();
  }

  /// Medium haptic feedback for success
  static void medium() {
    HapticFeedback.mediumImpact();
  }

  /// Heavy haptic feedback for important actions
  static void heavy() {
    HapticFeedback.heavyImpact();
  }

  /// Vibrate for errors
  static void vibrate() {
    HapticFeedback.vibrate();
  }
}
