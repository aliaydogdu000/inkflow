import 'package:equatable/equatable.dart';

/// Error codes emitted by [AuthBloc].
/// The View layer maps these to localized strings via AppLocalizations.
enum AuthErrorCode {
  signInFailed,
  signUpFailed,
  signOutFailed,
  invalidCredentials,
  emailNotConfirmed,
  userAlreadyRegistered,
  passwordTooShort,
  resetRequestFailed,
  resetCodeInvalid,
  resetFailed,
  samePassword,
  unexpected,
}

/// Base class for all authentication states.
abstract class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

/// Initial state – app has not yet checked the session.
class AuthInitial extends AuthState {
  const AuthInitial();
}

/// A request (sign-in, sign-up, sign-out) is in progress.
class AuthLoading extends AuthState {
  const AuthLoading();
}

/// The user is authenticated and has an active session.
class Authenticated extends AuthState {
  final String userId;
  final String? email;

  const Authenticated({required this.userId, this.email});

  @override
  List<Object?> get props => [userId, email];
}

/// No active session exists.
class Unauthenticated extends AuthState {
  const Unauthenticated();
}

/// A password reset code has been emailed. The user must now enter that code
/// together with a new password.
class PasswordResetCodeSent extends AuthState {
  final String email;

  const PasswordResetCodeSent({required this.email});

  @override
  List<Object?> get props => [email];
}

/// An error occurred during authentication.
/// Uses [AuthErrorCode] instead of a raw string so the View layer
/// can produce the correct localized message via AppLocalizations.
class AuthError extends AuthState {
  final AuthErrorCode code;

  const AuthError({required this.code});

  @override
  List<Object?> get props => [code];
}
