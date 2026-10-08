import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:inkflow/l10n/app_localizations.dart';

import '../../../core/theme/app_theme.dart';
import '../bloc/auth_bloc.dart';
import 'auth_error_l10n.dart';
import 'auth_widgets.dart';

/// Two-step password reset, entirely in-app.
///
/// Step 1: the user enters their email and Supabase mails a 6-digit recovery
/// code. Step 2: the user enters that code together with a new password.
/// A code was chosen over the emailed link so no URL scheme, deep link or
/// redirect allowlist has to be configured on either platform.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _codeController = TextEditingController();
  final _newPasswordController = TextEditingController();
  bool _obscurePassword = true;

  /// Non-null once the code has been mailed — this is what switches the form
  /// from step 1 to step 2.
  String? _sentToEmail;

  static final _emailRegex = RegExp(
    r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
  );

  @override
  void dispose() {
    _emailController.dispose();
    _codeController.dispose();
    _newPasswordController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final bloc = context.read<AuthBloc>();
    final sentTo = _sentToEmail;
    if (sentTo == null) {
      bloc.add(PasswordResetCodeRequested(
        email: _emailController.text.trim(),
      ));
    } else {
      bloc.add(PasswordResetSubmitted(
        email: sentTo,
        code: _codeController.text.trim(),
        newPassword: _newPasswordController.text,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final sentTo = _sentToEmail;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.resetPasswordTitle),
      ),
      extendBodyBehindAppBar: true,
      body: BlocConsumer<AuthBloc, AuthState>(
        listener: (context, state) {
          if (state is AuthError) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(
                  content: Text(state.code.localize(l10n)),
                  backgroundColor: colors.error,
                ),
              );
          }
          if (state is PasswordResetCodeSent) {
            setState(() => _sentToEmail = state.email);
          }
          if (state is Authenticated) {
            // Verifying the code signs the user in, so the reset ends with an
            // active session. Pop back – the root navigator handles the
            // redirect, same as the register screen.
            Navigator.of(context).popUntil((route) => route.isFirst);
          }
        },
        builder: (context, state) {
          return SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AuthCard(
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Icon(
                              sentTo == null
                                  ? Icons.lock_reset_outlined
                                  : Icons.mark_email_read_outlined,
                              size: 40,
                              color: colors.onSurface,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              sentTo == null
                                  ? l10n.resetPasswordEmailPrompt
                                  : l10n.resetPasswordCodePrompt(sentTo),
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.of(context).muted),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 28),
                            if (sentTo == null) ...[
                              _buildTextField(
                                colors: colors,
                                controller: _emailController,
                                label: l10n.email,
                                icon: Icons.email_outlined,
                                keyboardType: TextInputType.emailAddress,
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return l10n.validationEmailRequired;
                                  }
                                  if (!_emailRegex.hasMatch(value.trim())) {
                                    return l10n.validationEmailInvalid;
                                  }
                                  return null;
                                },
                                onFieldSubmitted: (_) => _submit(),
                              ),
                            ] else ...[
                              _buildTextField(
                                colors: colors,
                                controller: _codeController,
                                label: l10n.resetPasswordCode,
                                icon: Icons.pin_outlined,
                                keyboardType: TextInputType.number,
                                // Lets iOS and Android offer the code from the
                                // email above the keyboard, so it can be filled
                                // with one tap instead of switching apps to
                                // read it.
                                autofillHints: const [
                                  AutofillHints.oneTimeCode,
                                ],
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                  LengthLimitingTextInputFormatter(10),
                                ],
                                validator: (value) {
                                  final code = value?.trim() ?? '';
                                  if (code.isEmpty) {
                                    return l10n.validationCodeRequired;
                                  }
                                  // Supabase's email OTP length is a project
                                  // setting (6-10), so don't hardcode one
                                  // length here — a server-side change should
                                  // not break the app.
                                  if (code.length < 6 || code.length > 10) {
                                    return l10n.validationCodeInvalid;
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 16),
                              _buildTextField(
                                colors: colors,
                                controller: _newPasswordController,
                                label: l10n.resetPasswordNewPassword,
                                icon: Icons.lock_outline,
                                obscure: _obscurePassword,
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_off_outlined
                                        : Icons.visibility_outlined,
                                    color: AppColors.of(context).muted,
                                    size: 20,
                                  ),
                                  onPressed: () => setState(() {
                                    _obscurePassword = !_obscurePassword;
                                  }),
                                ),
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return l10n.validationPasswordRequired;
                                  }
                                  if (value.length < 6) {
                                    return l10n.validationPasswordTooShort;
                                  }
                                  return null;
                                },
                                onFieldSubmitted: (_) => _submit(),
                              ),
                            ],
                            const SizedBox(height: 28),
                            AuthPrimaryButton(
                              label: sentTo == null
                                  ? l10n.resetPasswordSendCode
                                  : l10n.resetPasswordSubmit,
                              isLoading: state is AuthLoading,
                              onPressed: _submit,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    GestureDetector(
                      onTap: () => Navigator.of(context).pop(),
                      child: Text(
                        l10n.resetPasswordBackToSignIn,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(decoration: TextDecoration.underline),
                      ),
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTextField({
    required ColorScheme colors,
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool obscure = false,
    Widget? suffixIcon,
    TextInputType keyboardType = TextInputType.text,
    Iterable<String>? autofillHints,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
    void Function(String)? onFieldSubmitted,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboardType,
      validator: validator,
      onFieldSubmitted: onFieldSubmitted,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 20),
        suffixIcon: suffixIcon,
      ),
    );
  }
}


