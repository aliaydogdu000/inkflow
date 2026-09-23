// Broad smoke pass over the screens the first two rounds did not cover.
//
// Same idea as new_screens_render_test.dart, but for screens that predate the
// recent roadmap work. They have been used, so outright crashes are unlikely —
// what this is really looking for is the pattern the earlier rounds kept
// finding: Rows of fixed-width children that overflow once the text is Turkish,
// the amount is large, or the phone is narrow.

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inkflow/core/enums/app_currency.dart';
import 'package:inkflow/data/models/artist_model.dart';
import 'package:inkflow/data/models/inventory_model.dart';
import 'package:inkflow/data/models/payment_model.dart';
import 'package:inkflow/data/models/studio_model.dart';
import 'package:inkflow/data/repositories/artist_repository.dart';
import 'package:inkflow/data/repositories/inventory_repository.dart';
import 'package:inkflow/data/repositories/payment_repository.dart';
import 'package:inkflow/data/repositories/studio_repository.dart';
import 'package:inkflow/features/finance/bloc/payment_bloc.dart';
import 'package:inkflow/features/finance/views/payments_view.dart';
import 'package:inkflow/features/inventory/bloc/inventory_bloc.dart';
import 'package:inkflow/features/inventory/views/inventory_screen.dart';
import 'package:inkflow/features/settings/bloc/studio_bloc.dart';
import 'package:inkflow/features/staff/bloc/staff_bloc.dart';
import 'package:inkflow/features/staff/views/staff_screen.dart';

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

class _FakePaymentRepository extends PaymentRepository {
  _FakePaymentRepository(this.payments) : super(client: stubSupabaseClient());

  final List<PaymentModel> payments;

  @override
  Future<List<PaymentModel>> fetchPayments(DateTime start, DateTime end) async =>
      List.of(payments);
}

class _FakeArtistRepository extends ArtistRepository {
  _FakeArtistRepository(this.artists) : super(client: stubSupabaseClient());

  final List<ArtistModel> artists;

  @override
  Future<List<ArtistModel>> fetchArtists() async => List.of(artists);
}

class _FakeInventoryRepository extends InventoryRepository {
  _FakeInventoryRepository(this.items) : super(client: stubSupabaseClient());

  final List<InventoryModel> items;

  @override
  Future<List<InventoryModel>> fetchInventory({bool onlyActive = true}) async =>
      List.of(items);
}

// ── Fixtures ───────────────────────────────────────────────────────────────

/// Deliberately large: a sleeve costs six figures in lira, and the currency
/// formatter adds separators and a symbol on top.
final _payments = <PaymentModel>[
  PaymentModel(
    id: 'p1',
    amount: 1250000,
    paymentMethod: 'cash',
    paymentDate: DateTime(2026, 9, 12),
  ),
  PaymentModel(
    id: 'p2',
    amount: 37500.5,
    paymentType: 'deposit',
    paymentMethod: 'card',
    paymentDate: DateTime(2026, 9, 20),
  ),
];

final _artists = <ArtistModel>[
  const ArtistModel(
    id: 'a1',
    name: 'Ayşe Nur Karaahmetoğlu',
    email: 'ayse.nur.karaahmetoglu@cokuzunbirstudyoadi.com',
    role: 'owner',
    commissionRate: 45,
  ),
  const ArtistModel(
    id: 'a2',
    name: 'Mehmet Yılmaz',
    email: 'mehmet@example.com',
    status: 'pending',
  ),
];

final _inventory = <InventoryModel>[
  InventoryModel(
    id: 'i1',
    itemName: 'Siyah mürekkep (Dynamic Triple Black)',
    brand: 'Dynamic',
    lotNumber: 'LOT-2026-0914-XL',
    expirationDate: DateTime(2027, 3, 1),
  ),
  const InventoryModel(id: 'i2', itemName: 'Tek kullanımlık eldiven'),
];

// ── Harness ────────────────────────────────────────────────────────────────

/// The StudioBloc every currency-formatting screen watches.
///
/// Returned as a value rather than taken as a parameter list: a parameter
/// typed `List<BlocProvider>` means `List<BlocProvider<dynamic>>`, which
/// registers the blocs under the wrong type and makes every
/// `context.read<PaymentBloc>()` fail. `SingleChildWidget` would be the right
/// type but it lives in `provider`, which this project does not depend on
/// directly, so each screen just composes its own list below.
BlocProvider<StudioBloc> _studioProvider() => BlocProvider(
      create: (_) =>
          StudioBloc(repository: _FakeStudioRepository())..add(LoadStudio()),
    );

/// Renders at 320pt, the narrowest screen that can run this app.
///
/// flutter_test draws every glyph as a full em square, so text here is roughly
/// twice its real width. That makes these assertions a deliberately strict
/// bound rather than a measurement of a real device — passing means there is
/// comfortable room on real hardware.
void _useNarrowPhone(WidgetTester tester) {
  tester.view.physicalSize = const Size(320 * 3, 568 * 3);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  group('PaymentsView', () {
    Widget build() => MultiBlocProvider(
          providers: [
            _studioProvider(),
            BlocProvider(
              create: (_) => PaymentBloc(
                  paymentRepository: _FakePaymentRepository(_payments)),
            ),
          ],
          child: wrapWithApp(const PaymentsView()),
        );

    testWidgets('renders payments', (tester) async {
      await tester.pumpWidget(build());
      await tester.pumpAndSettle();
      expectNoOverflow(tester);
    });

    testWidgets('renders large amounts on a narrow phone', (tester) async {
      _useNarrowPhone(tester);
      await tester.pumpWidget(build());
      await tester.pumpAndSettle();
      expectNoOverflow(tester);
    });
  });

  group('StaffScreen', () {
    Widget build() => MultiBlocProvider(
          providers: [
            _studioProvider(),
            BlocProvider(
              create: (_) =>
                  StaffBloc(repository: _FakeArtistRepository(_artists))
                    ..add(const LoadArtists()),
            ),
          ],
          child: wrapWithApp(const StaffScreen()),
        );

    testWidgets('renders artists, including a pending invite', (tester) async {
      await tester.pumpWidget(build());
      await tester.pumpAndSettle();
      expectNoOverflow(tester);
      expect(find.text('Ayşe Nur Karaahmetoğlu'), findsOneWidget);
    });

    testWidgets('renders a long email on a narrow phone', (tester) async {
      _useNarrowPhone(tester);
      await tester.pumpWidget(build());
      await tester.pumpAndSettle();
      expectNoOverflow(tester);
    });
  });

  group('InventoryScreen', () {
    Widget build() => MultiBlocProvider(
          providers: [
            _studioProvider(),
            BlocProvider(
              create: (_) => InventoryBloc(
                inventoryRepository: _FakeInventoryRepository(_inventory),
              )..add(const LoadInventory()),
            ),
          ],
          child: wrapWithApp(const InventoryScreen()),
        );

    testWidgets('renders items with and without details', (tester) async {
      await tester.pumpWidget(build());
      await tester.pumpAndSettle();
      expectNoOverflow(tester);
    });

    testWidgets('renders a long item name on a narrow phone', (tester) async {
      _useNarrowPhone(tester);
      await tester.pumpWidget(build());
      await tester.pumpAndSettle();
      expectNoOverflow(tester);
    });
  });
}
