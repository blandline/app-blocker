// lib/main.dart
// Application entry point — Hive init then run app.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'services/storage_service.dart';
import 'services/schedule_service.dart';
import 'app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize offline storage
  await StorageService.init();

  // Compact Hive if needed (maintenance)
  await StorageService.compactIfNeeded();

  // Sync any active schedules with native side on startup
  await ScheduleService.syncAllSchedules();

  runApp(
    const ProviderScope(
      child: QRBrickApp(),
    ),
  );
}
