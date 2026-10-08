import 'package:equatable/equatable.dart';

import '../../../data/models/inventory_model.dart';
import 'reports_event.dart';

/// One monthly bucket of the revenue trend chart.
class MonthlyRevenue extends Equatable {
  final DateTime month; // first day of the month
  final double total;

  const MonthlyRevenue(this.month, this.total);

  @override
  List<Object?> get props => [month, total];
}

/// One row of the most-used-inks list.
class InkUsage extends Equatable {
  final InventoryModel ink;
  final int count;

  const InkUsage(this.ink, this.count);

  @override
  List<Object?> get props => [ink, count];
}

abstract class ReportsState extends Equatable {
  const ReportsState();

  @override
  List<Object?> get props => [];
}

class ReportsInitial extends ReportsState {
  const ReportsInitial();
}

class ReportsLoading extends ReportsState {
  const ReportsLoading();
}

class ReportsLoaded extends ReportsState {
  final ReportPeriod period;

  /// Branch the figures are narrowed to; null = all branches.
  final String? locationId;

  /// Always covers the trailing 6 full months regardless of [period].
  final List<MonthlyRevenue> monthlyRevenue;

  // Period-scoped aggregates (recomputed on period change from cached raw data)
  final double periodRevenue;
  final double periodExpenses;

  /// The part of [periodRevenue] that came from over-the-counter sales.
  final double periodProductRevenue;
  final double periodPayouts;
  final int busyDays;
  final int openDays;
  final double? noShowRate; // null when there were no decided appointments
  final Map<DateTime, int> dailyCounts; // day (or bucket start) -> count
  final List<InkUsage> topInks;

  const ReportsLoaded({
    required this.period,
    this.locationId,
    required this.monthlyRevenue,
    required this.periodRevenue,
    this.periodExpenses = 0,
    this.periodProductRevenue = 0,
    this.periodPayouts = 0,
    required this.busyDays,
    required this.openDays,
    required this.noShowRate,
    required this.dailyCounts,
    required this.topInks,
  });

  /// Revenue minus expenses minus payouts made to artists in the period.
  double get periodNet => periodRevenue - periodExpenses - periodPayouts;

  double get occupancyRate => openDays == 0 ? 0 : busyDays / openDays;

  @override
  List<Object?> get props => [
        period,
        locationId,
        monthlyRevenue,
        periodRevenue,
        periodExpenses,
        periodProductRevenue,
        periodPayouts,
        busyDays,
        openDays,
        noShowRate,
        dailyCounts,
        topInks,
      ];
}

class ReportsError extends ReportsState {
  final String message;

  const ReportsError(this.message);

  @override
  List<Object?> get props => [message];
}
