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
import 'package:inkflow/core/enums/expense_category.dart';
import 'package:inkflow/data/models/appointment_model.dart';
import 'package:inkflow/data/models/appointment_request_model.dart';
import 'package:inkflow/data/models/artist_model.dart';
import 'package:inkflow/data/models/expense_model.dart';
import 'package:inkflow/data/models/inventory_model.dart';
import 'package:inkflow/data/models/payment_model.dart';
import 'package:inkflow/data/models/payout_model.dart';
import 'package:inkflow/data/models/studio_model.dart';
import 'package:inkflow/data/repositories/appointment_repository.dart';
import 'package:inkflow/data/repositories/artist_repository.dart';
import 'package:inkflow/core/services/analytics_service.dart';
import 'package:inkflow/data/repositories/customer_repository.dart';
import 'package:inkflow/data/repositories/expense_repository.dart';
import 'package:inkflow/data/repositories/inbox_repository.dart';
import 'package:inkflow/data/repositories/inventory_repository.dart';
import 'package:inkflow/data/repositories/payment_repository.dart';
import 'package:inkflow/data/repositories/payout_repository.dart';
import 'package:inkflow/data/repositories/day_closing_repository.dart';
import 'package:inkflow/data/models/day_closing_model.dart';
import 'package:inkflow/data/repositories/studio_repository.dart';
import 'package:inkflow/features/finance/bloc/payment_bloc.dart';
import 'package:inkflow/features/finance/bloc/expense_bloc.dart';
import 'package:inkflow/features/finance/bloc/payout_bloc.dart';
import 'package:inkflow/features/finance/bloc/day_closing_bloc.dart';
import 'package:inkflow/features/settings/bloc/location_cubit.dart';
import 'package:inkflow/features/finance/bloc/reports_bloc.dart';
import 'package:inkflow/features/finance/views/finance_screen.dart';
import 'package:inkflow/features/finance/views/payments_view.dart';
import 'package:inkflow/features/finance/views/reports_overview_view.dart';
import 'package:inkflow/features/home/views/home_dashboard_screen.dart';
import 'package:inkflow/features/inbox/bloc/inbox_bloc.dart';
import 'package:inkflow/features/inbox/bloc/inbox_event.dart';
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

class _FakeDayClosingRepository extends DayClosingRepository {
  _FakeDayClosingRepository() : super(client: stubSupabaseClient());

  @override
  Future<List<DayClosingModel>> fetchRecent({int limit = 60}) async => [
        DayClosingModel(
          closingDate: DateTime.now(),
          expected: const {},
          counted: const {},
        ),
      ];
}

BlocProvider<DayClosingBloc> _dayClosingProvider() => BlocProvider(
      create: (_) => DayClosingBloc(repository: _FakeDayClosingRepository()),
    );

class _FakePayoutRepository extends PayoutRepository {
  _FakePayoutRepository() : super(client: stubSupabaseClient());

  @override
  Future<List<ArtistEarnings>> fetchEarnings(DateTime start, DateTime end) async =>
      const [
        ArtistEarnings(
            artistId: 'a1', collected: 1250000, earned: 750000, balance: 750000),
      ];

  @override
  Future<List<PayoutModel>> fetchPayoutsBetween(DateTime start, DateTime end) async =>
      [PayoutModel(artistId: 'a1', amount: 1999999.99, paidAt: DateTime.now())];
}

class _FakePaymentRepository extends PaymentRepository {
  _FakePaymentRepository(this.payments) : super(client: stubSupabaseClient());

  final List<PaymentModel> payments;

  @override
  Future<List<PaymentModel>> fetchPayments(DateTime start, DateTime end) async =>
      List.of(payments);
}

class _FakeArtistRepository extends ArtistRepository {
  _FakeArtistRepository(this.artists, {this.currentArtist})
      : super(client: stubSupabaseClient());

  final List<ArtistModel> artists;

  /// Who "I" am, for the owner-only parts of the staff screen.
  ///
  /// The real lookup matches `artists` against the signed-in Supabase user,
  /// and there is no session in a test, so it is injected instead.
  final ArtistModel? currentArtist;

  @override
  Future<List<ArtistModel>> fetchArtists() async => List.of(artists);

  @override
  ArtistModel? findCurrentArtist(List<ArtistModel> artists) => currentArtist;
}

class _FakeAppointmentRepository extends AppointmentRepository {
  _FakeAppointmentRepository(this.appointments)
      : super(client: stubSupabaseClient());

  final List<AppointmentModel> appointments;

  @override
  Future<List<AppointmentModel>> fetchAppointments(
    DateTime start,
    DateTime end,
  ) async =>
      List.of(appointments);

  @override
  Future<List<AppointmentModel>> fetchAppointmentsLean(
    DateTime start,
    DateTime end,
  ) async =>
      List.of(appointments);
}

class _FakeInboxRepository extends InboxRepository {
  _FakeInboxRepository(this.requests) : super(client: stubSupabaseClient());

  final List<AppointmentRequestModel> requests;

  @override
  Future<List<AppointmentRequestModel>> fetchIncomingRequests() async =>
      List.of(requests);
}

class _FakeCustomerRepository extends CustomerRepository {
  _FakeCustomerRepository() : super(client: stubSupabaseClient());
}

class _FakeExpenseRepository extends ExpenseRepository {
  _FakeExpenseRepository() : super(client: stubSupabaseClient());

  @override
  Future<List<ExpenseModel>> fetchExpenses(DateTime start, DateTime end) async =>
      [
        ExpenseModel(
          category: ExpenseCategory.rent,
          amount: 4250000,
          expenseDate: DateTime.now(),
        ),
      ];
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

final _appointments = <AppointmentModel>[
  AppointmentModel(
    id: 'ap1',
    customerId: 'c1',
    artistId: 'a1',
    appointmentDate: DateTime(2026, 9, 12),
    status: 'completed',
    price: 1250000,
  ),
  AppointmentModel(
    id: 'ap2',
    customerId: 'c1',
    appointmentDate: DateTime(2026, 9, 20),
    status: 'confirmed',
  ),
];

final _requests = <AppointmentRequestModel>[
  AppointmentRequestModel(
    id: 'r1',
    customerName: 'Ayşe Nur Karaahmetoğlu',
    tattooDescription: 'Sol bilek, ince çizgi',
    preferredDate: DateTime(2026, 9, 26),
    source: 'instagram',
  ),
];

void main() {
  group('PaymentsView', () {
    Widget build() => MultiBlocProvider(
          providers: [
            locationProvider(),
            _studioProvider(),
            BlocProvider(
              create: (_) => PaymentBloc(
                  paymentRepository: _FakePaymentRepository(_payments)),
            ),
            _dayClosingProvider(),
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
            locationProvider(),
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

    // The invite button is owner-only, so this variant signs in as the owner.
    Widget buildAsOwner() => MultiBlocProvider(
          providers: [
            locationProvider(),
            _studioProvider(),
            BlocProvider(
              create: (_) => StaffBloc(
                repository: _FakeArtistRepository(
                  _artists,
                  currentArtist: _artists.first,
                ),
              )..add(const LoadArtists()),
            ),
          ],
          child: wrapWithApp(const StaffScreen()),
        );

    testWidgets('the only owner is not offered a role change', (tester) async {
      // Demoting the last owner leaves the studio with nobody who can invite,
      // promote or remove anyone, and promoting needs an owner — so there is
      // no way back without direct database access. The RPC refuses it as
      // well; this keeps the option out of sight in the first place.
      await tester.pumpWidget(buildAsOwner());
      await tester.pumpAndSettle();

      // _artists has exactly one owner, and that owner is "me".
      await tester.tap(find.text('Ayşe Nur Karaahmetoğlu'));
      await tester.pumpAndSettle();

      expectNoOverflow(tester);
      expect(find.text('Çalışma Saatlerini Düzenle'), findsOneWidget,
          reason: 'the sheet did open');
      expect(find.text('Rol Değiştir'), findsNothing);
      // Removing yourself was already hidden; this checks the two rules did
      // not collapse into one.
      expect(find.text('Kaldır'), findsNothing);
    });

    testWidgets('a second owner brings the role change back', (tester) async {
      final twoOwners = [
        _artists.first,
        _artists[1].copyWith(role: 'owner', status: 'active'),
      ];
      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            locationProvider(),
            _studioProvider(),
            BlocProvider(
              create: (_) => StaffBloc(
                repository: _FakeArtistRepository(
                  twoOwners,
                  currentArtist: twoOwners.first,
                ),
              )..add(const LoadArtists()),
            ),
          ],
          child: wrapWithApp(const StaffScreen()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Ayşe Nur Karaahmetoğlu'));
      await tester.pumpAndSettle();

      expectNoOverflow(tester);
      expect(find.text('Rol Değiştir'), findsOneWidget);
    });

    testWidgets('the invite dialog stays usable with the keyboard up',
        (tester) async {
      // An AlertDialog does not scroll its content, and the name field is
      // autofocus, so the keyboard is up as soon as it opens. This is a
      // vertical overflow, so unlike the width checks elsewhere in these
      // tests it does not depend on flutter_test's font metrics at all.
      tester.view.physicalSize = const Size(375 * 3, 667 * 3);
      tester.view.devicePixelRatio = 3.0;
      tester.view.viewInsets = FakeViewPadding(bottom: 300 * 3);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);

      await tester.pumpWidget(buildAsOwner());
      await tester.pumpAndSettle();

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      expectNoOverflow(tester);
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.byType(TextFormField), findsNWidgets(2));
    });
  });

  group('InventoryScreen', () {
    Widget build() => MultiBlocProvider(
          providers: [
            locationProvider(),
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

  group('ReportsOverviewView', () {
    Widget build() => MultiBlocProvider(
          providers: [
            locationProvider(),
            _studioProvider(),
            BlocProvider(
              create: (_) => ReportsBloc(
                paymentRepository: _FakePaymentRepository(_payments),
                appointmentRepository:
                    _FakeAppointmentRepository(_appointments),
                artistRepository: _FakeArtistRepository(_artists),
                expenseRepository: _FakeExpenseRepository(),
                payoutRepository: _FakePayoutRepository(),
              )..add(const LoadReports()),
            ),
          ],
          child: wrapWithApp(const ReportsOverviewView()),
        );

    testWidgets('renders the report aggregates', (tester) async {
      await tester.pumpWidget(build());
      await tester.pumpAndSettle();
      expectNoOverflow(tester);
    });

    testWidgets('renders six-figure totals on a narrow phone', (tester) async {
      _useNarrowPhone(tester);
      await tester.pumpWidget(build());
      await tester.pumpAndSettle();
      expectNoOverflow(tester);
    });
  });

  group('HomeDashboardScreen', () {
    Widget build() {
      final appointmentRepository = _FakeAppointmentRepository(_appointments);
      return MultiBlocProvider(
        providers: [
          locationProvider(),
          _studioProvider(),
          RepositoryProvider<AppointmentRepository>.value(
              value: appointmentRepository),
          BlocProvider(
            create: (_) => PaymentBloc(
                paymentRepository: _FakePaymentRepository(_payments)),
          ),
          BlocProvider(
            create: (_) => InboxBloc(
              inboxRepository: _FakeInboxRepository(_requests),
              customerRepository: _FakeCustomerRepository(),
              appointmentRepository: appointmentRepository,
            )..add(const LoadRequests()),
          ),
        ],
        child: wrapWithApp(const HomeDashboardScreen()),
      );
    }

    testWidgets('renders the dashboard', (tester) async {
      await tester.pumpWidget(build());
      await tester.pumpAndSettle();
      expectNoOverflow(tester);
    });

    testWidgets('renders on a narrow phone', (tester) async {
      _useNarrowPhone(tester);
      await tester.pumpWidget(build());
      await tester.pumpAndSettle();
      expectNoOverflow(tester);
    });
  });

  group('FinanceScreen', () {
    // The shell itself: a four-segment SegmentedButton over an IndexedStack.
    // SegmentedButton does not wrap, and "Özet / Ödemeler / Giderler /
    // Hakediş" each carry an icon, so a narrow phone is the interesting case.
    Widget build() {
      final appointmentRepository = _FakeAppointmentRepository(_appointments);
      return MultiBlocProvider(
        providers: [
          locationProvider(),
          RepositoryProvider<AnalyticsService>(
              create: (_) => AnalyticsService()),
          RepositoryProvider<PayoutRepository>(
              create: (_) => _FakePayoutRepository()),
          _dayClosingProvider(),
          BlocProvider(
              create: (_) => LocationCubit(repository: FakeLocationRepository())),
          BlocProvider(
            create: (_) => PayoutBloc(
              payoutRepository: _FakePayoutRepository(),
              artistRepository: _FakeArtistRepository(_artists),
            ),
          ),
          _studioProvider(),
          BlocProvider(
            create: (_) => PaymentBloc(
                paymentRepository: _FakePaymentRepository(_payments)),
          ),
          BlocProvider(
            create: (_) =>
                ExpenseBloc(expenseRepository: _FakeExpenseRepository()),
          ),
          BlocProvider(
            create: (_) => ReportsBloc(
              paymentRepository: _FakePaymentRepository(_payments),
              appointmentRepository: appointmentRepository,
              artistRepository: _FakeArtistRepository(_artists),
              expenseRepository: _FakeExpenseRepository(),
              payoutRepository: _FakePayoutRepository(),
            )..add(const LoadReports()),
          ),
        ],
        child: wrapWithApp(const FinanceScreen()),
      );
    }

    testWidgets('renders all four tabs', (tester) async {
      await tester.pumpWidget(build());
      await tester.pumpAndSettle();
      expectNoOverflow(tester);

      // IndexedStack builds every child, so switching tabs cannot throw —
      // but it can overflow, so check each one after it is shown.
      for (final tab in ['Ödemeler', 'Giderler', 'Hakediş', 'Özet']) {
        await tester.tap(find.text(tab));
        await tester.pumpAndSettle();
        expectNoOverflow(tester);
      }
    });

    testWidgets('renders on a narrow phone', (tester) async {
      _useNarrowPhone(tester);
      await tester.pumpWidget(build());
      await tester.pumpAndSettle();
      expectNoOverflow(tester);
    });
  });
}
