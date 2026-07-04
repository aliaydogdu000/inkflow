import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../core/enums/app_currency.dart';
import '../../../core/theme/app_theme.dart';
import '../../settings/bloc/studio_bloc.dart';
import '../bloc/reports_bloc.dart';
import '../../../l10n/app_localizations.dart';

/// Reports dashboard (Faz 2 item 8): revenue trend, occupancy, no-show rate
/// and most-used inks, computed client-side by ReportsBloc from a cached
/// 6-month window.
class ReportsOverviewView extends StatefulWidget {
  const ReportsOverviewView({super.key});

  @override
  State<ReportsOverviewView> createState() => _ReportsOverviewViewState();
}

class _ReportsOverviewViewState extends State<ReportsOverviewView> {
  @override
  void initState() {
    super.initState();
    // Refetch every time the Overview mounts: payments, statuses and hours
    // change elsewhere in the app (or on another device) and a stale cache
    // here was a real test-run finding. Period changes still recompute from
    // the fetched cache without a network round-trip.
    context.read<ReportsBloc>().add(const LoadReports());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final studioState = context.watch<StudioBloc>().state;
    final currency = studioState is StudioLoaded
        ? studioState.studio.currency
        : AppCurrency.tryLira;
    final formatter = NumberFormat.currency(
        locale: currency.formatLocale, symbol: currency.symbol);
    final compactFormatter = NumberFormat.compactCurrency(
        locale: currency.formatLocale, symbol: currency.symbol);

    return BlocBuilder<ReportsBloc, ReportsState>(
      builder: (context, state) {
        if (state is ReportsLoading || state is ReportsInitial) {
          return Center(
              child: CircularProgressIndicator(color: colors.secondary));
        }
        if (state is ReportsError) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(state.message,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: colors.error)),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () =>
                      context.read<ReportsBloc>().add(const LoadReports()),
                  child: Text(l10n.retry),
                ),
              ],
            ),
          );
        }
        final loaded = state as ReportsLoaded;

        return RefreshIndicator(
          onRefresh: () async {
            final bloc = context.read<ReportsBloc>();
            bloc.add(const LoadReports());
            await bloc.stream
                .firstWhere((s) => s is ReportsLoaded || s is ReportsError);
          },
          child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Center(
              child: SegmentedButton<ReportPeriod>(
                segments: [
                  ButtonSegment(
                      value: ReportPeriod.thisMonth,
                      label: Text(l10n.reportsPeriodThisMonth)),
                  ButtonSegment(
                      value: ReportPeriod.lastMonth,
                      label: Text(l10n.reportsPeriodLastMonth)),
                  ButtonSegment(
                      value: ReportPeriod.last6Months,
                      label: Text(l10n.reportsPeriodLast6Months)),
                ],
                selected: {loaded.period},
                onSelectionChanged: (selection) => context
                    .read<ReportsBloc>()
                    .add(ChangeReportPeriod(selection.first)),
                showSelectedIcon: false,
                style: const ButtonStyle(
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Stat cards
            _StatCard(
              accent: colors.secondary,
              title: l10n.reportsPeriodRevenue,
              value: formatter.format(loaded.periodRevenue),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _StatCard(
                    accent: colors.primary,
                    title: l10n.reportsOccupancy,
                    value: '%${(loaded.occupancyRate * 100).toStringAsFixed(0)}',
                    subtitle:
                        l10n.reportsBusyDays(loaded.busyDays, loaded.openDays),
                    compact: true,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatCard(
                    accent: const Color(0xFF9575CD),
                    title: l10n.reportsNoShowRate,
                    value: loaded.noShowRate == null
                        ? '—'
                        : '%${(loaded.noShowRate! * 100).toStringAsFixed(0)}',
                    compact: true,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            _SectionTitle(title: l10n.reportsRevenueTrend),
            const SizedBox(height: 12),
            _RevenueTrendChart(
              data: loaded.monthlyRevenue,
              compactFormatter: compactFormatter,
            ),
            const SizedBox(height: 24),
            _SectionTitle(title: l10n.reportsAppointmentsPerDay),
            const SizedBox(height: 12),
            if (loaded.dailyCounts.isEmpty)
              _EmptyHint(text: l10n.reportsNoData)
            else
              _DailyCountsChart(
                counts: loaded.dailyCounts,
                monthlyBuckets: loaded.period == ReportPeriod.last6Months,
              ),
            const SizedBox(height: 24),
            _SectionTitle(title: l10n.reportsTopInks),
            const SizedBox(height: 12),
            if (loaded.topInks.isEmpty)
              _EmptyHint(text: l10n.reportsNoData)
            else
              ...loaded.topInks.map((usage) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _InkUsageRow(usage: usage),
                  )),
          ],
          ),
        );
      },
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;

  const _SectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Text(
      title,
      style: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.bold,
        color: colors.onSurface,
      ),
    );
  }
}

/// Gradient stat card — same visual language as the Monthly Revenue card in
/// PaymentsView, parameterized by accent color.
class _StatCard extends StatelessWidget {
  final Color accent;
  final String title;
  final String value;
  final String? subtitle;
  final bool compact;

  const _StatCard({
    required this.accent,
    required this.title,
    required this.value,
    this.subtitle,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: EdgeInsets.all(compact ? 16 : 24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            accent.withValues(alpha: 0.15),
            accent.withValues(alpha: 0.05),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accent.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: compact ? 12 : 14,
              fontWeight: FontWeight.bold,
              color: colors.onSurfaceAt(0.7),
              letterSpacing: 1.1,
            ),
          ),
          SizedBox(height: compact ? 8 : 12),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                fontSize: compact ? 26 : 36,
                fontWeight: FontWeight.w900,
                color: colors.onSurface,
                letterSpacing: -0.5,
              ),
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 6),
            Text(
              subtitle!,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: colors.onSurfaceAt(0.5)),
            ),
          ],
        ],
      ),
    );
  }
}

class _RevenueTrendChart extends StatelessWidget {
  final List<MonthlyRevenue> data;
  final NumberFormat compactFormatter;

  const _RevenueTrendChart({required this.data, required this.compactFormatter});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final locale = Localizations.localeOf(context).toString();
    final maxTotal =
        data.fold<double>(0, (max, m) => m.total > max ? m.total : max);

    return Container(
      height: 200,
      padding: const EdgeInsets.fromLTRB(8, 16, 16, 8),
      decoration: BoxDecoration(
        color: colors.onSurfaceAt(0.04),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.onSurfaceAt(0.06)),
      ),
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: maxTotal == 0 ? 1 : maxTotal * 1.2,
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipItem: (group, groupIndex, rod, rodIndex) =>
                  BarTooltipItem(
                compactFormatter.format(rod.toY),
                TextStyle(
                    color: colors.onSurface, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          gridData: FlGridData(
            drawVerticalLine: false,
            getDrawingHorizontalLine: (value) =>
                FlLine(color: colors.onSurfaceAt(0.06), strokeWidth: 1),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  final index = value.toInt();
                  if (index < 0 || index >= data.length) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      DateFormat.MMM(locale).format(data[index].month),
                      style: TextStyle(
                          fontSize: 11, color: colors.onSurfaceAt(0.5)),
                    ),
                  );
                },
              ),
            ),
          ),
          barGroups: [
            for (var i = 0; i < data.length; i++)
              BarChartGroupData(
                x: i,
                barRods: [
                  BarChartRodData(
                    toY: data[i].total,
                    width: 22,
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(6)),
                    color: colors.secondary,
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _DailyCountsChart extends StatelessWidget {
  final Map<DateTime, int> counts;
  final bool monthlyBuckets;

  const _DailyCountsChart({required this.counts, required this.monthlyBuckets});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final locale = Localizations.localeOf(context).toString();
    final buckets = counts.keys.toList()..sort();
    final maxCount =
        counts.values.fold<int>(0, (max, c) => c > max ? c : max);

    return Container(
      height: 160,
      padding: const EdgeInsets.fromLTRB(8, 16, 16, 8),
      decoration: BoxDecoration(
        color: colors.onSurfaceAt(0.04),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.onSurfaceAt(0.06)),
      ),
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: (maxCount == 0 ? 1 : maxCount) * 1.2,
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipItem: (group, groupIndex, rod, rodIndex) =>
                  BarTooltipItem(
                rod.toY.toInt().toString(),
                TextStyle(
                    color: colors.onSurface, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          gridData: FlGridData(
            drawVerticalLine: false,
            getDrawingHorizontalLine: (value) =>
                FlLine(color: colors.onSurfaceAt(0.06), strokeWidth: 1),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  final index = value.toInt();
                  if (index < 0 || index >= buckets.length) {
                    return const SizedBox.shrink();
                  }
                  final bucket = buckets[index];
                  // Day-of-month labels get crowded past ~15 bars — thin them.
                  if (!monthlyBuckets &&
                      buckets.length > 15 &&
                      index % 2 == 1) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      monthlyBuckets
                          ? DateFormat.MMM(locale).format(bucket)
                          : bucket.day.toString(),
                      style: TextStyle(
                          fontSize: 10, color: colors.onSurfaceAt(0.5)),
                    ),
                  );
                },
              ),
            ),
          ),
          barGroups: [
            for (var i = 0; i < buckets.length; i++)
              BarChartGroupData(
                x: i,
                barRods: [
                  BarChartRodData(
                    toY: counts[buckets[i]]!.toDouble(),
                    width: monthlyBuckets ? 22 : 8,
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(4)),
                    color: colors.primary,
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _InkUsageRow extends StatelessWidget {
  final InkUsage usage;

  const _InkUsageRow({required this.usage});

  Color? _parseHex(String? hex) {
    if (hex == null) return null;
    final cleaned = hex.replaceFirst('#', '');
    if (cleaned.length != 6) return null;
    final value = int.tryParse(cleaned, radix: 16);
    return value == null ? null : Color(0xFF000000 | value);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final swatch = _parseHex(usage.ink.hexColor);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.onSurfaceAt(0.04),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.onSurfaceAt(0.06)),
      ),
      child: Row(
        children: [
          if (swatch != null)
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: swatch,
                shape: BoxShape.circle,
                border: Border.all(color: colors.onSurfaceAt(0.2)),
              ),
            )
          else
            Icon(Icons.water_drop_outlined,
                size: 20, color: colors.onSurfaceAt(0.4)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  usage.ink.itemName,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: colors.onSurface,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                if (usage.ink.brand != null && usage.ink.brand!.isNotEmpty)
                  Text(
                    usage.ink.brand!,
                    style: TextStyle(
                        color: colors.onSurfaceAt(0.5), fontSize: 12),
                  ),
              ],
            ),
          ),
          Text(
            l10n.reportsUsageCount(usage.count),
            style: TextStyle(
              color: colors.secondary,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyHint extends StatelessWidget {
  final String text;

  const _EmptyHint({required this.text});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(24),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors.onSurfaceAt(0.03),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        text,
        style: TextStyle(color: colors.onSurfaceAt(0.4)),
      ),
    );
  }
}
