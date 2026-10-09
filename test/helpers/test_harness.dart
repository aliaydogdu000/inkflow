import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inkflow/core/theme/app_theme.dart';
import 'package:inkflow/data/models/change_request_model.dart';
import 'package:inkflow/data/repositories/change_request_repository.dart';
import 'package:inkflow/data/models/location_model.dart';
import 'package:inkflow/data/repositories/location_repository.dart';
import 'package:inkflow/features/settings/bloc/location_cubit.dart';
import 'package:inkflow/l10n/app_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// A [SupabaseClient] that is constructed but never used.
///
/// Every repository in this project takes `SupabaseClient? client` and falls
/// back to `Supabase.instance.client`, which throws unless `Supabase.initialize`
/// has run. Tests fake the repositories by overriding their methods, so the
/// client inside them is only ever a placeholder — but one still has to exist,
/// and `SupabaseClient`'s own constructor works fine without any initialisation
/// or network access.
SupabaseClient stubSupabaseClient() {
  final client = SupabaseClient('http://localhost:54321', 'test-anon-key');
  // GoTrueClient's constructor starts a 10-second periodic timer to refresh
  // the auth token. flutter_test fails any test that finishes with a timer
  // still pending, so it is cancelled immediately. `stopAutoRefresh` cancels
  // before its first await, so not awaiting it here is safe — and it has to be
  // synchronous, because this is called from a repository's initialiser list.
  client.auth.stopAutoRefresh();
  return client;
}

/// Wraps [child] in the same shell `main.dart` gives the app: localisations,
/// both themes, and the supported locales.
///
/// [locale] defaults to Turkish because that is the first market and the
/// locale where text is longest — overflow shows up here before it shows up
/// in English.
Widget wrapWithApp(Widget child, {Locale locale = const Locale('tr')}) {
  return MaterialApp(
    locale: locale,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
    ],
    supportedLocales: const [Locale('en'), Locale('tr')],
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    home: child,
  );
}

/// Fails the test if the widget tree reported any layout overflow.
///
/// Flutter surfaces overflow as a non-fatal error through [FlutterError.onError]
/// during paint, which `pumpWidget` records into [tester.takeException] only for
/// build-time errors — a RenderFlex overflow would otherwise just print a yellow
/// banner and let the test pass. These screens are new and none of them have
/// been looked at on a real device, so overflow is exactly what we want to
/// catch.
void expectNoOverflow(WidgetTester tester) {
  final exception = tester.takeException();
  expect(
    exception,
    isNull,
    reason: 'Widget tree threw during build/layout: $exception',
  );
}

/// Change requests in memory: what was created, decided and withdrawn.
class FakeChangeRequestRepository extends ChangeRequestRepository {
  FakeChangeRequestRepository([List<ChangeRequestModel>? pending])
      : pending = List.of(pending ?? const []),
        super(client: stubSupabaseClient());

  final List<ChangeRequestModel> pending;
  final List<ChangeRequestModel> created = [];
  final List<(String, bool)> decided = [];
  final List<String> withdrawn = [];

  @override
  Future<List<ChangeRequestModel>> fetchPending() async => List.of(pending);

  @override
  Future<void> create(ChangeRequestModel request) async {
    created.add(request);
    pending.add(request);
  }

  @override
  Future<void> decide(String id, {required bool approve}) async {
    decided.add((id, approve));
    pending.removeWhere((r) => r.id == id);
  }

  @override
  Future<void> withdraw(String id) async {
    withdrawn.add(id);
    pending.removeWhere((r) => r.id == id);
  }
}

/// Branches in memory. Empty by default: a single-location studio, where
/// no branch UI appears.
class FakeLocationRepository extends LocationRepository {
  FakeLocationRepository([List<LocationModel>? locations])
      : locations = List.of(locations ?? const []),
        super(client: stubSupabaseClient());

  final List<LocationModel> locations;

  @override
  Future<List<LocationModel>> fetchAll() async => List.of(locations);

  @override
  Future<void> add(LocationModel location) async =>
      locations.add(LocationModel(
          id: 'l${locations.length + 1}',
          name: location.name,
          address: location.address));

  @override
  Future<void> update(LocationModel location) async {
    final i = locations.indexWhere((l) => l.id == location.id);
    if (i >= 0) locations[i] = location;
  }
}

/// A loaded LocationCubit for screens that read branches. No branches by
/// default: the single-location studio, where no branch UI appears.
BlocProvider<LocationCubit> locationProvider([List<LocationModel>? locations]) =>
    BlocProvider(
      lazy: false,
      create: (_) =>
          LocationCubit(repository: FakeLocationRepository(locations))..load(),
    );
