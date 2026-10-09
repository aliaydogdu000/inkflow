// Activity log: the wording of each kind of entry, the screen, and deleting
// a payment (the action the log exists to make visible).

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:inkflow/core/enums/app_currency.dart';
import 'package:inkflow/data/models/artist_model.dart';
import 'package:inkflow/data/models/audit_entry_model.dart';
import 'package:inkflow/data/models/payment_model.dart';
import 'package:inkflow/data/models/studio_model.dart';
import 'package:inkflow/data/repositories/artist_repository.dart';
import 'package:inkflow/data/repositories/audit_repository.dart';
import 'package:inkflow/data/repositories/payment_repository.dart';
import 'package:inkflow/data/repositories/studio_repository.dart';
import 'package:inkflow/features/finance/bloc/payment_bloc.dart';
import 'package:inkflow/features/finance/views/audit_log_screen.dart';
import 'package:inkflow/features/finance/views/payments_view.dart';
import 'package:inkflow/features/finance/bloc/day_closing_bloc.dart';
import 'package:inkflow/data/repositories/day_closing_repository.dart';
import 'package:inkflow/data/models/day_closing_model.dart';
import 'package:inkflow/features/settings/bloc/studio_bloc.dart';
import 'package:inkflow/features/staff/bloc/staff_bloc.dart';
import 'package:inkflow/l10n/app_localizations.dart';

import '../helpers/test_harness.dart';

class _Studio extends StudioRepository {
  _Studio() : super(client: stubSupabaseClient());
  @override
  Future<StudioModel> fetchMyStudio() async => const StudioModel(
      id: 'st', name: 'S', currency: AppCurrency.tryLira, slug: 's');
}

class _Artists extends ArtistRepository {
  _Artists() : super(client: stubSupabaseClient());
  @override
  Future<List<ArtistModel>> fetchArtists() async =>
      const [ArtistModel(id: 's', userId: 'u-s', name: 'Selin Koç')];
}

class _Audit extends AuditRepository {
  _Audit(this.entries) : super(client: stubSupabaseClient());
  final List<AuditEntry> entries;
  @override
  Future<List<AuditEntry>> fetchRecent({int limit = 200}) async => entries;
}

class _Payments extends PaymentRepository {
  _Payments(this.items) : super(client: stubSupabaseClient());
  final List<PaymentModel> items;
  final List<String> deleted = [];
  @override
  Future<List<PaymentModel>> fetchPayments(DateTime s, DateTime e) async => List.of(items);
  @override
  Future<void> deletePayment(String id) async {
    deleted.add(id);
    items.removeWhere((p) => p.id == id);
  }
}

class _Closings extends DayClosingRepository {
  _Closings() : super(client: stubSupabaseClient());
  @override
  Future<List<DayClosingModel>> fetchRecent({int limit = 60}) async => [];
}

AuditEntry _entry(String table, String action,
        {Map<String, dynamic>? old, Map<String, dynamic>? now, String? actor}) =>
    AuditEntry(
      id: 1,
      tableName: table,
      action: action,
      oldData: old,
      newData: now,
      actor: actor,
      createdAt: DateTime(2026, 10, 9, 14, 32),
    );

void main() {
  late AppLocalizations l10n;
  final money = NumberFormat.currency(locale: 'tr_TR', symbol: '₺');

  setUpAll(() async {
    l10n = await AppLocalizations.delegate.load(const Locale('tr'));
    await initializeDateFormatting('tr');
  });

  group('describe', () {
    test('deleted payment shows what was deleted', () {
      final (title, detail) = describeAuditEntry(
          _entry('payments', 'delete',
              old: {'amount': 1500, 'payment_method': 'cash'}),
          l10n, money, 'tr');
      expect(title, 'Ödeme silindi');
      expect(detail, '₺1.500,00 · Nakit');
    });

    test('changed payment shows before and after', () {
      final (title, detail) = describeAuditEntry(
          _entry('payments', 'update',
              old: {'amount': 1500, 'payment_method': 'cash'},
              now: {'amount': 1000, 'payment_method': 'cash'}),
          l10n, money, 'tr');
      expect(title, 'Ödeme değiştirildi');
      expect(detail, '₺1.500,00 → ₺1.000,00 · Nakit');
    });

    test('expense, payout and closing', () {
      expect(
          describeAuditEntry(
              _entry('expenses', 'insert', now: {'category': 'rent', 'amount': 25000}),
              l10n, money, 'tr'),
          ('Gider eklendi', 'Kira · ₺25.000,00'));
      expect(
          describeAuditEntry(
              _entry('artist_payouts', 'insert', now: {'amount': 2000, 'note': 'avans'}),
              l10n, money, 'tr'),
          ('Hakediş ödemesi eklendi', '₺2.000,00 · avans'));
      expect(
          describeAuditEntry(
              _entry('day_closings', 'delete', old: {'closing_date': '2026-10-08'}),
              l10n, money, 'tr').$1,
          'Gün sonu kapanışı silindi');
    });
  });

  testWidgets('screen lists entries with who and when', (tester) async {
    await tester.pumpWidget(MultiRepositoryProvider(
      providers: [
        RepositoryProvider<AuditRepository>(
          create: (_) => _Audit([
            _entry('payments', 'delete',
                old: {'amount': 1500, 'payment_method': 'cash'}, actor: 'u-s'),
            _entry('payments', 'insert',
                now: {'amount': 3000, 'payment_method': 'credit_card'}),
          ]),
        ),
      ],
      child: MultiBlocProvider(
        providers: [
          locationProvider(),
          BlocProvider(lazy: false, create: (_) => StudioBloc(repository: _Studio())..add(LoadStudio())),
          BlocProvider(lazy: false, create: (_) => StaffBloc(repository: _Artists())..add(const LoadArtists())),
        ],
        child: wrapWithApp(const AuditLogScreen()),
      ),
    ));
    await tester.pumpAndSettle();
    expectNoOverflow(tester);
    expect(find.text('Ödeme silindi'), findsOneWidget);
    expect(find.textContaining('Selin Koç'), findsOneWidget);
    expect(find.textContaining('Sistem'), findsOneWidget);
  });

  testWidgets('deleting a payment asks first', (tester) async {
    final repo = _Payments([
      PaymentModel(id: 'p1', amount: 1500, paymentMethod: 'cash', paymentDate: DateTime.now()),
    ]);
    await tester.pumpWidget(MultiBlocProvider(
      providers: [
        locationProvider(),
        BlocProvider(create: (_) => StudioBloc(repository: _Studio())..add(LoadStudio())),
        BlocProvider(create: (_) => PaymentBloc(paymentRepository: repo)),
        BlocProvider(create: (_) => DayClosingBloc(repository: _Closings())),
      ],
      child: wrapWithApp(const Scaffold(body: PaymentsView())),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    await tester.tap(find.text('İptal'));
    await tester.pumpAndSettle();
    expect(repo.deleted, isEmpty);

    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sil'));
    await tester.pumpAndSettle();
    expect(repo.deleted, ['p1']);
  });
}
