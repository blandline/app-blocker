// lib/providers/theme_provider.dart
// Riverpod provider for theme mode persistence.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/storage_service.dart';

class ThemeNotifier extends StateNotifier<ThemeMode> {
  ThemeNotifier() : super(_load());

  static ThemeMode _load() {
    final stored = StorageService.themeMode;
    switch (stored) {
      case 1:
        return ThemeMode.light;
      case 2:
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  Future<void> setTheme(ThemeMode mode) async {
    state = mode;
    int stored;
    switch (mode) {
      case ThemeMode.light:
        stored = 1;
        break;
      case ThemeMode.dark:
        stored = 2;
        break;
      default:
        stored = 0;
    }
    await StorageService.setThemeMode(stored);
  }

  void toggle() {
    if (state == ThemeMode.dark) {
      setTheme(ThemeMode.light);
    } else {
      setTheme(ThemeMode.dark);
    }
  }
}

final themeProvider = StateNotifierProvider<ThemeNotifier, ThemeMode>((ref) {
  return ThemeNotifier();
});
