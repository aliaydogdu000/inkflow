import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthState;

import 'auth_event.dart';
import 'auth_state.dart';

export 'auth_event.dart';
export 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final SupabaseClient _client;
  late final StreamSubscription<dynamic> _authSubscription;

  AuthBloc({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client,
        super(const AuthInitial()) {
    // Register event handlers
    on<AuthCheckRequested>(_onAuthCheckRequested);
    on<SignInRequested>(_onSignInRequested);
    on<SignUpRequested>(_onSignUpRequested);
    on<SignOutRequested>(_onSignOutRequested);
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
      if (user != null) {
        emit(Authenticated(userId: user.id, email: user.email));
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
      if (user != null) {
        emit(Authenticated(userId: user.id, email: user.email));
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
      await _client.auth.signOut();
      emit(const Unauthenticated());
    } catch (_) {
      emit(const AuthError(code: AuthErrorCode.signOutFailed));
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
