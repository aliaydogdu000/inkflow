// Sign-in, sign-up and password reset are the first three screens a new
// tester sees, and the only ones reachable without an account. The reset flow
// in particular is two-step and switches on a bloc state, which is the kind
// of thing that is easy to break without noticing.

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inkflow/features/auth/bloc/auth_bloc.dart';
import 'package:inkflow/features/auth/views/forgot_password_screen.dart';
import 'package:inkflow/features/auth/views/login_screen.dart';
import 'package:inkflow/features/auth/views/register_screen.dart';

import '../helpers/test_harness.dart';

/// An [AuthBloc] whose state can be driven from the test.
///
/// The real bloc only reaches [PasswordResetCodeSent] after Supabase has
/// actually mailed a code, and the reset screen's second step exists only in
/// response to that state.
class _ControllableAuthBloc extends AuthBloc {
  _ControllableAuthBloc() : super(client: stubSupabaseClient());

  void push(AuthState state) => emit(state);
}

Widget _wrap(Widget child, {AuthBloc? bloc}) {
  return BlocProvider<AuthBloc>(
    create: (_) => bloc ?? _ControllableAuthBloc(),
    child: wrapWithApp(child),
  );
}

/// 320pt — the narrowest phone still in use. flutter_test draws each glyph as
/// a full em square, so this is a deliberately strict bound rather than a
/// real-device measurement.
void _useNarrowPhone(WidgetTester tester) {
  tester.view.physicalSize = const Size(320 * 3, 640 * 3);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  group('sign in', () {
    testWidgets('renders', (tester) async {
      await tester.pumpWidget(_wrap(const LoginScreen()));
      await tester.pumpAndSettle();

      expectNoOverflow(tester);
      expect(find.byType(TextFormField), findsNWidgets(2));
    });

    testWidgets('fits a narrow phone', (tester) async {
      _useNarrowPhone(tester);
      await tester.pumpWidget(_wrap(const LoginScreen()));
      await tester.pumpAndSettle();

      expectNoOverflow(tester);
    });

    testWidgets('refuses a malformed email', (tester) async {
      await tester.pumpWidget(_wrap(const LoginScreen()));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).first, 'not-an-email');
      await tester.enterText(find.byType(TextFormField).last, 'hunter22');
      await tester.tap(find.byType(GestureDetector).first);
      await tester.pumpAndSettle();

      // Still on the form: validation refused to submit.
      expect(find.byType(LoginScreen), findsOneWidget);
      expectNoOverflow(tester);
    });
  });

  group('sign up', () {
    testWidgets('renders', (tester) async {
      await tester.pumpWidget(_wrap(const RegisterScreen()));
      await tester.pumpAndSettle();

      expectNoOverflow(tester);
    });

    testWidgets('fits a narrow phone', (tester) async {
      _useNarrowPhone(tester);
      await tester.pumpWidget(_wrap(const RegisterScreen()));
      await tester.pumpAndSettle();

      expectNoOverflow(tester);
    });
  });

  group('password reset', () {
    testWidgets('starts by asking for an email only', (tester) async {
      await tester.pumpWidget(_wrap(const ForgotPasswordScreen()));
      await tester.pumpAndSettle();

      expectNoOverflow(tester);
      expect(find.byType(TextFormField), findsOneWidget);
    });

    testWidgets('moves to the code step once the mail is sent',
        (tester) async {
      final bloc = _ControllableAuthBloc();
      await tester.pumpWidget(_wrap(const ForgotPasswordScreen(), bloc: bloc));
      await tester.pumpAndSettle();

      bloc.push(const PasswordResetCodeSent(email: 'ali@example.com'));
      await tester.pumpAndSettle();

      expectNoOverflow(tester);
      // Step 2 swaps the email field out for the code and new-password
      // fields — the address is already known, so it is shown as text.
      expect(find.byType(TextFormField), findsNWidgets(2));
      expect(find.textContaining('ali@example.com'), findsOneWidget);
    });

    testWidgets('accepts codes of any length Supabase may be configured for',
        (tester) async {
      // Supabase's email OTP length is a project setting between 6 and 10.
      // It was 6 in the app and 8 on the server once already, which made
      // every real reset fail; the validator must not pin a single length.
      final bloc = _ControllableAuthBloc();
      await tester.pumpWidget(_wrap(const ForgotPasswordScreen(), bloc: bloc));
      await tester.pumpAndSettle();

      bloc.push(const PasswordResetCodeSent(email: 'ali@example.com'));
      await tester.pumpAndSettle();

      final fields = find.byType(TextFormField);
      final codeField = fields.first;
      final passwordField = fields.last;

      bool formAccepts() {
        final form = tester.widget<Form>(find.byType(Form));
        return (form.key as GlobalKey<FormState>).currentState!.validate();
      }

      await tester.enterText(passwordField, 'yeni-parola-1');

      for (final code in ['123456', '12345678', '1234567890']) {
        await tester.enterText(codeField, code);
        await tester.pumpAndSettle();
        expect(formAccepts(), isTrue,
            reason: 'a ${code.length}-digit code must be accepted');
      }

      // Anything shorter than six is refused. There is no "too long" case to
      // test: the field caps input at ten digits, so an eleventh never
      // arrives.
      await tester.enterText(codeField, '12345');
      await tester.pumpAndSettle();
      expect(formAccepts(), isFalse, reason: 'five digits must be refused');

      expectNoOverflow(tester);
    });

    testWidgets('fits a narrow phone on both steps', (tester) async {
      _useNarrowPhone(tester);
      final bloc = _ControllableAuthBloc();
      await tester.pumpWidget(_wrap(const ForgotPasswordScreen(), bloc: bloc));
      await tester.pumpAndSettle();
      expectNoOverflow(tester);

      bloc.push(const PasswordResetCodeSent(email: 'ali@example.com'));
      await tester.pumpAndSettle();
      expectNoOverflow(tester);
    });
  });
}
