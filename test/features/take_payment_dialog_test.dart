// Recording a payment is the one place in the app where a typo costs the
// studio money, so the amount field gets its own tests. Until 2026-09-24 the
// validator accepted any non-empty string and the parse fell back to 0.00,
// which meant a Turkish decimal comma quietly recorded a zero payment.

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inkflow/core/enums/app_currency.dart';
import 'package:inkflow/core/enums/payment_method.dart';
import 'package:inkflow/core/services/analytics_service.dart';
import 'package:inkflow/data/models/appointment_model.dart';
import 'package:inkflow/data/models/payment_model.dart';
import 'package:inkflow/data/models/studio_model.dart';
import 'package:inkflow/data/repositories/payment_repository.dart';
import 'package:inkflow/data/repositories/studio_repository.dart';
import 'package:inkflow/features/appointments/views/take_payment_dialog.dart';
import 'package:inkflow/features/finance/bloc/payment_bloc.dart';
import 'package:inkflow/features/settings/bloc/studio_bloc.dart';

import '../helpers/test_harness.dart';

class _FakeStudioRepository extends StudioRepository {
  _FakeStudioRepository() : super(client: stubSupabaseClient());

  @override
  Future<StudioModel> fetchMyStudio() async => const StudioModel(
        id: 'studio-1',
        name: 'Test Stüdyo',
        currency: AppCurrency.tryLira,
        slug: 'test-studyo',
      );
}

/// Records what the dialog tried to save instead of talking to Supabase.
class _RecordingPaymentRepository extends PaymentRepository {
  _RecordingPaymentRepository() : super(client: stubSupabaseClient());

  final List<PaymentModel> saved = [];

  @override
  Future<PaymentModel> addPayment(PaymentModel payment) async {
    saved.add(payment);
    return payment;
  }

  @override
  Future<List<PaymentModel>> addPayments(List<PaymentModel> payments) async {
    saved.addAll(payments);
    return payments;
  }

  @override
  Future<List<PaymentModel>> fetchPayments(DateTime start, DateTime end) async =>
      [];
}

final _appointment = AppointmentModel(
  id: 'a1',
  customerId: 'c1',
  appointmentDate: DateTime(2026, 9, 24, 14),
);

Widget _wrap(_RecordingPaymentRepository payments) {
  return MultiBlocProvider(
    providers: [
      RepositoryProvider<AnalyticsService>(create: (_) => AnalyticsService()),
      BlocProvider(
        create: (_) =>
            StudioBloc(repository: _FakeStudioRepository())..add(LoadStudio()),
      ),
      BlocProvider(create: (_) => PaymentBloc(paymentRepository: payments)),
    ],
    child: wrapWithApp(TakePaymentDialog(appointment: _appointment)),
  );
}

Finder _amountField() => find.byType(TextFormField);

Future<void> _save(WidgetTester tester) async {
  await tester.tap(find.byType(ElevatedButton));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('renders', (tester) async {
    final payments = _RecordingPaymentRepository();
    await tester.pumpWidget(_wrap(payments));
    await tester.pumpAndSettle();

    expectNoOverflow(tester);
    expect(_amountField(), findsOneWidget);
    expect(find.byType(DropdownButtonFormField<String>), findsOneWidget);
    expect(find.byType(DropdownButtonFormField<PaymentMethod>), findsOneWidget);
  });

  testWidgets('saves a plain amount', (tester) async {
    final payments = _RecordingPaymentRepository();
    await tester.pumpWidget(_wrap(payments));
    await tester.pumpAndSettle();

    await tester.enterText(_amountField(), '1500');
    await _save(tester);

    expect(payments.saved.single.amount, 1500);
    expect(payments.saved.single.paymentType, 'full');
    expect(payments.saved.single.paymentMethod, 'cash');
  });

  testWidgets('saves an amount typed with a Turkish decimal comma',
      (tester) async {
    // This is the bug: "1500,50" used to parse as null and land in the
    // database as 0.00, with no error shown and the dialog closing happily.
    final payments = _RecordingPaymentRepository();
    await tester.pumpWidget(_wrap(payments));
    await tester.pumpAndSettle();

    await tester.enterText(_amountField(), '1500,50');
    await _save(tester);

    expect(payments.saved.single.amount, 1500.50);
  });

  testWidgets('still accepts a decimal point', (tester) async {
    final payments = _RecordingPaymentRepository();
    await tester.pumpWidget(_wrap(payments));
    await tester.pumpAndSettle();

    await tester.enterText(_amountField(), '1500.50');
    await _save(tester);

    expect(payments.saved.single.amount, 1500.50);
  });

  group('refuses to record a payment it cannot read', () {
    for (final entry in {
      'text': 'abc',
      'an empty field': '',
      'zero': '0',
      'a negative amount': '-100',
    }.entries) {
      testWidgets(entry.key, (tester) async {
        final payments = _RecordingPaymentRepository();
        await tester.pumpWidget(_wrap(payments));
        await tester.pumpAndSettle();

        await tester.enterText(_amountField(), entry.value);
        await _save(tester);

        expect(payments.saved, isEmpty);
        // The dialog stays open so the mistake can be corrected.
        expect(find.byType(TakePaymentDialog), findsOneWidget);
        expectNoOverflow(tester);
      });
    }
  });

  group('split payment', () {
    Future<void> addLine(WidgetTester tester) async {
      await tester.tap(find.byIcon(Icons.add));
      await tester.pumpAndSettle();
    }

    testWidgets('saves one row per method, sharing type and timestamp',
        (tester) async {
      final payments = _RecordingPaymentRepository();
      await tester.pumpWidget(_wrap(payments));
      await tester.pumpAndSettle();

      await addLine(tester);
      // The new row picks the first method not already used.
      expect(find.byType(DropdownButtonFormField<PaymentMethod>),
          findsNWidgets(2));
      await tester.enterText(_amountField().at(0), '1000');
      await tester.enterText(_amountField().at(1), '500,50');
      await tester.pumpAndSettle();
      expectNoOverflow(tester);
      await _save(tester);

      expect(payments.saved.map((p) => p.amount), [1000, 500.50]);
      expect(payments.saved.map((p) => p.paymentMethod),
          ['cash', 'credit_card']);
      expect(payments.saved.map((p) => p.paymentType).toSet(), {'full'});
      expect(payments.saved.map((p) => p.paymentDate).toSet().length, 1);
    });

    testWidgets('offers at most one row per method', (tester) async {
      final payments = _RecordingPaymentRepository();
      await tester.pumpWidget(_wrap(payments));
      await tester.pumpAndSettle();

      await addLine(tester);
      await addLine(tester);
      expect(_amountField(), findsNWidgets(3));
      expect(find.byIcon(Icons.add), findsNothing);
    });

    testWidgets('a removed row is not saved', (tester) async {
      final payments = _RecordingPaymentRepository();
      await tester.pumpWidget(_wrap(payments));
      await tester.pumpAndSettle();

      await addLine(tester);
      await tester.enterText(_amountField().at(0), '700');
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();
      await _save(tester);

      expect(payments.saved.single.amount, 700);
    });

    testWidgets('one unreadable row blocks the whole payment', (tester) async {
      final payments = _RecordingPaymentRepository();
      await tester.pumpWidget(_wrap(payments));
      await tester.pumpAndSettle();

      await addLine(tester);
      await tester.enterText(_amountField().at(0), '1000');
      await tester.enterText(_amountField().at(1), 'abc');
      await _save(tester);

      expect(payments.saved, isEmpty);
    });
  });

  testWidgets('stays usable with the keyboard up', (tester) async {
    // 375x667 with a ~300pt keyboard: Dialog adds viewInsets to its own
    // padding, so the dialog gets about 320pt of height for a title, three
    // fields and a button row. Before the scroll view went in, Save was off
    // the bottom with no way to reach it.
    //
    // 375 rather than the 320 used elsewhere in these tests: at 320 the only
    // thing that overflows is DropdownButtonFormField's own internal row,
    // because flutter_test draws each glyph as a full em square and makes
    // "Kredi Kartı" about twice its real width. That is a measurement
    // artefact, not something to change the app for.
    tester.view.physicalSize = const Size(375 * 3, 667 * 3);
    tester.view.devicePixelRatio = 3.0;
    tester.view.viewInsets = FakeViewPadding(bottom: 300 * 3);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);

    final payments = _RecordingPaymentRepository();
    await tester.pumpWidget(_wrap(payments));
    await tester.pumpAndSettle();

    expectNoOverflow(tester);

    await tester.enterText(_amountField(), '900');
    await tester.scrollUntilVisible(
      find.byType(ElevatedButton),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await _save(tester);

    // Reached it, tapped it, and the payment went through.
    expect(payments.saved.single.amount, 900);
  });
}
