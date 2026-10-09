// Pay types: commission, fixed, fixed + bonus. The type is derived from the
// commission rate and the monthly salary, so the rules live on the model;
// the dialog only has to write the right two numbers.

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:inkflow/core/enums/app_currency.dart';
import 'package:inkflow/core/utils/pay_label.dart';
import 'package:inkflow/data/models/artist_model.dart';
import 'package:inkflow/data/models/studio_model.dart';
import 'package:inkflow/data/repositories/artist_repository.dart';
import 'package:inkflow/data/repositories/studio_repository.dart';
import 'package:inkflow/features/settings/bloc/studio_bloc.dart';
import 'package:inkflow/features/staff/bloc/staff_bloc.dart';
import 'package:inkflow/features/staff/views/staff_screen.dart';
import 'package:inkflow/l10n/app_localizations.dart';

import '../helpers/test_harness.dart';

class _Studio extends StudioRepository {
  _Studio() : super(client: stubSupabaseClient());

  @override
  Future<StudioModel> fetchMyStudio() async => const StudioModel(
        id: 'studio-1',
        name: 'Test Stüdyo',
        currency: AppCurrency.tryLira,
        slug: 'test-studyo',
      );
}

class _Artists extends ArtistRepository {
  _Artists(this.artists) : super(client: stubSupabaseClient());

  List<ArtistModel> artists;
  final List<(String, double)> rates = [];
  final List<(String, double, DateTime)> salaries = [];

  @override
  Future<List<ArtistModel>> fetchArtists() async => List.of(artists);

  @override
  ArtistModel? findCurrentArtist(List<ArtistModel> artists) => artists.first;

  @override
  Future<void> updateCommission(String id, double rate) async => rates.add((id, rate));

  @override
  Future<void> setSalary(String id, double amount, DateTime fromMonth) async =>
      salaries.add((id, amount, fromMonth));
}

void main() {
  group('model', () {
    test('pay type follows rate and salary', () {
      expect(const ArtistModel(name: 'a', commissionRate: 60).payType,
          PayType.commission);
      expect(const ArtistModel(name: 'a', monthlySalary: 20000).payType, PayType.fixed);
      expect(
          const ArtistModel(name: 'a', commissionRate: 20, monthlySalary: 20000).payType,
          PayType.fixedPlusCommission);
      expect(const ArtistModel(name: 'a', monthlySalary: 0).payType, PayType.commission);
    });

    test('salary in force is the latest term not after the month', () {
      final terms = [
        {'effective_month': '2026-06-01', 'monthly_amount': 15000},
        {'effective_month': '2026-09-01', 'monthly_amount': 20000},
        {'effective_month': '2026-12-01', 'monthly_amount': 25000},
      ];
      expect(ArtistModel.salaryFor(terms, DateTime(2026, 10, 9)), 20000);
      expect(ArtistModel.salaryFor(terms, DateTime(2026, 9, 1)), 20000);
      expect(ArtistModel.salaryFor(terms, DateTime(2026, 5, 31)), isNull);
      expect(ArtistModel.salaryFor(const [], DateTime(2026, 10)), isNull);
      expect(
          ArtistModel.fromJson({
            'name': 'a',
            'artist_salaries': terms,
          }).monthlySalary,
          isNotNull);
    });

    test('labels', () async {
      final l10n = await AppLocalizations.delegate.load(const Locale('tr'));
      final money = NumberFormat.currency(locale: 'tr_TR', symbol: '₺', decimalDigits: 0);
      expect(payLabel(const ArtistModel(name: 'a', commissionRate: 60), l10n, money), '%60');
      expect(payLabel(const ArtistModel(name: 'a', monthlySalary: 20000), l10n, money),
          'Sabit ₺20.000');
      expect(
          payLabel(const ArtistModel(name: 'a', commissionRate: 20, monthlySalary: 20000),
              l10n, money),
          'Sabit ₺20.000 + %20');
    });
  });

  group('pay dialog', () {
    const owner = ArtistModel(id: 'o', name: 'Ali Aydoğdu', role: 'owner');
    const selin = ArtistModel(id: 's', name: 'Selin Koç', commissionRate: 60);

    Widget wrap(_Artists repo) => MultiBlocProvider(
          providers: [
            locationProvider(),
            BlocProvider(create: (_) => StudioBloc(repository: _Studio())..add(LoadStudio())),
            BlocProvider(
              create: (_) => StaffBloc(repository: repo)..add(const LoadArtists()),
            ),
          ],
          child: wrapWithApp(const StaffScreen()),
        );

    Future<void> openPay(WidgetTester tester) async {
      await tester.tap(find.text('Selin Koç'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hakediş ayarı'));
      await tester.pumpAndSettle();
    }

    testWidgets('fixed + bonus writes both numbers', (tester) async {
      final repo = _Artists([owner, selin]);
      await tester.pumpWidget(wrap(repo));
      await tester.pumpAndSettle();
      await openPay(tester);
      expectNoOverflow(tester);

      await tester.tap(find.text('Sabit + prim'));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextFormField, 'Aylık sabit'), '20.000');
      await tester.enterText(find.widgetWithText(TextFormField, 'Prim oranı (%)'), '20');
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();

      expect(repo.rates, [('s', 20.0)]);
      expect(repo.salaries.single.$1, 's');
      expect(repo.salaries.single.$2, 20000);
    });

    testWidgets('fixed sets the rate to zero; salary required', (tester) async {
      final repo = _Artists([owner, selin]);
      await tester.pumpWidget(wrap(repo));
      await tester.pumpAndSettle();
      await openPay(tester);

      await tester.tap(find.text('Sabit').first);
      await tester.pumpAndSettle();
      expect(find.widgetWithText(TextFormField, 'Komisyon oranı (%)'), findsNothing);

      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();
      expect(repo.salaries, isEmpty, reason: 'empty salary must not save');

      await tester.enterText(find.widgetWithText(TextFormField, 'Aylık sabit'), '25000');
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();
      expect(repo.rates, [('s', 0.0)]);
      expect(repo.salaries.single.$2, 25000);
    });

    testWidgets('an unchanged commission writes nothing', (tester) async {
      final repo = _Artists([owner, selin]);
      await tester.pumpWidget(wrap(repo));
      await tester.pumpAndSettle();
      await openPay(tester);

      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();
      expect(repo.rates, isEmpty);
      expect(repo.salaries, isEmpty);
    });
  });
}
