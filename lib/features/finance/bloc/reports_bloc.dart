import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/models/appointment_model.dart';
import '../../../data/models/artist_model.dart';
import '../../../data/models/expense_model.dart';
import '../../../data/models/payment_model.dart';
import '../../../data/models/payout_model.dart';
import '../../../data/repositories/appointment_repository.dart';
import '../../../data/repositories/artist_repository.dart';
import '../../../data/repositories/expense_repository.dart';
import '../../../data/repositories/payment_repository.dart';
import '../../../data/repositories/payout_repository.dart';
import 'reports_event.dart';
import 'reports_state.dart';

export 'reports_event.dart';
export 'reports_state.dart';

/// Statuses that count as "the slot was actually taken" for occupancy,
/// daily-density and ink-usage purposes.
const _kActiveStatuses = {'confirmed', 'completed', 'no_show'};

const _kDayKeys = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];

class ReportsBloc extends Bloc<ReportsEvent, ReportsState> {
  final PaymentRepository _paymentRepository;
  final AppointmentRepository _appointmentRepository;
  final ArtistRepository _artistRepository;
  final ExpenseRepository _expenseRepository;
  final PayoutRepository _payoutRepository;

  // Raw 6-month cache — period changes recompute from these without refetching.
  List<PaymentModel> _payments = [];
  List<AppointmentModel> _appointments = [];
  List<ArtistModel> _artists = [];
  List<ExpenseModel> _expenses = [];
  List<PayoutModel> _payouts = [];
  String? _locationId;

  ReportsBloc({
    required PaymentRepository paymentRepository,
    required AppointmentRepository appointmentRepository,
    required ArtistRepository artistRepository,
    required ExpenseRepository expenseRepository,
    required PayoutRepository payoutRepository,
  })  : _paymentRepository = paymentRepository,
        _appointmentRepository = appointmentRepository,
        _artistRepository = artistRepository,
        _expenseRepository = expenseRepository,
        _payoutRepository = payoutRepository,
        super(const ReportsInitial()) {
    on<LoadReports>(_onLoadReports);
    on<ChangeReportPeriod>(_onChangeReportPeriod);
    on<ChangeReportLocation>(_onChangeReportLocation);
  }

  Future<void> _onLoadReports(
    LoadReports event,
    Emitter<ReportsState> emit,
  ) async {
    emit(const ReportsLoading());
    try {
      final now = DateTime.now();
      final windowStart = DateTime(now.year, now.month - 5, 1);
      final windowEnd =
          DateTime(now.year, now.month + 1, 1).subtract(const Duration(seconds: 1));

      final results = await Future.wait([
        _paymentRepository.fetchPayments(windowStart, windowEnd),
        _appointmentRepository.fetchAppointmentsLean(windowStart, windowEnd),
        _artistRepository.fetchArtists(),
        _expenseRepository.fetchExpenses(windowStart, windowEnd),
        // Payouts take an exclusive end; the other fetches an inclusive one.
        _payoutRepository.fetchPayoutsBetween(
            windowStart, DateTime(now.year, now.month + 1, 1)),
      ]);
      _payments = results[0] as List<PaymentModel>;
      _appointments = results[1] as List<AppointmentModel>;
      _artists = results[2] as List<ArtistModel>;
      _expenses = results[3] as List<ExpenseModel>;
      _payouts = results[4] as List<PayoutModel>;

      final period =
          state is ReportsLoaded ? (state as ReportsLoaded).period : ReportPeriod.thisMonth;
      emit(_compute(period));
    } catch (e) {
      emit(ReportsError(e.toString()));
    }
  }

  void _onChangeReportLocation(
    ChangeReportLocation event,
    Emitter<ReportsState> emit,
  ) {
    _locationId = event.locationId;
    final current = state;
    if (current is ReportsLoaded) emit(_compute(current.period));
  }

  void _onChangeReportPeriod(
    ChangeReportPeriod event,
    Emitter<ReportsState> emit,
  ) {
    if (state is! ReportsLoaded) return;
    emit(_compute(event.period));
  }

  ReportsLoaded _compute(ReportPeriod period) {
    // Branch filter: revenue, occupancy, no-shows and inks for one branch.
    // Net for a branch is its revenue minus the expenses booked to it;
    // shared (branchless) expenses and payouts are studio-wide and left
    // out, which the view says under the figure.
    final loc = _locationId;
    final payments =
        loc == null ? _payments : _payments.where((p) => p.locationId == loc).toList();
    final appointments = loc == null
        ? _appointments
        : _appointments.where((a) => a.locationId == loc).toList();
    final now = DateTime.now();
    final (periodStart, periodEnd) = switch (period) {
      ReportPeriod.thisMonth => (
          DateTime(now.year, now.month, 1),
          DateTime(now.year, now.month + 1, 1).subtract(const Duration(seconds: 1)),
        ),
      ReportPeriod.lastMonth => (
          DateTime(now.year, now.month - 1, 1),
          DateTime(now.year, now.month, 1).subtract(const Duration(seconds: 1)),
        ),
      ReportPeriod.last6Months => (
          DateTime(now.year, now.month - 5, 1),
          DateTime(now.year, now.month + 1, 1).subtract(const Duration(seconds: 1)),
        ),
    };

    bool inPeriod(DateTime? d) =>
        d != null && !d.isBefore(periodStart) && !d.isAfter(periodEnd);

    // Revenue trend: always the trailing 6 months, independent of period.
    final monthlyRevenue = <MonthlyRevenue>[];
    for (var i = 5; i >= 0; i--) {
      final month = DateTime(now.year, now.month - i, 1);
      final nextMonth = DateTime(month.year, month.month + 1, 1);
      final total = payments
          .where((p) =>
              p.paymentDate != null &&
              !p.paymentDate!.isBefore(month) &&
              p.paymentDate!.isBefore(nextMonth))
          .fold<double>(0, (sum, p) => sum + p.amount);
      monthlyRevenue.add(MonthlyRevenue(month, total));
    }

    final periodRevenue = payments
        .where((p) => inPeriod(p.paymentDate))
        .fold<double>(0, (sum, p) => sum + p.amount);

    // Cash basis on both sides: what came in against what went out,
    // including what was actually paid to artists (not what they earned).
    final periodExpenses = _expenses
        .where((e) => inPeriod(e.expenseDate) && (loc == null || e.locationId == loc))
        .fold<double>(0, (sum, e) => sum + e.amount);
    final periodProductRevenue = payments
        .where((p) => p.isProductSale && inPeriod(p.paymentDate))
        .fold<double>(0, (sum, p) => sum + p.amount);
    final periodPayouts = loc != null
        ? 0.0
        : _payouts
            .where((p) => inPeriod(p.paidAt))
            .fold<double>(0, (sum, p) => sum + p.amount);

    final periodAppointments =
        appointments.where((a) => inPeriod(a.appointmentDate)).toList();
    final active =
        periodAppointments.where((a) => _kActiveStatuses.contains(a.status)).toList();

    // Occupancy = days with >=1 active appointment / open days in period.
    // Appointments carry no duration (single timestamp), so day-granularity is
    // the honest metric here; switch to booked-hours/available-hours once
    // appointments gain an end time.
    final busyDayKeys = active
        .map((a) => DateTime(
            a.appointmentDate.year, a.appointmentDate.month, a.appointmentDate.day))
        .toSet();

    final openWeekdays = _openWeekdays();
    var openDays = 0;
    for (var day = periodStart;
        !day.isAfter(periodEnd);
        day = DateTime(day.year, day.month, day.day + 1)) {
      if (openWeekdays.contains(day.weekday)) openDays++;
    }

    final decided = periodAppointments
        .where((a) => _kActiveStatuses.contains(a.status))
        .length;
    final noShows =
        periodAppointments.where((a) => a.status == 'no_show').length;
    final double? noShowRate = decided == 0 ? null : noShows / decided;

    // Daily density: per-day buckets for single-month periods, per-month
    // buckets for the 6-month view (keeps the bar count readable).
    final dailyCounts = <DateTime, int>{};
    for (final a in active) {
      final bucket = period == ReportPeriod.last6Months
          ? DateTime(a.appointmentDate.year, a.appointmentDate.month, 1)
          : DateTime(a.appointmentDate.year, a.appointmentDate.month,
              a.appointmentDate.day);
      dailyCounts[bucket] = (dailyCounts[bucket] ?? 0) + 1;
    }

    // Top inks across non-cancelled appointments in the period.
    final usage = <String, InkUsage>{};
    for (final a in active) {
      for (final ink in a.inks ?? const []) {
        final id = ink.id;
        if (id == null) continue;
        final existing = usage[id];
        usage[id] = InkUsage(ink, (existing?.count ?? 0) + 1);
      }
    }
    final topInks = usage.values.toList()
      ..sort((a, b) => b.count.compareTo(a.count));

    return ReportsLoaded(
      period: period,
      locationId: loc,
      monthlyRevenue: monthlyRevenue,
      periodRevenue: periodRevenue,
      periodExpenses: periodExpenses,
      periodProductRevenue: periodProductRevenue,
      periodPayouts: periodPayouts,
      busyDays: busyDayKeys.length,
      openDays: openDays,
      noShowRate: noShowRate,
      dailyCounts: dailyCounts,
      topInks: topInks.take(5).toList(),
    );
  }

  /// Union of weekdays any artist works (DateTime.weekday values, 1=Mon).
  /// Falls back to all days when nobody has configured working hours yet.
  Set<int> _openWeekdays() {
    final open = <int>{};
    for (final artist in _artists) {
      for (var i = 0; i < _kDayKeys.length; i++) {
        final entry = artist.workingHours[_kDayKeys[i]] as Map<String, dynamic>?;
        if (entry?['enabled'] == true) open.add(i + 1);
      }
    }
    return open.isEmpty ? {1, 2, 3, 4, 5, 6, 7} : open;
  }
}
