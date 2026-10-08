import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthState;

import '../../../core/services/push_notification_service.dart';
import 'auth_event.dart';
import 'auth_state.dart';

export 'auth_event.dart';
export 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final SupabaseClient _client;

  /// Only used to deregister this device on sign-out. Sign-out is reachable
  /// from three screens (settings, paywall, the subscription retry screen), so
  /// the cleanup lives here rather than at each call site — a future fourth
  /// entry point would otherwise silently leave the device registered.
  final PushNotificationService? _pushService;

  late final StreamSubscription<dynamic> _authSubscription;

  AuthBloc({SupabaseClient? client, PushNotificationService? pushService})
      : _client = client ?? Supabase.instance.client,
        _pushService = pushService,
        super(const AuthInitial()) {
    // Register event handlers
    on<AuthCheckRequested>(_onAuthCheckRequested);
    on<SignInRequested>(_onSignInRequested);
    on<SignUpRequested>(_onSignUpRequested);
    on<SignOutRequested>(_onSignOutRequested);
    on<PasswordResetCodeRequested>(_onPasswordResetCodeRequested);
    on<PasswordResetSubmitted>(_onPasswordResetSubmitted);
    on<_AuthStateChanged>(_onAuthStateChanged);

    // Listen to Supabase onAuthStateChange stream
    _authSubscription = _client.auth.onAuthStateChange.listen((data) {
      final session = data.session;
      add(_AuthStateChanged(isAuthenticated: session != null));
    });
  }

  /// Check current session on app startup.
  Future<void> _onAuthCheckRequested(
    AuthCheckRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      final session = _client.auth.currentSession;
      if (session != null) {
        emit(Authenticated(
          userId: session.user.id,
          email: session.user.email,
        ));
      } else {
        emit(const Unauthenticated());
      }
    } catch (_) {
      emit(const AuthError(code: AuthErrorCode.unexpected));
    }
  }

  /// Sign in with email and password.
  Future<void> _onSignInRequested(
    SignInRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      final response = await _client.auth.signInWithPassword(
        email: event.email,
        password: event.password,
      );
      final user = response.user;
      // With email confirmation on, signUp returns the user but no session.
      // Treating that as signed-in leaves every RLS call failing behind the
      // home screen, so send the user to their inbox instead.
      if (user != null && response.session != null) {
        emit(Authenticated(userId: user.id, email: user.email));
      } else if (user != null) {
        emit(const AuthError(code: AuthErrorCode.emailNotConfirmed));
      } else {
        emit(const AuthError(code: AuthErrorCode.signInFailed));
      }
    } on AuthException catch (e) {
      emit(AuthError(code: _mapAuthError(e.message)));
    } catch (_) {
      emit(const AuthError(code: AuthErrorCode.unexpected));
    }
  }

  /// Sign up with email and password.
  Future<void> _onSignUpRequested(
    SignUpRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      final response = await _client.auth.signUp(
        email: event.email,
        password: event.password,
      );
      final user = response.user;
      // With email confirmation on, signUp returns the user but no session.
      // Treating that as signed-in leaves every RLS call failing behind the
      // home screen, so send the user to their inbox instead.
      if (user != null && response.session != null) {
        emit(Authenticated(userId: user.id, email: user.email));
      } else if (user != null) {
        emit(const AuthError(code: AuthErrorCode.emailNotConfirmed));
      } else {
        emit(const AuthError(code: AuthErrorCode.signUpFailed));
      }
    } on AuthException catch (e) {
      emit(AuthError(code: _mapAuthError(e.message)));
    } catch (_) {
      emit(const AuthError(code: AuthErrorCode.unexpected));
    }
  }

  /// Sign out.
  Future<void> _onSignOutRequested(
    SignOutRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      // Before signing out, while the session still satisfies the row's RLS
      // check. Afterwards the device would keep receiving push notifications
      // for a studio the user no longer has access to.
      await _pushService?.unregisterDevice();
      await _client.auth.signOut();
      emit(const Unauthenticated());
    } catch (_) {
      emit(const AuthError(code: AuthErrorCode.signOutFailed));
    }
  }

  /// Email a 6-digit recovery code. Supabase reports success even for
  /// addresses that have no account, so this never reveals whether one exists.
  Future<void> _onPasswordResetCodeRequested(
    PasswordResetCodeRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      await _client.auth.resetPasswordForEmail(event.email);
      emit(PasswordResetCodeSent(email: event.email));
    } catch (_) {
      emit(const AuthError(code: AuthErrorCode.resetRequestFailed));
    }
  }

  /// Verify the emailed code, then set the new password.
  ///
  /// Verifying the code already creates a session, so if the password update
  /// then fails the user would be left signed in with their *old* password —
  /// a confusing half-success. Sign out in that case so the state stays honest.
  Future<void> _onPasswordResetSubmitted(
    PasswordResetSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());

    try {
      await _client.auth.verifyOTP(
        type: OtpType.recovery,
        email: event.email,
        token: event.code,
      );
    } catch (_) {
      emit(const AuthError(code: AuthErrorCode.resetCodeInvalid));
      return;
    }

    try {
      final response = await _client.auth.updateUser(
        UserAttributes(password: event.newPassword),
      );
      final user = response.user;
      if (user == null) {
        await _client.auth.signOut();
        emit(const AuthError(code: AuthErrorCode.resetFailed));
        return;
      }
      emit(Authenticated(userId: user.id, email: user.email));
    } on AuthException catch (e) {
      final code = _mapAuthError(e.message);
      // Supabase rejects setting the password to the one already in use. That
      // is not a broken state: the code was verified, the session is valid and
      // the account's password really is what the user just typed — so leave
      // them signed in and only tell them nothing changed. Signing out here
      // would force them to request a brand new code for no reason.
      if (code == AuthErrorCode.samePassword) {
        emit(const AuthError(code: AuthErrorCode.samePassword));
        return;
      }
      await _client.auth.signOut();
      emit(AuthError(code: code));
    } catch (_) {
      await _client.auth.signOut();
      emit(const AuthError(code: AuthErrorCode.resetFailed));
    }
  }

  /// Handle auth state changes from the stream.
  void _onAuthStateChanged(
    _AuthStateChanged event,
    Emitter<AuthState> emit,
  ) {
    if (event.isAuthenticated) {
      final session = _client.auth.currentSession;
      if (session != null) {
        emit(Authenticated(
          userId: session.user.id,
          email: session.user.email,
        ));
      }
    } else {
      // Only emit Unauthenticated if we're not already in a loading
      // or error state (to avoid overriding error feedback).
      if (state is! AuthLoading && state is! AuthError) {
        emit(const Unauthenticated());
      }
    }
  }

  /// Maps Supabase error messages to [AuthErrorCode] values.
  AuthErrorCode _mapAuthError(String message) {
    final lower = message.toLowerCase();
    if (lower.contains('invalid login credentials') ||
        lower.contains('invalid_credentials')) {
      return AuthErrorCode.invalidCredentials;
    }
    if (lower.contains('email not confirmed')) {
      return AuthErrorCode.emailNotConfirmed;
    }
    if (lower.contains('user already registered') ||
        lower.contains('already been registered')) {
      return AuthErrorCode.userAlreadyRegistered;
    }
    if (lower.contains('password') && lower.contains('short')) {
      return AuthErrorCode.passwordTooShort;
    }
    if (lower.contains('should be different from the old password') ||
        lower.contains('same_password')) {
      return AuthErrorCode.samePassword;
    }
    return AuthErrorCode.unexpected;
  }

  @override
  Future<void> close() {
    _authSubscription.cancel();
    return super.close();
  }
}

/// Internal event – only dispatched from within [AuthBloc].
/// Kept private to this library so it cannot be dispatched externally.
class _AuthStateChanged extends AuthEvent {
  final bool isAuthenticated;

  const _AuthStateChanged({required this.isAuthenticated});

  @override
  List<Object?> get props => [isAuthenticated];
}
