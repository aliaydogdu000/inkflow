// Smoke tests for the screens added in roadmap items #3-#6b.
//
// Why these exist: those screens shipped to TestFlight without anyone ever
// opening them on a device. `flutter analyze` cannot see a null assertion that
// only fires on an empty list, a missing l10n key, or a Row that overflows in
// Turkish. These tests open each screen with realistic data and with nothing at
// all, and fail if the build or layout throws.
//
// They deliberately do NOT mock Supabase: every repository here is subclassed
// and its methods overridden, so no network call is reachable.

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inkflow/core/enums/app_currency.dart';
import 'package:inkflow/core/enums/expense_category.dart';
import 'package:inkflow/core/services/analytics_service.dart';
import 'package:inkflow/data/models/expense_model.dart';
import 'package:inkflow/data/models/inventory_model.dart';
import 'package:inkflow/data/models/service_model.dart';
import 'package:inkflow/data/models/studio_model.dart';
import 'package:inkflow/data/repositories/expense_repository.dart';
import 'package:inkflow/data/repositories/inventory_repository.dart';
import 'package:inkflow/data/repositories/service_repository.dart';
import 'package:inkflow/data/repositories/studio_repository.dart';
import 'package:inkflow/features/finance/bloc/expense_bloc.dart';
import 'package:inkflow/features/finance/views/expenses_view.dart';
import 'package:inkflow/features/inventory/bloc/inventory_bloc.dart';
import 'package:inkflow/features/settings/bloc/service_bloc.dart';
import 'package:inkflow/features/settings/bloc/studio_bloc.dart';
import 'package:inkflow/features/settings/views/booking_link_screen.dart';
import 'package:inkflow/features/settings/views/services_screen.dart';

import '../helpers/test_harness.dart';

// ── Fakes ──────────────────────────────────────────────────────────────────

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

class _FakeExpenseRepository extends ExpenseRepository {
  _FakeExpenseRepository(this.expenses) : super(client: stubSupabaseClient());

  final List<ExpenseModel> expenses;

  @override
  Future<List<ExpenseModel>> fetchExpenses(DateTime start, DateTime end) async =>
      expenses;
}

class _FakeServiceRepository extends ServiceRepository {
  _FakeServiceRepository(this.services) : super(client: stubSupabaseClient());

  final List<ServiceModel> services;

  @override
  Future<List<ServiceModel>> fetchServices({bool activeOnly = false}) async =>
      activeOnly ? services.where((s) => s.isActive).toList() : services;

  final List<ServiceModel> updated = [];

  @override
  Future<ServiceModel> updateService(ServiceModel service) async {
    updated.add(service);
    return service;
  }
}

class _FakeInventoryRepository extends InventoryRepository {
  _FakeInventoryRepository() : super(client: stubSupabaseClient());

  @override
  Future<List<InventoryModel>> fetchInventory({bool onlyActive = true}) async => const [
        InventoryModel(
            id: 'k1', itemName: 'Kartuş 3RL', category: InventoryCategory.supply, quantity: 40),
        InventoryModel(
            id: 'g1', itemName: 'Nitril eldiven', category: InventoryCategory.supply, quantity: 100),
        // Count not tracked: nothing to deduct, so not offered.
        InventoryModel(id: 'n1', itemName: 'Streç film', category: InventoryCategory.supply),
        // Ink is not a per-appointment supply.
        InventoryModel(id: 'i1', itemName: 'Triple Black', quantity: 3),
      ];
}

// ── Fixtures ───────────────────────────────────────────────────────────────

final _expenses = <ExpenseModel>[
  ExpenseModel(
    id: 'e1',
    category: ExpenseCategory.rent,
    amount: 25000,
    description: 'Eylül ayı dükkân kirası',
    expenseDate: DateTime(2026, 9, 1),
  ),
  ExpenseModel(
    id: 'e2',
    category: ExpenseCategory.supplies,
    amount: 1850.5,
    // No description: the list has to cope with a null here.
    expenseDate: DateTime(2026, 9, 12),
  ),
  ExpenseModel(
    id: 'e3',
    category: ExpenseCategory.other,
    // A deliberately long description, in Turkish, to push the row's text.
    amount: 499.99,
    description:
        'Uzun bir açıklama: sterilizasyon malzemeleri ve tek kullanımlık '
        'eldiven siparişi, kargo dahil',
    expenseDate: DateTime(2026, 9, 20),
  ),
];

final _services = <ServiceModel>[
  const ServiceModel(
    id: 's1',
    name: 'Küçük dövme',
    price: 2500,
    durationMinutes: 60,
    supplies: [ServiceSupply(inventoryId: 'k1', quantity: 2)],
  ),
  // Null price is a supported case: "fiyat işe göre değişir".
  const ServiceModel(id: 's2', name: 'Kol kaplama (sleeve)', durationMinutes: 480),
  const ServiceModel(id: 's3', name: 'Eski dövme kapatma', price: 7500, isActive: false),
];

/// Builds the two-bloc shell the finance and settings screens expect.
///
/// The providers wrap the whole [MaterialApp], not just the screen, because
/// that is where `main.dart` puts them. It matters: a modal bottom sheet is
/// pushed onto the root navigator, so a provider placed *below* MaterialApp
/// would be out of the sheet's scope and every sheet would throw
/// ProviderNotFoundException in the test while working fine in the app.
Widget _withBlocs({
  required Widget child,
  List<ExpenseModel>? expenses,
  List<ServiceModel>? services,
  ServiceRepository? serviceRepository,
}) {
  return MultiBlocProvider(
    providers: [
      BlocProvider(
          create: (_) =>
              InventoryBloc(inventoryRepository: _FakeInventoryRepository())),
      locationProvider(),
      // Sheets and dialogs read this to log completed actions. With no
      // Firebase in a test it resolves to a no-op, which is the point: the
      // service must be constructible without it.
      RepositoryProvider<AnalyticsService>(create: (_) => AnalyticsService()),
      BlocProvider(
        create: (_) =>
            StudioBloc(repository: _FakeStudioRepository())..add(LoadStudio()),
      ),
      if (expenses != null)
        BlocProvider(
          create: (_) => ExpenseBloc(
            expenseRepository: _FakeExpenseRepository(expenses),
          ),
        ),
      if (services != null)
        BlocProvider(
          create: (_) => ServiceBloc(
              repository: serviceRepository ?? _FakeServiceRepository(services)),
        ),
    ],
    child: child,
  );
}

void main() {
  group('ExpensesView', () {
    testWidgets('renders a populated month without throwing', (tester) async {
      await tester.pumpWidget(
        _withBlocs(child: wrapWithApp(const ExpensesView()), expenses: _expenses),
      );
      await tester.pumpAndSettle();

      expectNoOverflow(tester);
      expect(find.byType(ExpensesView), findsOneWidget);
      expect(find.textContaining('Eylül ayı dükkân kirası'), findsOneWidget);
    });

    testWidgets('renders an empty month without throwing', (tester) async {
      await tester.pumpWidget(
        _withBlocs(child: wrapWithApp(const ExpensesView()), expenses: const []),
      );
      await tester.pumpAndSettle();

      expectNoOverflow(tester);
      expect(find.byType(ExpensesView), findsOneWidget);
    });

    testWidgets('opens the add-expense sheet without throwing', (tester) async {
      await tester.pumpWidget(
        _withBlocs(child: wrapWithApp(const ExpensesView()), expenses: _expenses),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      expectNoOverflow(tester);
    });
  });

  group('ServicesScreen', () {
    testWidgets('renders services including a null-price one', (tester) async {
      await tester.pumpWidget(
        _withBlocs(child: wrapWithApp(const ServicesScreen()), services: _services),
      );
      await tester.pumpAndSettle();

      expectNoOverflow(tester);
      expect(find.text('Küçük dövme'), findsOneWidget);
      expect(find.text('Kol kaplama (sleeve)'), findsOneWidget);
    });

    testWidgets('renders an empty catalog without throwing', (tester) async {
      await tester.pumpWidget(
        _withBlocs(child: wrapWithApp(const ServicesScreen()), services: const []),
      );
      await tester.pumpAndSettle();

      expectNoOverflow(tester);
      expect(find.byType(ServicesScreen), findsOneWidget);
    });

    testWidgets('the service editor stays usable with the keyboard up',
        (tester) async {
      // The editor is an AlertDialog with three text fields, and its first
      // field is autofocus:true — so the keyboard is up the moment it opens,
      // every time, and a 568pt phone has almost no height left for it.
      tester.view.physicalSize = const Size(375 * 3, 667 * 3);
      tester.view.devicePixelRatio = 3.0;
      tester.view.viewInsets = FakeViewPadding(bottom: 300 * 3);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);

      await tester.pumpWidget(
        _withBlocs(
            child: wrapWithApp(const ServicesScreen()), services: _services),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      expectNoOverflow(tester);
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.byType(TextFormField), findsNWidgets(3));
    });

    testWidgets('editing the supply recipe saves it with the service',
        (tester) async {
      tester.view.physicalSize = const Size(390 * 3, 844 * 3);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repo = _FakeServiceRepository(_services);
      await tester.pumpWidget(_withBlocs(
        child: wrapWithApp(const ServicesScreen()),
        services: _services,
        serviceRepository: repo,
      ));
      await tester.pumpAndSettle();
      expect(find.textContaining('1 sarf malzemesi'), findsOneWidget);

      await tester.tap(find.text('Küçük dövme'));
      await tester.pumpAndSettle();
      expectNoOverflow(tester);
      expect(find.text('Kartuş 3RL'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);

      // Only tracked supplies not already in the recipe are offered.
      await tester.ensureVisible(find.text('Malzeme ekle'));
      await tester.tap(find.text('Malzeme ekle'));
      await tester.pumpAndSettle();
      expect(find.text('Nitril eldiven'), findsOneWidget);
      expect(find.text('Streç film'), findsNothing);
      expect(find.text('Triple Black'), findsNothing);
      await tester.tap(find.text('Nitril eldiven'));
      await tester.pumpAndSettle();

      Finder inRow(String item, IconData icon) => find.descendant(
            of: find.ancestor(of: find.text(item), matching: find.byType(Row)).first,
            matching: find.byIcon(icon),
          );

      // Gloves: 1 → 2 pairs. Cartridges: 2 → 1 → removed.
      await tester.tap(inRow('Nitril eldiven', Icons.add));
      await tester.tap(inRow('Kartuş 3RL', Icons.remove));
      await tester.pumpAndSettle();
      await tester.tap(inRow('Kartuş 3RL', Icons.remove));
      await tester.pumpAndSettle();
      expect(find.text('Kartuş 3RL'), findsNothing);

      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();

      expect(repo.updated.single.supplies,
          const [ServiceSupply(inventoryId: 'g1', quantity: 2)]);
    });

    test('the recipe is read from the joined rows', () {
      final s = ServiceModel.fromJson({
        'id': 's1',
        'name': 'Küçük dövme',
        'service_supplies': [
          {'inventory_id': 'k1', 'quantity': 2},
        ],
      });
      expect(s.supplies, const [ServiceSupply(inventoryId: 'k1', quantity: 2)]);
      expect(ServiceModel.fromJson({'id': 's2', 'name': 'x'}).supplies, isEmpty);
    });
  });

  group('BookingLinkScreen', () {
    const url = 'https://booking.inkflowpro.studio/?studio=test-studyo';

    testWidgets('renders the QR and channel chips', (tester) async {
      await tester.pumpWidget(
        wrapWithApp(
          const BookingLinkScreen(url: url, studioName: 'Test Stüdyo'),
        ),
      );
      await tester.pumpAndSettle();

      expectNoOverflow(tester);
      expect(find.byType(BookingLinkScreen), findsOneWidget);
    });

    testWidgets('tagging a channel rewrites the shown link', (tester) async {
      await tester.pumpWidget(
        wrapWithApp(
          const BookingLinkScreen(url: url, studioName: 'Test Stüdyo'),
        ),
      );
      await tester.pumpAndSettle();

      // The plain link is on screen first; picking Instagram must append the
      // tag to the *existing* query string rather than starting a new one.
      expect(find.textContaining('src='), findsNothing);

      await tester.tap(find.text('Instagram'));
      await tester.pumpAndSettle();

      expectNoOverflow(tester);
      expect(find.textContaining('$url&src=instagram'), findsOneWidget);
    });
  });
}
