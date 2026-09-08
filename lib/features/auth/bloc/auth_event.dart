import 'package:equatable/equatable.dart';

/// Base class for all authentication events.
abstract class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

/// Fired on app startup to check current session.
class AuthCheckRequested extends AuthEvent {
  const AuthCheckRequested();
}

/// Fired when the user submits the login form.
class SignInRequested extends AuthEvent {
  final String email;
  final String password;

  const SignInRequested({required this.email, required this.password});

  @override
  List<Object?> get props => [email, password];
}

/// Fired when the user submits the register form.
class SignUpRequested extends AuthEvent {
  final String email;
  final String password;

  const SignUpRequested({required this.email, required this.password});

  @override
  List<Object?> get props => [email, password];
}

/// Fired when the user taps sign out.
class SignOutRequested extends AuthEvent {
  const SignOutRequested();
}

/// Fired when the user asks for a password reset code to be emailed.
class PasswordResetCodeRequested extends AuthEvent {
  final String email;

  const PasswordResetCodeRequested({required this.email});

  @override
  List<Object?> get props => [email];
}

/// Fired when the user submits the emailed code together with a new password.
class PasswordResetSubmitted extends AuthEvent {
  final String email;
  final String code;
  final String newPassword;

  const PasswordResetSubmitted({
    required this.email,
    required this.code,
    required this.newPassword,
  });

  @override
  List<Object?> get props => [email, code, newPassword];
}

