// End-of-day closing: the system totals per payment method against what the
// owner counted. The numbers are the whole point, so they are tested both on
// the model and through the sheet.

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:inkflow/core/enums/payment_method.dart';
import 'package:inkflow/data/models/day_closing_model.dart';
import 'package:inkflow/data/models/payment_model.dart';
import 'package:inkflow/data/repositories/day_closing_repository.dart';
import 'package:inkflow/data/repositories/payment_repository.dart';
import 'package:inkflow/features/finance/bloc/day_closing_bloc.dart';
import 'package:inkflow/features/finance/views/day_closing_widgets.dart';

import '../helpers/test_harness.dart';

final _today = DateTime.now();

class _Payments extends PaymentRepository {
  _Payments() : super(client: stubSupabaseClient());

  @override
  Future<List<PaymentModel>> fetchPayments(DateTime start, DateTime end) async => [
        PaymentModel(amount: 3000, paymentMethod: 'cash', paymentDate: _today),
        PaymentModel(amount: 500.5, paymentMethod: 'cash', paymentDate: _today),
        PaymentModel(amount: 1500, paymentMethod: 'credit_card', paymentDate: _today),
        // No method: nothing to count it against, so it is left out.
        PaymentModel(amount: 999, paymentDate: _today),
      ];
}

class _Closings extends DayClosingRepository {
  _Closings([this.existing = const []]) : super(client: stubSupabaseClient());

  final List<DayClosingModel> existing;
  final List<DayClosingModel> added = [];
  final List<String> deleted = [];

  @override
  Future<List<DayClosingModel>> fetchRecent({int limit = 60}) async =>
      [...added, ...existing];

  @override
  Future<void> addClosing(DayClosingModel closing) async => added.add(closing);

  @override
  Future<void> deleteClosing(String id) async => deleted.add(id);
}

final _formatter = NumberFormat.currency(locale: 'tr_TR', symbol: '₺');

Widget _wrap(_Closings closings) {
  return MultiRepositoryProvider(
    providers: [RepositoryProvider<PaymentRepository>(create: (_) => _Payments())],
    child: BlocProvider(
      create: (_) => DayClosingBloc(repository: closings),
      child: wrapWithApp(
        Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: DayClosingCard(formatter: _formatter),
          ),
        ),
      ),
    ),
  );
}

void main() {
  group('model', () {
    test('totals by method ignore payments without a method', () {
      final totals = DayClosingModel.totalsByMethod([
        PaymentModel(amount: 100, paymentMethod: 'cash'),
        PaymentModel(amount: 50, paymentMethod: 'cash'),
        PaymentModel(amount: 70, paymentMethod: 'bank_transfer'),
        PaymentModel(amount: 999),
        PaymentModel(amount: 1, paymentMethod: 'crypto'),
      ]);
      expect(totals, {
        PaymentMethod.cash: 150,
        PaymentMethod.card: 0,
        PaymentMethod.bankTransfer: 70,
      });
    });

    test('differences only for counted methods', () {
      final c = DayClosingModel(
        closingDate: DateTime(2026, 10, 8),
        expected: const {PaymentMethod.cash: 3000, PaymentMethod.card: 1500},
        counted: const {PaymentMethod.cash: 2950},
      );
      expect(c.differenceFor(PaymentMethod.cash), -50);
      expect(c.differenceFor(PaymentMethod.card), isNull);
      expect(c.totalDifference, -50);
    });

    test('JSON round trip keeps blanks blank', () {
      final c = DayClosingModel(
        closingDate: DateTime(2026, 3, 7, 18, 30),
        expected: const {PaymentMethod.cash: 3000},
        counted: const {PaymentMethod.cash: 3100},
        note: 'bahşiş',
      );
      final json = c.toJson();
      expect(json['closing_date'], '2026-03-07');
      expect(json['counted_card'], isNull);
      expect(json['expected_transfer'], 0);

      final back = DayClosingModel.fromJson({...json, 'id': 'x'});
      expect(back.counted, {PaymentMethod.cash: 3100});
      expect(back.expectedFor(PaymentMethod.cash), 3000);
      expect(back.note, 'bahşiş');
    });
  });

  group('sheet', () {
    testWidgets('closes the day with what was counted', (tester) async {
      final closings = _Closings();
      await tester.pumpWidget(_wrap(closings));
      await tester.pumpAndSettle();
      expectNoOverflow(tester);
      expect(find.text('Bugün henüz kapatılmadı'), findsOneWidget);

      await tester.tap(find.text('Günü kapat'));
      await tester.pumpAndSettle();
      expectNoOverflow(tester);

      // Recorded totals: cash 3.500,50, card 1.500, transfer 0.
      expect(find.textContaining('3.500,50'), findsOneWidget);

      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), '3450,50'); // cash, 50 short
      await tester.enterText(fields.at(1), '1500'); // card matches
      // transfer left blank: not counted
      await tester.pumpAndSettle();
      expect(find.text('Tutuyor'), findsOneWidget);

      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();

      final saved = closings.added.single;
      expect(saved.expectedFor(PaymentMethod.cash), 3500.5);
      expect(saved.counted, {PaymentMethod.cash: 3450.5, PaymentMethod.card: 1500});
      expect(saved.totalDifference, -50);
      // The card now reports today as closed.
      expect(find.textContaining('Bugün kapatıldı'), findsOneWidget);
    });

    testWidgets('an already closed day shows the closing and can be deleted',
        (tester) async {
      final closings = _Closings([
        DayClosingModel(
          id: 'c1',
          closingDate: DateTime(_today.year, _today.month, _today.day),
          expected: const {PaymentMethod.cash: 3000},
          counted: const {PaymentMethod.cash: 3000},
          createdAt: _today,
        ),
      ]);
      await tester.pumpWidget(_wrap(closings));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Günü kapat'));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsNothing);
      expect(find.text('Kapanışı sil'), findsOneWidget);

      await tester.tap(find.text('Kapanışı sil'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sil'));
      await tester.pumpAndSettle();

      expect(closings.deleted, ['c1']);
    });

    testWidgets('history lists past closings', (tester) async {
      final closings = _Closings([
        DayClosingModel(
          id: 'c1',
          closingDate: DateTime(2026, 10, 7),
          expected: const {PaymentMethod.cash: 3000},
          counted: const {PaymentMethod.cash: 2900},
        ),
      ]);
      await tester.pumpWidget(_wrap(closings));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Gün sonu'));
      await tester.pumpAndSettle();
      expectNoOverflow(tester);
      expect(find.textContaining('-₺100,00'), findsWidgets);
    });

    testWidgets('renders on a narrow phone', (tester) async {
      tester.view.physicalSize = const Size(320 * 3, 568 * 3);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_wrap(_Closings()));
      await tester.pumpAndSettle();
      expectNoOverflow(tester);
      await tester.tap(find.text('Günü kapat'));
      await tester.pumpAndSettle();
      expectNoOverflow(tester);
    });
  });
}
