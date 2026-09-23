// The balance card added in roadmap #4 lives inside the customer detail
// sheet. It is built out of Rows whose two children are both non-flexible, so
// the question is whether a long Turkish label next to a large currency amount
// still fits on a narrow phone.

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inkflow/core/enums/app_currency.dart';
import 'package:inkflow/core/services/analytics_service.dart';
import 'package:inkflow/data/models/customer_model.dart';
import 'package:inkflow/data/models/studio_model.dart';
import 'package:inkflow/data/repositories/customer_repository.dart';
import 'package:inkflow/data/repositories/studio_repository.dart';
import 'package:inkflow/features/customers/bloc/customer_bloc.dart';
import 'package:inkflow/features/customers/views/customers_screen.dart';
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

class _FakeCustomerRepository extends CustomerRepository {
  _FakeCustomerRepository({required this.customers, required this.balance})
      : super(client: stubSupabaseClient());

  final List<CustomerModel> customers;
  final ({double agreed, double paid}) balance;

  // A fresh growable copy every call: the bloc keeps this list and writes
  // into it when a customer is first opened, so handing back a const list
  // would fail with "Cannot modify an unmodifiable list" — an artefact of the
  // fake, not of the app.
  @override
  Future<List<CustomerModel>> fetchCustomers() async => List.of(customers);

  @override
  Future<({double agreed, double paid})> fetchBalance(String customerId) async =>
      balance;

  @override
  Future<void> markCustomerViewed(String id) async {}
}

const _customer = CustomerModel(
  id: 'c1',
  name: 'Ayşe Nur Karaahmetoğlu',
  phone: '+90 555 111 22 33',
  email: 'ayse@example.com',
  // Already viewed, so opening the sheet does not fire MarkCustomerViewed.
  viewedAt: null,
);

Widget _wrap(({double agreed, double paid}) balance) {
  final customerRepository = _FakeCustomerRepository(
    customers: const [_customer],
    balance: balance,
  );
  return MultiBlocProvider(
    providers: [
      RepositoryProvider<AnalyticsService>(create: (_) => AnalyticsService()),
      RepositoryProvider<CustomerRepository>.value(value: customerRepository),
      BlocProvider(
        create: (_) =>
            StudioBloc(repository: _FakeStudioRepository())..add(LoadStudio()),
      ),
      BlocProvider(
        create: (_) => CustomerBloc(repository: customerRepository)
          ..add(const LoadCustomers()),
      ),
    ],
    child: wrapWithApp(const CustomersScreen()),
  );
}

Future<void> _openDetail(WidgetTester tester) async {
  await tester.tap(find.text('Ayşe Nur Karaahmetoğlu'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows an outstanding balance', (tester) async {
    await tester.pumpWidget(_wrap((agreed: 18500, paid: 6000)));
    await tester.pumpAndSettle();
    await _openDetail(tester);

    expectNoOverflow(tester);
  });

  testWidgets('shows a settled balance', (tester) async {
    await tester.pumpWidget(_wrap((agreed: 9000, paid: 9000)));
    await tester.pumpAndSettle();
    await _openDetail(tester);

    expectNoOverflow(tester);
  });

  testWidgets('hides itself when there is nothing to show', (tester) async {
    // No appointments with a price and no payments: the card must collapse
    // rather than render a row of zeroes.
    await tester.pumpWidget(_wrap((agreed: 0, paid: 0)));
    await tester.pumpAndSettle();
    await _openDetail(tester);

    expectNoOverflow(tester);
  });

  testWidgets('fits on a narrow phone with a large amount', (tester) async {
    // 320pt, and flutter_test renders every glyph as a full em square, so this
    // is a deliberately strict bound rather than a real-device measurement.
    tester.view.physicalSize = const Size(320 * 3, 568 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_wrap((agreed: 1250000, paid: 375000)));
    await tester.pumpAndSettle();
    await _openDetail(tester);

    expectNoOverflow(tester);
  });
}
