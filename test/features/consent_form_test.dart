// The consent form is the one screen in the app with legal weight: what it
// renders is what the customer signed, and the region clause it shows is
// derived from the studio's currency rather than being chosen explicitly.
// These tests pin that mapping and the two validation gates, and check that
// the four templates survive the longest locale on the narrowest phone.

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inkflow/core/enums/app_currency.dart';
import 'package:inkflow/data/models/consent_form_model.dart';
import 'package:inkflow/data/models/studio_model.dart';
import 'package:inkflow/data/repositories/consent_form_repository.dart';
import 'package:inkflow/data/repositories/studio_repository.dart';
import 'package:inkflow/features/consent_forms/bloc/consent_form_bloc.dart';
import 'package:inkflow/features/consent_forms/templates/form_templates.dart';
import 'package:inkflow/features/consent_forms/views/consent_form_screen.dart';
import 'package:inkflow/features/settings/bloc/studio_bloc.dart';

import '../helpers/test_harness.dart';

class _FakeStudioRepository extends StudioRepository {
  _FakeStudioRepository(this.currency) : super(client: stubSupabaseClient());

  final AppCurrency currency;

  @override
  Future<StudioModel> fetchMyStudio() async => StudioModel(
        id: 'studio-1',
        name: 'Test Stüdyo',
        currency: currency,
        slug: 'test-studyo',
      );
}

class _FakeConsentFormRepository extends ConsentFormRepository {
  _FakeConsentFormRepository() : super(client: stubSupabaseClient());
}

Widget _wrap(
  FormTemplate template, {
  AppCurrency currency = AppCurrency.tryLira,
  ConsentFormModel? existingForm,
}) {
  return MultiBlocProvider(
    providers: [
      RepositoryProvider<ConsentFormRepository>(
        create: (_) => _FakeConsentFormRepository(),
      ),
      BlocProvider(
        create: (_) => StudioBloc(repository: _FakeStudioRepository(currency))
          ..add(LoadStudio()),
      ),
      BlocProvider(
        create: (context) => ConsentFormBloc(
          repository: context.read<ConsentFormRepository>(),
        ),
      ),
    ],
    child: wrapWithApp(
      ConsentFormScreen(
        appointmentId: 'a1',
        customerId: 'c1',
        template: template,
        existingForm: existingForm,
      ),
    ),
  );
}

FormTemplate _template(ConsentFormType type) =>
    FormTemplate.all.firstWhere((t) => t.type == type);

/// Lays the form out in one screenful.
///
/// The form is a [ListView], so off-screen entries are not built at all and
/// no finder can reach them. Tests about validation care about the whole
/// form at once, not about scrolling, so they give it the room.
void _useTallViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(400 * 3, 2400 * 3);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

/// Turns on every switch on screen, including the region-consent one.
Future<void> _acceptEverything(WidgetTester tester) async {
  for (final switchTile in find.byType(SwitchListTile).evaluate().toList()) {
    await tester.tap(find.byWidget(switchTile.widget));
    await tester.pumpAndSettle();
  }
}

void main() {
  testWidgets('every template renders on a narrow phone', (tester) async {
    // 320pt, and flutter_test draws each glyph as a full em square, so the
    // consent sentences are roughly twice their real width here. Passing
    // means a real device has plenty of room.
    tester.view.physicalSize = const Size(320 * 3, 640 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final template in FormTemplate.all) {
      // A fresh tree per template: otherwise the next form reuses the
      // previous one's scroll position (already at the bottom).
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(_wrap(template));
      await tester.pumpAndSettle();
      expectNoOverflow(tester);

      // Scroll the whole way down rather than enlarging the viewport: the
      // point of this test is that the bottom of the form is reachable and
      // lays out correctly at this width too.
      await tester.scrollUntilVisible(
        find.text('Onayla ve Gönder'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      expectNoOverflow(tester);
      expect(find.text('Onayla ve Gönder'), findsOneWidget);
    }
  });

  testWidgets('the guardian template renders its two text fields',
      (tester) async {
    await tester.pumpWidget(_wrap(_template(ConsentFormType.guardian)));
    await tester.pumpAndSettle();

    expectNoOverflow(tester);
    expect(find.byType(TextFormField), findsNWidgets(2));
    expect(find.text('Veli/vasi adı soyadı'), findsOneWidget);
    expect(find.text('Müşteriye yakınlık derecesi'), findsOneWidget);
  });

  testWidgets('the photo template marks its optional statement as optional',
      (tester) async {
    // allowFaceVisible is the only isRequired: false field in the app; if the
    // flag stopped being honoured the customer would be forced to consent to
    // their face being published.
    await tester.pumpWidget(_wrap(_template(ConsentFormType.photoRelease)));
    await tester.pumpAndSettle();

    expectNoOverflow(tester);
    expect(find.text('İsteğe bağlı'), findsOneWidget);
  });

  group('the region clause follows the studio currency', () {
    testWidgets('TRY studios see the KVKK clause', (tester) async {
      await tester.pumpWidget(_wrap(_template(ConsentFormType.intake)));
      await tester.pumpAndSettle();

      expectNoOverflow(tester);
      expect(find.textContaining('KVKK'), findsOneWidget);
    });

    testWidgets('EUR studios see the GDPR clause', (tester) async {
      await tester.pumpWidget(
        _wrap(_template(ConsentFormType.intake), currency: AppCurrency.euro),
      );
      await tester.pumpAndSettle();

      expectNoOverflow(tester);
      expect(find.textContaining('GDPR'), findsOneWidget);
      expect(find.textContaining('KVKK'), findsNothing);
    });

    testWidgets('USD studios see the health-data clause', (tester) async {
      await tester.pumpWidget(
        _wrap(_template(ConsentFormType.intake), currency: AppCurrency.usDollar),
      );
      await tester.pumpAndSettle();

      expectNoOverflow(tester);
      expect(find.textContaining('kişisel sağlık verilerimi'), findsOneWidget);
      expect(find.textContaining('KVKK'), findsNothing);
    });
  });

  testWidgets('submitting an empty form complains about required fields',
      (tester) async {
    _useTallViewport(tester);
    await tester.pumpWidget(_wrap(_template(ConsentFormType.intake)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Onayla ve Gönder'));
    await tester.pump(); // let the SnackBar in

    expect(find.text('Lütfen tüm zorunlu alanları doldurun.'), findsOneWidget);
    expectNoOverflow(tester);
  });

  testWidgets('a complete form still refuses to submit without a signature',
      (tester) async {
    _useTallViewport(tester);
    await tester.pumpWidget(_wrap(_template(ConsentFormType.intake)));
    await tester.pumpAndSettle();

    await _acceptEverything(tester);

    await tester.tap(find.text('Onayla ve Gönder'));
    await tester.pump();

    // The required-fields gate is now satisfied, so the complaint must be
    // about the empty signature pad instead.
    expect(find.text('Lütfen tüm zorunlu alanları doldurun.'), findsNothing);
    expect(find.text('Lütfen formun altına imzanızı atın.'), findsOneWidget);
    expectNoOverflow(tester);
  });

  testWidgets('an already-signed form is read only', (tester) async {
    _useTallViewport(tester);
    await tester.pumpWidget(
      _wrap(
        _template(ConsentFormType.intake),
        existingForm: const ConsentFormModel(
          id: 'f1',
          formType: 'intake',
          formData: {
            'isAdult': true,
            'noBloodDisease': true,
            'noSkinDisease': true,
            'confirmSterile': true,
            'regionConsent': {'region': 'tr', 'accepted': true},
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expectNoOverflow(tester);
    // No submit button, and nothing the customer can flip back.
    expect(find.text('Onayla ve Gönder'), findsNothing);
    for (final tile in tester.widgetList<SwitchListTile>(
      find.byType(SwitchListTile),
    )) {
      expect(tile.onChanged, isNull, reason: 'a signed form must stay frozen');
      expect(tile.value, isTrue, reason: 'stored answers must be shown back');
    }
  });
}
