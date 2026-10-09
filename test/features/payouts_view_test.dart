// Hakediş is money the studio owes its artists, so the screen gets the same
// treatment as Take Payment: what is shown must add up, and the amount field
// must read a Turkish decimal comma.

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inkflow/core/enums/app_currency.dart';
import 'package:inkflow/data/models/artist_model.dart';
import 'package:inkflow/data/models/payout_model.dart';
import 'package:inkflow/data/models/studio_model.dart';
import 'package:inkflow/data/repositories/artist_repository.dart';
import 'package:inkflow/data/repositories/payout_repository.dart';
import 'package:inkflow/data/repositories/studio_repository.dart';
import 'package:inkflow/features/finance/bloc/payout_bloc.dart';
import 'package:inkflow/features/finance/views/payouts_view.dart';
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

class _FakeArtistRepository extends ArtistRepository {
  _FakeArtistRepository(this.artists) : super(client: stubSupabaseClient());

  final List<ArtistModel> artists;

  @override
  Future<List<ArtistModel>> fetchArtists() async => List.of(artists);
}

class _FakePayoutRepository extends PayoutRepository {
  _FakePayoutRepository(this.earnings) : super(client: stubSupabaseClient());

  final List<ArtistEarnings> earnings;
  final List<PayoutModel> added = [];
  final List<(DateTime, DateTime)> requested = [];

  @override
  Future<List<ArtistEarnings>> fetchEarnings(DateTime start, DateTime end) async {
    requested.add((start, end));
    return List.of(earnings);
  }

  List<LocationEarnings> byLocation = const [];

  @override
  Future<List<LocationEarnings>> fetchEarningsByLocation(
          DateTime start, DateTime end) async =>
      List.of(byLocation);

  @override
  Future<List<PayoutModel>> fetchPayouts(String artistId) async => [
        PayoutModel(
          id: 'po1',
          artistId: artistId,
          amount: 2000,
          paidAt: DateTime(2026, 10, 1),
          note: 'avans',
        ),
      ];

  @override
  Future<void> addPayout(PayoutModel payout) async => added.add(payout);
}

const _artists = [
  ArtistModel(id: 'owner', name: 'Ali Aydoğdu', role: 'owner'),
  ArtistModel(id: 'a1', name: 'Zeynep Karaahmetoğlu', commissionRate: 60),
  ArtistModel(id: 'a2', name: 'Mert', commissionRate: 50),
];

const _earnings = [
  ArtistEarnings(
    artistId: 'a1',
    collected: 1250000,
    earned: 750000,
    paid: 2000,
    balance: 748000.5,
  ),
  // Overpaid: must not reduce what is owed to the others.
  ArtistEarnings(artistId: 'a2', collected: 0, earned: 0, paid: 500, balance: -500),
];

Widget _wrap(_FakePayoutRepository payouts, {String? locationId}) {
  return MultiRepositoryProvider(
    providers: [RepositoryProvider<PayoutRepository>.value(value: payouts)],
    child: MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) =>
              StudioBloc(repository: _FakeStudioRepository())..add(LoadStudio()),
        ),
        BlocProvider(
          create: (_) => PayoutBloc(
            payoutRepository: payouts,
            artistRepository: _FakeArtistRepository(_artists),
          ),
        ),
      ],
      child: wrapWithApp(Scaffold(body: PayoutsView(locationId: locationId))),
    ),
  );
}

void main() {
  testWidgets('with a branch selected, each card adds that branch\'s share',
      (tester) async {
    final repo = _FakePayoutRepository(_earnings)
      ..byLocation = const [
        LocationEarnings(artistId: 'a1', locationId: 'l1', collected: 4000, earned: 2400),
        LocationEarnings(artistId: 'a1', locationId: 'l2', collected: 9000, earned: 5400),
      ];
    await tester.pumpWidget(_wrap(repo, locationId: 'l1'));
    await tester.pumpAndSettle();
    expectNoOverflow(tester);

    expect(find.text('Bu şubede: tahsilat ₺4.000,00 · pay ₺2.400,00'), findsOneWidget);
    // Nothing at this branch: zeros, not a missing line.
    expect(find.text('Bu şubede: tahsilat ₺0,00 · pay ₺0,00'), findsOneWidget);
  });

  testWidgets('without a branch there is no branch line', (tester) async {
    final repo = _FakePayoutRepository(_earnings)
      ..byLocation = const [
        LocationEarnings(artistId: 'a1', locationId: 'l1', collected: 4000, earned: 2400),
      ];
    await tester.pumpWidget(_wrap(repo));
    await tester.pumpAndSettle();
    expect(find.textContaining('Bu şubede'), findsNothing);
  });

  testWidgets('lists artists with earnings; hides an owner with none',
      (tester) async {
    await tester.pumpWidget(_wrap(_FakePayoutRepository(_earnings)));
    await tester.pumpAndSettle();
    expectNoOverflow(tester);

    expect(find.text('Zeynep Karaahmetoğlu'), findsOneWidget);
    expect(find.text('Mert'), findsOneWidget);
    expect(find.text('Ali Aydoğdu'), findsNothing);
    expect(find.text('%60'), findsOneWidget);
  });

  testWidgets('outstanding total ignores an overpaid artist', (tester) async {
    await tester.pumpWidget(_wrap(_FakePayoutRepository(_earnings)));
    await tester.pumpAndSettle();

    // 748.000,50 owed to Zeynep; Mert's -500 is not netted against it. It
    // shows twice: the summary card and Zeynep's own balance.
    expect(find.textContaining('748.000,50'), findsNWidgets(2));
  });

  testWidgets('asks for the calendar month, end exclusive', (tester) async {
    final payouts = _FakePayoutRepository(_earnings);
    await tester.pumpWidget(_wrap(payouts));
    await tester.pumpAndSettle();

    final now = DateTime.now();
    expect(payouts.requested.single,
        (DateTime(now.year, now.month), DateTime(now.year, now.month + 1)));

    await tester.tap(find.byIcon(Icons.chevron_left));
    await tester.pumpAndSettle();
    expect(payouts.requested.last,
        (DateTime(now.year, now.month - 1), DateTime(now.year, now.month)));
  });

  testWidgets('pay sheet is prefilled with the balance and reads a comma',
      (tester) async {
    final payouts = _FakePayoutRepository(_earnings);
    await tester.pumpWidget(_wrap(payouts));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ödeme yap').first);
    await tester.pumpAndSettle();
    expectNoOverflow(tester);
    expect(find.text('748000,50'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).first, '1500,25');
    await tester.enterText(find.byType(TextFormField).last, 'Ekim avansı');
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    expect(payouts.added.single.artistId, 'a1');
    expect(payouts.added.single.amount, 1500.25);
    expect(payouts.added.single.note, 'Ekim avansı');
  });

  testWidgets('refuses a zero payout', (tester) async {
    final payouts = _FakePayoutRepository(_earnings);
    await tester.pumpWidget(_wrap(payouts));
    await tester.pumpAndSettle();

    // Mert is owed nothing, so his sheet opens empty.
    await tester.tap(find.text('Ödeme yap').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '0');
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    expect(payouts.added, isEmpty);
  });

  testWidgets('history sheet lists past payouts', (tester) async {
    await tester.pumpWidget(_wrap(_FakePayoutRepository(_earnings)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Zeynep Karaahmetoğlu'));
    await tester.pumpAndSettle();
    expectNoOverflow(tester);
    expect(find.textContaining('avans'), findsOneWidget);
  });

  testWidgets('renders on a narrow phone', (tester) async {
    tester.view.physicalSize = const Size(320 * 3, 568 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_wrap(_FakePayoutRepository(_earnings)));
    await tester.pumpAndSettle();
    expectNoOverflow(tester);
  });
}
