// The Overview's Net card: collected revenue minus expenses minus what was
// actually paid out to artists, all inside the selected period.

import 'package:flutter_test/flutter_test.dart';
import 'package:inkflow/core/enums/expense_category.dart';
import 'package:inkflow/data/models/appointment_model.dart';
import 'package:inkflow/data/models/artist_model.dart';
import 'package:inkflow/data/models/expense_model.dart';
import 'package:inkflow/data/models/payment_model.dart';
import 'package:inkflow/data/models/payout_model.dart';
import 'package:inkflow/data/repositories/appointment_repository.dart';
import 'package:inkflow/data/repositories/artist_repository.dart';
import 'package:inkflow/data/repositories/expense_repository.dart';
import 'package:inkflow/data/repositories/payment_repository.dart';
import 'package:inkflow/data/repositories/payout_repository.dart';
import 'package:inkflow/features/finance/bloc/reports_bloc.dart';

import '../helpers/test_harness.dart';

final _now = DateTime.now();
final _thisMonth = DateTime(_now.year, _now.month, 1, 12);
final _lastMonth = DateTime(_now.year, _now.month - 1, 15, 12);

class _Payments extends PaymentRepository {
  _Payments() : super(client: stubSupabaseClient());
  @override
  Future<List<PaymentModel>> fetchPayments(DateTime start, DateTime end) async => [
        PaymentModel(amount: 10000, paymentDate: _thisMonth),
        PaymentModel(amount: 7000, paymentDate: _lastMonth),
      ];
}

class _Appointments extends AppointmentRepository {
  _Appointments() : super(client: stubSupabaseClient());
  @override
  Future<List<AppointmentModel>> fetchAppointmentsLean(DateTime start, DateTime end) async => [];
}

class _Artists extends ArtistRepository {
  _Artists() : super(client: stubSupabaseClient());
  @override
  Future<List<ArtistModel>> fetchArtists() async => [];
}

class _Expenses extends ExpenseRepository {
  _Expenses() : super(client: stubSupabaseClient());
  @override
  Future<List<ExpenseModel>> fetchExpenses(DateTime start, DateTime end) async => [
        ExpenseModel(category: ExpenseCategory.rent, amount: 3000, expenseDate: _thisMonth),
        ExpenseModel(category: ExpenseCategory.rent, amount: 3000, expenseDate: _lastMonth),
      ];
}

class _Payouts extends PayoutRepository {
  _Payouts() : super(client: stubSupabaseClient());
  @override
  Future<List<PayoutModel>> fetchPayoutsBetween(DateTime start, DateTime end) async => [
        PayoutModel(artistId: 'a1', amount: 2500, paidAt: _thisMonth),
        PayoutModel(artistId: 'a1', amount: 1000, paidAt: _lastMonth),
      ];
}

ReportsBloc _bloc() => ReportsBloc(
      paymentRepository: _Payments(),
      appointmentRepository: _Appointments(),
      artistRepository: _Artists(),
      expenseRepository: _Expenses(),
      payoutRepository: _Payouts(),
    );

void main() {
  test('net for this month counts only this month', () async {
    final bloc = _bloc()..add(const LoadReports());
    final state = await bloc.stream.firstWhere((s) => s is ReportsLoaded) as ReportsLoaded;

    expect(state.periodRevenue, 10000);
    expect(state.periodExpenses, 3000);
    expect(state.periodPayouts, 2500);
    expect(state.periodNet, 4500);
    await bloc.close();
  });

  test('changing the period recomputes net from the cache', () async {
    final bloc = _bloc()..add(const LoadReports());
    await bloc.stream.firstWhere((s) => s is ReportsLoaded);
    bloc.add(const ChangeReportPeriod(ReportPeriod.lastMonth));
    final state = await bloc.stream.firstWhere(
            (s) => s is ReportsLoaded && s.period == ReportPeriod.lastMonth)
        as ReportsLoaded;

    expect(state.periodNet, 7000 - 3000 - 1000);
    await bloc.close();
  });
}
