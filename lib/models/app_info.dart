// lib/models/app_info.dart
// Transient model for Android installed apps. Not persisted in Hive.

import 'dart:typed_data';

class AppInfo {
  final String packageName;
  final String label;
  final Uint8List? iconBytes;
  final bool isSystemApp;

  const AppInfo({
    required this.packageName,
    required this.label,
    this.iconBytes,
    this.isSystemApp = false,
  });

  factory AppInfo.fromMap(Map<String, dynamic> map) {
    return AppInfo(
      packageName: map['packageName'] as String,
      label: map['label'] as String,
      iconBytes: map['iconBytes'] as Uint8List?,
      isSystemApp: map['isSystemApp'] as bool? ?? false,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppInfo && packageName == other.packageName;

  @override
  int get hashCode => packageName.hashCode;
}
