// lib/app.dart
// Root MaterialApp with theme, routing, and system padding.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'config/theme.dart';
import 'config/routes.dart';
import 'providers/theme_provider.dart';
import 'services/storage_service.dart';
import 'screens/onboarding/onboarding_screen.dart';
import 'screens/home/home_screen.dart';

class QRBrickApp extends ConsumerWidget {
  const QRBrickApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeProvider);

    return MaterialApp(
      title: 'QRBrick',
      debugShowCheckedModeBanner: false,
      themeMode: themeMode,
      theme: QRBrickTheme.light(),
      darkTheme: QRBrickTheme.dark(),
      onGenerateRoute: AppRoutes.generateRoute,
      home: _RootScreen(),
    );
  }
}

class _RootScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    // Set transparent status bar for immersive look
    SystemChrome.setSystemUIOverlayStyle(
      Theme.of(context).brightness == Brightness.dark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
    );

    return StorageService.hasOnboarded
        ? const HomeScreen()
        : const OnboardingScreen();
  }
}
