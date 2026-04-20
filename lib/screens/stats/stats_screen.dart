// lib/screens/stats/stats_screen.dart
// Usage statistics with pie chart and bar chart.

import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../config/theme.dart';
import '../../models/vault.dart';
import '../../providers/vault_provider.dart';
import '../../services/stats_service.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/glass_app_bar.dart';

class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vaults = ref.watch(vaultsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final streak = StatsService.currentStreak();
    final totalMinutes = StatsService.totalLifetimeMinutes();
    final minutesPerVault = StatsService.totalLockedMinutesPerVault();
    final dailyMinutes = StatsService.dailyLockedMinutes(days: 7);

    return Scaffold(
      backgroundColor: isDark ? QRBrickTheme.darkBackground : QRBrickTheme.lightBackground,
      appBar: GlassAppBar(title: 'Your Stats'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ─── Streak Header ────────────────────────────────────────
            GlassCard(
              gradient: QRBrickTheme.accentGradient(dark: isDark),
              child: Row(
                children: [
                  const Text('🔥', style: TextStyle(fontSize: 40)),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$streak day${streak == 1 ? '' : 's'}',
                          style: QRBrickTheme.displayMedium(Colors.white),
                        ),
                        Text(
                          'Current streak',
                          style: QRBrickTheme.bodyMedium(
                              Colors.white.withAlpha(200)),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        _formatDuration(totalMinutes),
                        style: QRBrickTheme.titleMedium(Colors.white),
                      ),
                      Text(
                        'Total blocked',
                        style: QRBrickTheme.bodySmall(
                            Colors.white.withAlpha(200)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // ─── Pie Chart ────────────────────────────────────────────
            if (vaults.isNotEmpty && minutesPerVault.isNotEmpty) ...[
              Text(
                'Time Blocked by Vault',
                style: QRBrickTheme.titleSmall(
                  isDark ? QRBrickTheme.darkText : QRBrickTheme.lightText,
                ),
              ),
              const SizedBox(height: 12),
              GlassCard(
                child: SizedBox(
                  height: 240,
                  child: _PieChartSection(
                    vaults: vaults,
                    minutesPerVault: minutesPerVault,
                    isDark: isDark,
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],

            // ─── Bar Chart ────────────────────────────────────────────
            Text(
              'Daily Blocked Time (7 days)',
              style: QRBrickTheme.titleSmall(
                isDark ? QRBrickTheme.darkText : QRBrickTheme.lightText,
              ),
            ),
            const SizedBox(height: 12),
            GlassCard(
              child: SizedBox(
                height: 200,
                child: _BarChartSection(
                  dailyMinutes: dailyMinutes,
                  isDark: isDark,
                ),
              ),
            ),
            const SizedBox(height: 24),

            // ─── Per-Vault Stats ──────────────────────────────────────
            if (vaults.isNotEmpty) ...[
              Text(
                'Per Vault',
                style: QRBrickTheme.titleSmall(
                  isDark ? QRBrickTheme.darkText : QRBrickTheme.lightText,
                ),
              ),
              const SizedBox(height: 12),
              ...vaults.map((vault) => _VaultStatCard(
                    vault: vault,
                    minutes: minutesPerVault[vault.id] ?? 0,
                    isDark: isDark,
                  )),
            ],

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  String _formatDuration(int minutes) {
    if (minutes < 60) return '${minutes}m';
    final h = minutes ~/ 60;
    final m = minutes % 60;
    return m == 0 ? '${h}h' : '${h}h ${m}m';
  }
}

// ─── Pie Chart Section ────────────────────────────────────────────

class _PieChartSection extends StatefulWidget {
  final List<Vault> vaults;
  final Map<String, int> minutesPerVault;
  final bool isDark;

  const _PieChartSection({
    required this.vaults,
    required this.minutesPerVault,
    required this.isDark,
  });

  @override
  State<_PieChartSection> createState() => _PieChartSectionState();
}

class _PieChartSectionState extends State<_PieChartSection> {
  int _touchedIndex = -1;

  @override
  Widget build(BuildContext context) {
    final total = widget.minutesPerVault.values.fold(0, (a, b) => a + b);
    if (total == 0) {
      return Center(
        child: Text(
          'No data yet.\nLock a vault to start tracking.',
          textAlign: TextAlign.center,
          style: QRBrickTheme.bodyMedium(
            widget.isDark ? QRBrickTheme.darkTextSecondary : QRBrickTheme.lightTextSecondary,
          ),
        ),
      );
    }

    final sections = <PieChartSectionData>[];
    for (var i = 0; i < widget.vaults.length; i++) {
      final vault = widget.vaults[i];
      final minutes = widget.minutesPerVault[vault.id] ?? 0;
      if (minutes == 0) continue;
      final pct = minutes / total * 100;
      final isTouched = i == _touchedIndex;

      sections.add(PieChartSectionData(
        color: Color(vault.colorValue),
        value: pct,
        title: isTouched ? '${pct.toStringAsFixed(1)}%' : '',
        radius: isTouched ? 90 : 75,
        titleStyle: const TextStyle(
          color: Colors.white,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ));
    }

    return Row(
      children: [
        Expanded(
          child: PieChart(
            PieChartData(
              pieTouchData: PieTouchData(
                touchCallback: (event, response) {
                  setState(() {
                    _touchedIndex =
                        response?.touchedSection?.touchedSectionIndex ?? -1;
                  });
                },
              ),
              sections: sections,
              centerSpaceRadius: 40,
              sectionsSpace: 2,
            ),
          ),
        ),
        const SizedBox(width: 16),
        Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: widget.vaults.where((v) {
            return (widget.minutesPerVault[v.id] ?? 0) > 0;
          }).map((vault) {
            final minutes = widget.minutesPerVault[vault.id]!;
            final h = minutes ~/ 60;
            final m = minutes % 60;
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: Color(vault.colorValue),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    vault.name,
                    style: QRBrickTheme.bodySmall(
                      widget.isDark ? QRBrickTheme.darkText : QRBrickTheme.lightText,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    h > 0 ? '${h}h' : '${m}m',
                    style: QRBrickTheme.labelSmall(
                      widget.isDark ? QRBrickTheme.darkTextSecondary : QRBrickTheme.lightTextSecondary,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}

// ─── Bar Chart Section ────────────────────────────────────────────

class _BarChartSection extends StatelessWidget {
  final Map<DateTime, int> dailyMinutes;
  final bool isDark;

  const _BarChartSection({required this.dailyMinutes, required this.isDark});

  @override
  Widget build(BuildContext context) {
    const dayLabels = ['', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final accent = isDark ? QRBrickTheme.darkAccent : QRBrickTheme.lightAccent;

    final sortedDays = dailyMinutes.keys.toList()..sort();
    final maxVal = dailyMinutes.values.fold(0, (a, b) => a > b ? a : b);

    final groups = sortedDays.asMap().entries.map((e) {
      final minutes = dailyMinutes[e.value] ?? 0;
      return BarChartGroupData(
        x: e.key,
        barRods: [
          BarChartRodData(
            toY: minutes.toDouble(),
            color: accent,
            width: 20,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
            backDrawRodData: BackgroundBarChartRodData(
              show: true,
              toY: maxVal > 0 ? maxVal.toDouble() : 60,
              color: (isDark ? Colors.white : Colors.black).withAlpha(15),
            ),
          ),
        ],
      );
    }).toList();

    if (groups.isEmpty) {
      return Center(
        child: Text(
          'No data yet.',
          style: QRBrickTheme.bodyMedium(
            isDark ? QRBrickTheme.darkTextSecondary : QRBrickTheme.lightTextSecondary,
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: 12, right: 8),
      child: BarChart(
        BarChartData(
          barGroups: groups,
          maxY: maxVal > 0 ? maxVal.toDouble() * 1.2 : 60,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            getDrawingHorizontalLine: (_) => FlLine(
              color: (isDark ? Colors.white : Colors.black).withAlpha(20),
              strokeWidth: 1,
            ),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                getTitlesWidget: (val, _) {
                  final dayIndex = sortedDays[val.toInt()].weekday;
                  return Text(
                    dayLabels[dayIndex],
                    style: QRBrickTheme.labelSmall(
                      isDark ? QRBrickTheme.darkTextSecondary : QRBrickTheme.lightTextSecondary,
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Per-Vault Stat Card ─────────────────────────────────────────

class _VaultStatCard extends StatelessWidget {
  final Vault vault;
  final int minutes;
  final bool isDark;

  const _VaultStatCard({
    required this.vault,
    required this.minutes,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final color = Color(vault.colorValue);
    final h = minutes ~/ 60;
    final m = minutes % 60;
    final entries = StatsService.getEntriesForVault(vault.id);
    final lockCount = entries.fold(0, (sum, e) => sum + e.lockCount);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GlassCard(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: color.withAlpha(25),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                IconData(vault.iconCodePoint, fontFamily: 'MaterialIcons'),
                color: color,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                vault.name,
                style: QRBrickTheme.titleSmall(
                  isDark ? QRBrickTheme.darkText : QRBrickTheme.lightText,
                ),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  h > 0 ? '${h}h ${m}m' : '${m}m',
                  style: QRBrickTheme.titleSmall(
                    isDark ? QRBrickTheme.darkText : QRBrickTheme.lightText,
                  ),
                ),
                Text(
                  '$lockCount sessions',
                  style: QRBrickTheme.bodySmall(
                    isDark ? QRBrickTheme.darkTextSecondary : QRBrickTheme.lightTextSecondary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
