// The paywall is the only screen a studio with a lapsed subscription can
// reach, so anything broken here is a hard stop rather than an annoyance.
// It also carries the Terms and Privacy links Apple requires.

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inkflow/data/models/subscription_info.dart';
import 'package:inkflow/data/repositories/studio_repository.dart';
import 'package:inkflow/data/repositories/subscription_repository.dart';
import 'package:inkflow/features/auth/bloc/auth_bloc.dart';
import 'package:inkflow/features/subscription/bloc/subscription_bloc.dart';
import 'package:inkflow/features/subscription/views/paywall_screen.dart';

import '../helpers/test_harness.dart';

class _FakeStudioRepository extends StudioRepository {
  _FakeStudioRepository() : super(client: stubSupabaseClient());
}

class _FakeSubscriptionRepository extends SubscriptionRepository {}

class _FakeAuthBloc extends AuthBloc {
  _FakeAuthBloc() : super(client: stubSupabaseClient());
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

Widget _wrap(SubscriptionState state) {
  return MultiBlocProvider(
    providers: [
      BlocProvider<AuthBloc>(create: (_) => _FakeAuthBloc()),
      BlocProvider<SubscriptionBloc>(create: (_) => _FakeSubscriptionBloc(state)),
    ],
    child: wrapWithApp(const PaywallScreen()),
  );
}

/// A lapsed studio with real store prices loaded.
const _withOffers = SubscriptionExpired(
  offers: [
    SubscriptionOffer(plan: SubscriptionPlan.monthly, priceString: '₺249,99'),
    SubscriptionOffer(plan: SubscriptionPlan.yearly, priceString: '₺2.499,99'),
  ],
);

void main() {
  testWidgets('renders with store prices', (tester) async {
    await tester.pumpWidget(_wrap(_withOffers));
    await tester.pumpAndSettle();

    expectNoOverflow(tester);
    expect(find.text('₺249,99'), findsOneWidget);
    expect(find.text('₺2.499,99'), findsOneWidget);
  });

  testWidgets('renders when the store never answered', (tester) async {
    // RevenueCat is not configured in every build flavour, so the paywall has
    // to stand up with no prices at all rather than showing a blank card.
    await tester.pumpWidget(_wrap(const SubscriptionExpired()));
    await tester.pumpAndSettle();

    expectNoOverflow(tester);
    expect(find.byType(PaywallScreen), findsOneWidget);
  });

  testWidgets('disables its buttons while a purchase is running',
      (tester) async {
    await tester.pumpWidget(
      _wrap(
        const SubscriptionExpired(
          offers: [
            SubscriptionOffer(
                plan: SubscriptionPlan.monthly, priceString: '₺249,99'),
            SubscriptionOffer(
                plan: SubscriptionPlan.yearly, priceString: '₺2.499,99'),
          ],
          isPurchasing: true,
        ),
      ),
    );
    // pump, not pumpAndSettle: the busy state shows a spinner, which never
    // settles.
    await tester.pump();

    expectNoOverflow(tester);
    // Nothing on this screen may be tappable mid-purchase: a second tap on
    // Subscribe would start a second store transaction.
    for (final button in tester.widgetList<TextButton>(find.byType(TextButton))) {
      expect(button.onPressed, isNull);
    }

    // Tear the tree down and let the clock run out: the other tests reach
    // this state through pumpAndSettle, which drains GoTrue's one-shot
    // start-up timer for them. This one cannot settle, because the busy
    // state shows a spinner that animates forever.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('fits a narrow phone', (tester) async {
    // 320pt, and flutter_test draws each glyph as a full em square, so this
    // is a deliberately strict bound rather than a real-device measurement.
    tester.view.physicalSize = const Size(320 * 3, 640 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_wrap(_withOffers));
    await tester.pumpAndSettle();
    expectNoOverflow(tester);

    // The Terms / Privacy pair sits at the very bottom of a scrolling card.
    await tester.scrollUntilVisible(
      find.text('Kullanım Koşulları'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expectNoOverflow(tester);
    expect(find.text('Gizlilik Politikası'), findsOneWidget);
  });
}
