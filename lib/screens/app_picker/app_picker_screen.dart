// lib/screens/app_picker/app_picker_screen.dart
// Android: searchable grid of installed apps.
// iOS: Opens native FamilyActivityPicker via platform channel.

import 'dart:io';
import 'dart:typed_data';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../config/theme.dart';
import '../../models/app_info.dart';
import '../../platform/blocking_channel.dart';
import '../../services/vault_service.dart';
import '../../widgets/app_tile.dart';
import '../../widgets/glass_app_bar.dart';

class AppPickerScreen extends ConsumerStatefulWidget {
  final String vaultId;
  final List<String> selectedAppIds;

  const AppPickerScreen({
    super.key,
    required this.vaultId,
    required this.selectedAppIds,
  });

  @override
  ConsumerState<AppPickerScreen> createState() => _AppPickerScreenState();
}

class _AppPickerScreenState extends ConsumerState<AppPickerScreen> {
  List<AppInfo> _allApps = [];
  List<AppInfo> _filteredApps = [];
  Set<String> _selectedIds = {};
  bool _loading = true;
  bool _showSystemApps = false;
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _selectedIds = Set.from(widget.selectedAppIds);
    _loadApps();
    _searchController.addListener(_filter);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadApps() async {
    if (Platform.isAndroid) {
      try {
        final rawApps = await BlockingChannel.getInstalledApps(
          includeSystem: _showSystemApps,
        );
        final apps = rawApps.map((m) {
          final iconBase64 = m['iconBase64'] as String?;
          return AppInfo(
            packageName: m['packageName'] as String,
            label: m['label'] as String,
            iconBytes: iconBase64 != null ? base64Decode(iconBase64) : null,
            isSystemApp: m['isSystemApp'] as bool? ?? false,
          );
        }).toList();

        apps.sort((a, b) => a.label.compareTo(b.label));

        if (mounted) {
          setState(() {
            _allApps = apps;
            _filteredApps = apps;
            _loading = false;
          });
        }
      } catch (e) {
        if (mounted) setState(() => _loading = false);
      }
    } else {
      // iOS: should have been handled before navigation
      if (mounted) setState(() => _loading = false);
    }
  }

  void _filter() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredApps = _allApps
          .where((app) =>
              app.label.toLowerCase().contains(query) ||
              app.packageName.toLowerCase().contains(query))
          .toList();
    });
  }

  Future<void> _save() async {
    final labels = _allApps
        .where((a) => _selectedIds.contains(a.packageName))
        .map((a) => a.label)
        .toList();

    await VaultService.updateVaultMeta(
      vaultId: widget.vaultId,
      blockedAppIds: _selectedIds.toList(),
      blockedAppLabels: labels,
    );

    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final selectedCount = _selectedIds.length;

    return Scaffold(
      backgroundColor: isDark ? QRBrickTheme.darkBackground : QRBrickTheme.lightBackground,
      appBar: GlassAppBar(
        title: 'Select Apps',
        actions: [
          if (selectedCount > 0)
            TextButton(
              onPressed: _save,
              child: Text('Done ($selectedCount)'),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Search bar
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Search apps…',
                      prefixIcon: const Icon(Icons.search_rounded, size: 20),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, size: 18),
                              onPressed: () {
                                _searchController.clear();
                                _filter();
                              },
                            )
                          : null,
                    ),
                  ),
                ),

                // Toggle system apps
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      Text(
                        '${_filteredApps.length} apps',
                        style: QRBrickTheme.bodySmall(
                          isDark ? QRBrickTheme.darkTextSecondary : QRBrickTheme.lightTextSecondary,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        'System apps',
                        style: QRBrickTheme.bodySmall(
                          isDark ? QRBrickTheme.darkTextSecondary : QRBrickTheme.lightTextSecondary,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Switch(
                        value: _showSystemApps,
                        onChanged: (val) {
                          setState(() {
                            _showSystemApps = val;
                            _loading = true;
                          });
                          _loadApps();
                        },
                      ),
                    ],
                  ),
                ),

                // App grid
                Expanded(
                  child: GridView.builder(
                    padding: const EdgeInsets.all(12),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 4,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 0.75,
                    ),
                    itemCount: _filteredApps.length,
                    itemBuilder: (_, i) {
                      final app = _filteredApps[i];
                      return AppTile(
                        app: app,
                        isSelected: _selectedIds.contains(app.packageName),
                        onToggle: () {
                          setState(() {
                            if (_selectedIds.contains(app.packageName)) {
                              _selectedIds.remove(app.packageName);
                            } else {
                              _selectedIds.add(app.packageName);
                            }
                          });
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
      bottomNavigationBar: selectedCount > 0
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: ElevatedButton(
                  onPressed: _save,
                  child: Text('Block $selectedCount App${selectedCount == 1 ? '' : 's'}'),
                ),
              ),
            )
          : null,
    );
  }
}
