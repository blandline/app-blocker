// lib/config/routes.dart
// Named routes for QRBrick navigation.

import 'package:flutter/material.dart';
import '../screens/onboarding/onboarding_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/vault_detail/vault_detail_screen.dart';
import '../screens/app_picker/app_picker_screen.dart';
import '../screens/qr_generator/qr_generator_screen.dart';
import '../screens/scanner/scanner_screen.dart';
import '../screens/stats/stats_screen.dart';
import '../screens/settings/settings_screen.dart';

class AppRoutes {
  AppRoutes._();

  static const String onboarding = '/onboarding';
  static const String home = '/home';
  static const String vaultDetail = '/vault';
  static const String appPicker = '/app-picker';
  static const String qrGenerator = '/qr-generator';
  static const String scanner = '/scanner';
  static const String stats = '/stats';
  static const String settings = '/settings';

  static Route<dynamic> generateRoute(RouteSettings settings) {
    switch (settings.name) {
      case onboarding:
        return _fadeRoute(const OnboardingScreen(), settings);

      case home:
        return _fadeRoute(const HomeScreen(), settings);

      case vaultDetail:
        final vaultId = settings.arguments as String;
        return _slideRoute(VaultDetailScreen(vaultId: vaultId), settings);

      case appPicker:
        final args = settings.arguments as Map<String, dynamic>;
        return _slideUpRoute(
          AppPickerScreen(
            vaultId: args['vaultId'] as String,
            selectedAppIds: List<String>.from(args['selectedAppIds'] as List? ?? []),
          ),
          settings,
        );

      case qrGenerator:
        final vaultId = settings.arguments as String;
        return _slideUpRoute(QrGeneratorScreen(vaultId: vaultId), settings);

      case scanner:
        final args = settings.arguments as Map<String, dynamic>?;
        return _slideUpRoute(
          ScannerScreen(targetVaultId: args?['targetVaultId'] as String?),
          settings,
        );

      case stats:
        return _slideRoute(const StatsScreen(), settings);

      case AppRoutes.settings:
        return _slideRoute(const SettingsScreen(), settings);

      default:
        return _fadeRoute(const HomeScreen(), settings);
    }
  }

  // ─── Transition Helpers ───────────────────────────────────────────────

  static PageRoute<T> _fadeRoute<T>(Widget page, RouteSettings settings) =>
      PageRouteBuilder<T>(
        settings: settings,
        pageBuilder: (_, __, ___) => page,
        transitionDuration: const Duration(milliseconds: 300),
        transitionsBuilder: (_, animation, __, child) => FadeTransition(
          opacity: animation,
          child: child,
        ),
      );

  static PageRoute<T> _slideRoute<T>(Widget page, RouteSettings settings) =>
      PageRouteBuilder<T>(
        settings: settings,
        pageBuilder: (_, __, ___) => page,
        transitionDuration: const Duration(milliseconds: 350),
        transitionsBuilder: (_, animation, __, child) {
          const begin = Offset(1.0, 0.0);
          const end = Offset.zero;
          final tween = Tween(begin: begin, end: end)
              .chain(CurveTween(curve: Curves.easeOutCubic));
          return SlideTransition(
            position: animation.drive(tween),
            child: child,
          );
        },
      );

  static PageRoute<T> _slideUpRoute<T>(Widget page, RouteSettings settings) =>
      PageRouteBuilder<T>(
        settings: settings,
        pageBuilder: (_, __, ___) => page,
        transitionDuration: const Duration(milliseconds: 400),
        transitionsBuilder: (_, animation, __, child) {
          const begin = Offset(0.0, 1.0);
          const end = Offset.zero;
          final tween = Tween(begin: begin, end: end)
              .chain(CurveTween(curve: Curves.easeOutCubic));
          return SlideTransition(
            position: animation.drive(tween),
            child: child,
          );
        },
      );
}
