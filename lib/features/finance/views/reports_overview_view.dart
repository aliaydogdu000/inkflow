import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../core/enums/app_currency.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/section_label.dart';
import '../../../core/widgets/stat_card.dart';
import '../../settings/bloc/studio_bloc.dart';
import '../bloc/reports_bloc.dart';
import '../../../l10n/app_localizations.dart';

/// Reports dashboard (Faz 2 item 8): revenue trend, occupancy, no-show rate
/// and most-used inks, computed client-side by ReportsBloc from a cached
/// 6-month window.
class ReportsOverviewView extends StatefulWidget {
  /// Branch to narrow the figures to; null = all branches.
  final String? locationId;

  const ReportsOverviewView({super.key, this.locationId});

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
    context.read<ReportsBloc>()
      ..add(ChangeReportLocation(widget.locationId))
      ..add(const LoadReports());
  }

  @override
  void didUpdateWidget(covariant ReportsOverviewView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.locationId != widget.locationId) {
      context.read<ReportsBloc>().add(ChangeReportLocation(widget.locationId));
    }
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
              child: CircularProgressIndicator());
        }
        if (state is ReportsError) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(state.message,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: colors.error)),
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
            StatCard(
              accent: colors.secondary,
              title: l10n.reportsPeriodRevenue,
              value: formatter.format(loaded.periodRevenue),
              subtitle: loaded.periodProductRevenue > 0
                  ? l10n.reportsProductSalesIncluded(
                      formatter.format(loaded.periodProductRevenue))
                  : null,
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: StatCard(
                accent: loaded.periodNet < 0
                    ? AppColors.of(context).danger
                    : AppColors.of(context).success,
                title: l10n.reportsNet,
                value: formatter.format(loaded.periodNet),
                // A branch's Net leaves shared expenses and payouts out.
                subtitle: loaded.locationId == null
                    ? l10n.reportsNetBreakdown(
                        formatter.format(loaded.periodExpenses),
                        formatter.format(loaded.periodPayouts),
                      )
                    : l10n.reportsNetBranchBreakdown(
                        formatter.format(loaded.periodExpenses)),
                compact: true,
              ),
            ),
            const SizedBox(height: 12),
            // Eşit boy: yalnız Doluluk'un alt satırı olduğu için iki kart
            // farklı yükseklikte duruyordu.
            IntrinsicHeight(
              child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: StatCard(
                    accent: colors.onSurface,
                    title: l10n.reportsOccupancy,
                    value: '%${(loaded.occupancyRate * 100).toStringAsFixed(0)}',
                    subtitle:
                        l10n.reportsBusyDays(loaded.busyDays, loaded.openDays),
                    compact: true,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: StatCard(
                    accent: AppColors.of(context).info,
                    title: l10n.reportsNoShowRate,
                    value: loaded.noShowRate == null
                        ? '—'
                        : '%${(loaded.noShowRate! * 100).toStringAsFixed(0)}',
                    compact: true,
                  ),
                ),
              ],
              ),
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
    return SectionLabel(title);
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
        color: AppColors.of(context).card,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.of(context).line),
      ),
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: maxTotal == 0 ? 1 : maxTotal * 1.2,
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => colors.primary,
              getTooltipItem: (group, groupIndex, rod, rodIndex) =>
                  BarTooltipItem(
                compactFormatter.format(rod.toY),
                Theme.of(context).textTheme.labelLarge!.copyWith(color: colors.onPrimary),
              ),
            ),
          ),
          gridData: FlGridData(
            drawVerticalLine: false,
            getDrawingHorizontalLine: (value) =>
                FlLine(color: AppColors.of(context).line, strokeWidth: 1),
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
                      style: Theme.of(context).textTheme.bodySmall,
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
                    color: colors.onSurface,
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
        color: AppColors.of(context).card,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.of(context).line),
      ),
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: (maxCount == 0 ? 1 : maxCount) * 1.2,
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => colors.primary,
              getTooltipItem: (group, groupIndex, rod, rodIndex) =>
                  BarTooltipItem(
                rod.toY.toInt().toString(),
                Theme.of(context).textTheme.labelLarge!.copyWith(color: colors.onPrimary),
              ),
            ),
          ),
          gridData: FlGridData(
            drawVerticalLine: false,
            getDrawingHorizontalLine: (value) =>
                FlLine(color: AppColors.of(context).line, strokeWidth: 1),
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
                      style: Theme.of(context).textTheme.bodySmall,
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
                    color: AppColors.of(context).outlineStrong,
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
    final swatch = _parseHex(usage.ink.hexColor);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.of(context).card,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.of(context).line),
      ),
      child: Row(
        children: [
          if (swatch != null)
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: swatch,
                borderRadius: BorderRadius.circular(AppRadius.sm),
                border: Border.all(color: AppColors.of(context).line),
              ),
            )
          else
            Icon(Icons.water_drop_outlined,
                size: 20, color: AppColors.of(context).muted),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  usage.ink.itemName,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                if (usage.ink.brand != null && usage.ink.brand!.isNotEmpty)
                  Text(
                    usage.ink.brand!,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
              ],
            ),
          ),
          Text(
            l10n.reportsUsageCount(usage.count),
            style: Theme.of(context).textTheme.titleSmall,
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
    final appColors = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.all(24),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: appColors.line),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: appColors.muted),
      ),
    );
  }
}
