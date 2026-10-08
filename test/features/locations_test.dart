// Multi-location: branch list management, and that branch UI appears only
// with two or more active branches.

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inkflow/core/enums/expense_category.dart';
import 'package:inkflow/data/models/appointment_model.dart';
import 'package:inkflow/data/models/artist_model.dart';
import 'package:inkflow/data/models/expense_model.dart';
import 'package:inkflow/data/models/location_model.dart';
import 'package:inkflow/data/models/payment_model.dart';
import 'package:inkflow/data/models/payout_model.dart';
import 'package:inkflow/data/repositories/appointment_repository.dart';
import 'package:inkflow/data/repositories/artist_repository.dart';
import 'package:inkflow/data/repositories/expense_repository.dart';
import 'package:inkflow/data/repositories/payment_repository.dart';
import 'package:inkflow/data/repositories/payout_repository.dart';
import 'package:inkflow/features/finance/bloc/reports_bloc.dart';
import 'package:inkflow/features/settings/bloc/location_cubit.dart';
import 'package:inkflow/features/settings/views/locations_screen.dart';

import '../helpers/test_harness.dart';

final _now = DateTime.now();

class _Payments extends PaymentRepository {
  _Payments() : super(client: stubSupabaseClient());
  @override
  Future<List<PaymentModel>> fetchPayments(DateTime s, DateTime e) async => [
        PaymentModel(amount: 1000, paymentDate: _now, locationId: 'a'),
        PaymentModel(amount: 400, paymentDate: _now, locationId: 'b'),
        PaymentModel(amount: 50, paymentDate: _now),
      ];
}

class _Appointments extends AppointmentRepository {
  _Appointments() : super(client: stubSupabaseClient());
  @override
  Future<List<AppointmentModel>> fetchAppointmentsLean(DateTime s, DateTime e) async => [];
}

class _Artists extends ArtistRepository {
  _Artists() : super(client: stubSupabaseClient());
  @override
  Future<List<ArtistModel>> fetchArtists() async => [];
}

class _Expenses extends ExpenseRepository {
  _Expenses() : super(client: stubSupabaseClient());
  @override
  Future<List<ExpenseModel>> fetchExpenses(DateTime s, DateTime e) async =>
      [ExpenseModel(category: ExpenseCategory.rent, amount: 10, expenseDate: _now)];
}

class _Payouts extends PayoutRepository {
  _Payouts() : super(client: stubSupabaseClient());
  @override
  Future<List<PayoutModel>> fetchPayoutsBetween(DateTime s, DateTime e) async => [];
}

void main() {
  test('branch UI only from two active branches', () {
    expect(const LocationState().isMultiLocation, isFalse);
    expect(const LocationState(all: [LocationModel(id: 'a', name: 'A')]).isMultiLocation,
        isFalse);
    expect(
        const LocationState(all: [
          LocationModel(id: 'a', name: 'A'),
          LocationModel(id: 'b', name: 'B', isActive: false),
        ]).isMultiLocation,
        isFalse,
        reason: 'an inactive branch does not count');
    const two = LocationState(all: [
      LocationModel(id: 'a', name: 'A'),
      LocationModel(id: 'b', name: 'B'),
    ]);
    expect(two.isMultiLocation, isTrue);
    expect(two.nameOf('b'), 'B');
    expect(two.nameOf(null), isNull);
  });

  test('reports narrow revenue to a branch and back', () async {
    final bloc = ReportsBloc(
      paymentRepository: _Payments(),
      appointmentRepository: _Appointments(),
      artistRepository: _Artists(),
      expenseRepository: _Expenses(),
      payoutRepository: _Payouts(),
    )..add(const LoadReports());
    var s = await bloc.stream.firstWhere((s) => s is ReportsLoaded) as ReportsLoaded;
    expect(s.periodRevenue, 1450);

    bloc.add(const ChangeReportLocation('a'));
    s = await bloc.stream.firstWhere((s) => s is ReportsLoaded) as ReportsLoaded;
    expect(s.periodRevenue, 1000);
    expect(s.locationId, 'a');

    bloc.add(const ChangeReportLocation(null));
    s = await bloc.stream.firstWhere((s) => s is ReportsLoaded) as ReportsLoaded;
    expect(s.periodRevenue, 1450);
    await bloc.close();
  });

  testWidgets('locations screen adds and deactivates a branch', (tester) async {
    final repo = FakeLocationRepository(const [LocationModel(id: 'l1', name: 'Kadıköy')]);
    await tester.pumpWidget(BlocProvider(
      create: (_) => LocationCubit(repository: repo),
      child: wrapWithApp(const LocationsScreen()),
    ));
    await tester.pumpAndSettle();
    expectNoOverflow(tester);
    expect(find.text('Kadıköy'), findsOneWidget);

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Şube adı'), 'Beşiktaş');
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(find.text('Beşiktaş'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.more_vert).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pasife al'));
    await tester.pumpAndSettle();
    expect(repo.locations.first.isActive, isFalse);
    expect(find.text('Pasif'), findsOneWidget);
  });

  testWidgets('empty state explains when branches matter', (tester) async {
    await tester.pumpWidget(BlocProvider(
      create: (_) => LocationCubit(repository: FakeLocationRepository()),
      child: wrapWithApp(const LocationsScreen()),
    ));
    await tester.pumpAndSettle();
    expect(find.textContaining('Tek şubeli stüdyoda gerekmez'), findsOneWidget);
  });
}
