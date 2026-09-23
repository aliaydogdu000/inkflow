// The settings screen is the densest list in the app and the one place that
// uppercases text itself, which is where the Turkish dotted-i bug showed up.
// These tests pin the headings, the four picker dialogs, and the subscription
// label that changes with state.

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:inkflow/core/enums/app_currency.dart';
import 'package:inkflow/data/models/studio_model.dart';
import 'package:inkflow/data/models/subscription_info.dart';
import 'package:inkflow/data/repositories/studio_repository.dart';
import 'package:inkflow/data/repositories/subscription_repository.dart';
import 'package:inkflow/features/auth/bloc/auth_bloc.dart';
import 'package:inkflow/features/settings/bloc/locale_cubit.dart';
import 'package:inkflow/features/settings/bloc/studio_bloc.dart';
import 'package:inkflow/features/settings/bloc/theme_cubit.dart';
import 'package:inkflow/features/settings/views/settings_screen.dart';
import 'package:inkflow/features/subscription/bloc/subscription_bloc.dart';

import '../helpers/test_harness.dart';

class _FakeStudioRepository extends StudioRepository {
  _FakeStudioRepository() : super(client: stubSupabaseClient());

  @override
  Future<StudioModel> fetchMyStudio() async => const StudioModel(
        id: 'studio-1',
        name: 'Kadıköy Ink',
        currency: AppCurrency.tryLira,
        slug: 'kadikoy-ink',
      );
}

class _FakeSubscriptionRepository extends SubscriptionRepository {}

/// A bloc whose state never moves, so the screen can be rendered in a state
/// the real bloc would only reach after a network round trip.
class _FakeAuthBloc extends AuthBloc {
  _FakeAuthBloc() : super(client: stubSupabaseClient());

  @override
  AuthState get state =>
      const Authenticated(userId: 'u1', email: 'ali@example.com');
}

class _FakeSubscriptionBloc extends SubscriptionBloc {
  _FakeSubscriptionBloc(this._state)
      : super(
          studioRepository: _FakeStudioRepository(),
          subscriptionRepository: _FakeSubscriptionRepository(),
        );

  final SubscriptionState _state;

  @override
  SubscriptionState get state => _state;
}

Widget _wrap({SubscriptionState? subscription}) {
  return MultiBlocProvider(
    providers: [
      BlocProvider<AuthBloc>(create: (_) => _FakeAuthBloc()),
      BlocProvider<SubscriptionBloc>(
        create: (_) => _FakeSubscriptionBloc(
          subscription ?? const SubscriptionUnknown(),
        ),
      ),
      BlocProvider(
        create: (_) =>
            StudioBloc(repository: _FakeStudioRepository())..add(LoadStudio()),
      ),
      BlocProvider(create: (_) => LocaleCubit()),
      BlocProvider(create: (_) => ThemeCubit()),
    ],
    child: wrapWithApp(const SettingsScreen()),
  );
}

/// The screen is a [ListView]: anything below the fold is never built, so
/// give it the height rather than scrolling in every single test.
void _useTallViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(400 * 3, 2400 * 3);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  setUp(() {
    // LocaleCubit and ThemeCubit both read SharedPreferences in their
    // constructors; without this the platform channel throws.
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('renders every section', (tester) async {
    _useTallViewport(tester);
    await tester.pumpWidget(_wrap());
    await tester.pumpAndSettle();

    expectNoOverflow(tester);
    expect(find.text('ali@example.com'), findsOneWidget);
    expect(find.text('Kadıköy Ink'), findsOneWidget);
    // The studio's booking link, built from its slug.
    expect(find.textContaining('kadikoy-ink'), findsOneWidget);
  });

  testWidgets('section headings are uppercased in Turkish, not in English',
      (tester) async {
    _useTallViewport(tester);
    await tester.pumpWidget(_wrap());
    await tester.pumpAndSettle();

    // String.toUpperCase() produces "DIL" and "ABONELIK" here — the dotless
    // I is a misspelling a Turkish reader notices straight away.
    expect(find.text('DİL'), findsOneWidget);
    expect(find.text('ABONELİK'), findsOneWidget);
    expect(find.text('DIL'), findsNothing);
    expect(find.text('ABONELIK'), findsNothing);
    // Letters with no i are unaffected either way.
    expect(find.text('GÖRÜNÜM'), findsOneWidget);
  });

  testWidgets('fits a narrow phone from top to bottom', (tester) async {
    // 320pt, and flutter_test draws each glyph as a full em square, so this
    // is a deliberately strict bound rather than a real-device measurement.
    tester.view.physicalSize = const Size(320 * 3, 640 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_wrap());
    await tester.pumpAndSettle();
    expectNoOverflow(tester);

    await tester.scrollUntilVisible(
      find.byType(ElevatedButton), // the sign-out button at the very bottom
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expectNoOverflow(tester);
  });

  group('the pickers open', () {
    Future<void> openTile(WidgetTester tester, String title) async {
      await tester.tap(find.text(title));
      await tester.pumpAndSettle();
    }

    testWidgets('currency', (tester) async {
      _useTallViewport(tester);
      await tester.pumpWidget(_wrap());
      await tester.pumpAndSettle();

      await openTile(tester, 'Para Birimi');

      expectNoOverflow(tester);
      expect(find.byType(SimpleDialog), findsOneWidget);
      // All three currencies offered, and the studio's own ticked.
      expect(find.byType(SimpleDialogOption), findsNWidgets(3));
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    });

    testWidgets('language', (tester) async {
      _useTallViewport(tester);
      await tester.pumpWidget(_wrap());
      await tester.pumpAndSettle();

      await openTile(tester, 'Dil');

      expectNoOverflow(tester);
      expect(find.byType(SimpleDialog), findsOneWidget);
      // Automatic, Turkish, English.
      expect(find.byType(SimpleDialogOption), findsNWidgets(3));
    });

    testWidgets('theme', (tester) async {
      _useTallViewport(tester);
      await tester.pumpWidget(_wrap());
      await tester.pumpAndSettle();

      await openTile(tester, 'Tema');

      expectNoOverflow(tester);
      expect(find.byType(SimpleDialog), findsOneWidget);
      // System, light, dark.
      expect(find.byType(SimpleDialogOption), findsNWidgets(3));
    });

    testWidgets('studio name, and it starts from the current name',
        (tester) async {
      _useTallViewport(tester);
      await tester.pumpWidget(_wrap());
      await tester.pumpAndSettle();

      await openTile(tester, 'Stüdyo Adı');

      expectNoOverflow(tester);
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller?.text,
        'Kadıköy Ink',
      );
    });
  });

  group('the subscription tile follows the subscription state', () {
    testWidgets('an unknown subscription reads as expired', (tester) async {
      _useTallViewport(tester);
      await tester.pumpWidget(_wrap());
      await tester.pumpAndSettle();

      expect(find.text('Süresi Doldu'), findsOneWidget);
      expectNoOverflow(tester);
    });

    testWidgets('a trial shows the days left', (tester) async {
      _useTallViewport(tester);
      final info = SubscriptionInfo(
        access: SubscriptionAccess.trial,
        trialEndsAt: DateTime.now().add(const Duration(days: 6)),
      );
      await tester.pumpWidget(_wrap(subscription: SubscriptionTrial(info)));
      await tester.pumpAndSettle();

      expectNoOverflow(tester);
      // Read the count off the model rather than hardcoding it: trialDaysLeft
      // rounds a Duration, so a literal here would depend on the clock.
      expect(
        find.text('Deneme — ${info.trialDaysLeft} gün kaldı'),
        findsOneWidget,
      );
      expect(find.text('Süresi Doldu'), findsNothing);
    });
  });
}
