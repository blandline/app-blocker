// lib/utils/haptic_utils.dart
// Haptic feedback wrappers for consistent sensory feedback.

import 'package:flutter/services.dart';

class HapticUtils {
  HapticUtils._();

  /// Heavy impact — successful QR scan.
  static void success() => HapticFeedback.heavyImpact();

  /// Selection click — UI interactions.
  static void selection() => HapticFeedback.selectionClick();

  /// Light impact — gentle taps.
  static void light() => HapticFeedback.lightImpact();

  /// Medium impact — moderate actions.
  static void medium() => HapticFeedback.mediumImpact();

  /// Vibration pattern — error feedback.
  static Future<void> error() async {
    await HapticFeedback.vibrate();
  }

  /// Warning feedback.
  static Future<void> warning() async {
    await HapticFeedback.mediumImpact();
  }

  /// Triple pulse — locked state confirmation.
  static Future<void> lockConfirm() async {
    await HapticFeedback.heavyImpact();
    await Future<void>.delayed(const Duration(milliseconds: 80));
    await HapticFeedback.mediumImpact();
    await Future<void>.delayed(const Duration(milliseconds: 80));
    await HapticFeedback.mediumImpact();
  }
}
