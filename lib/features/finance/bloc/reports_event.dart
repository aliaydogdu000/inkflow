import 'package:equatable/equatable.dart';

enum ReportPeriod { thisMonth, lastMonth, last6Months }

abstract class ReportsEvent extends Equatable {
  const ReportsEvent();

  @override
  List<Object?> get props => [];
}

/// Fetches the raw 6-month window (payments + appointments + artists) from
/// the network and computes aggregates for the current period.
class LoadReports extends ReportsEvent {
  const LoadReports();
}

/// Recomputes aggregates from the cached raw data — no network round-trip,
/// so period switching is instant.
class ChangeReportPeriod extends ReportsEvent {
  final ReportPeriod period;

  const ChangeReportPeriod(this.period);

  @override
  List<Object?> get props => [period];
}
