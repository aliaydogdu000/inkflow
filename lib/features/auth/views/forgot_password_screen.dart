import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:inkflow/l10n/app_localizations.dart';

import '../../../core/theme/app_theme.dart';
import '../bloc/auth_bloc.dart';
import 'auth_error_l10n.dart';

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
        backgroundColor: Colors.transparent,
        elevation: 0,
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
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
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
                    _GlassCard(
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Icon(
                              sentTo == null
                                  ? Icons.lock_reset_outlined
                                  : Icons.mark_email_read_outlined,
                              size: 42,
                              color: colors.primary,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              sentTo == null
                                  ? l10n.resetPasswordEmailPrompt
                                  : l10n.resetPasswordCodePrompt(sentTo),
                              style: TextStyle(
                                fontSize: 14,
                                height: 1.4,
                                color: colors.onSurfaceAt(0.6),
                              ),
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
                                    color: colors.onSurfaceAt(0.38),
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
                            _PrimaryButton(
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
                        style: TextStyle(
                          color: colors.primary,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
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
      autofillHints: autofillHints,
      inputFormatters: inputFormatters,
      validator: validator,
      onFieldSubmitted: onFieldSubmitted,
      style: TextStyle(color: colors.onSurface, fontSize: 15),
      cursorColor: colors.primary,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: colors.onSurfaceAt(0.5), fontSize: 14),
        prefixIcon: Icon(icon, color: colors.onSurfaceAt(0.38), size: 20),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: colors.onSurfaceAt(0.06),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colors.onSurfaceAt(0.08)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colors.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colors.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colors.error, width: 1.5),
        ),
        errorStyle: TextStyle(color: colors.error, fontSize: 12),
      ),
    );
  }
}

// ─── Shared Widgets ────────────────────────────────────────────────────────────

/// A frosted-glass style container.
class _GlassCard extends StatelessWidget {
  final Widget child;
  const _GlassCard({required this.child});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: colors.onSurfaceAt(0.05),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: colors.onSurfaceAt(0.08)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 30,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Primary gradient action button.
class _PrimaryButton extends StatelessWidget {
  final String label;
  final bool isLoading;
  final VoidCallback onPressed;

  const _PrimaryButton({
    required this.label,
    required this.isLoading,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      height: 52,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: LinearGradient(
          colors: [colors.primary, const Color(0xFF6200EE)],
        ),
        boxShadow: [
          BoxShadow(
            color: colors.primary.withValues(alpha: 0.3),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isLoading ? null : onPressed,
          borderRadius: BorderRadius.circular(14),
          child: Center(
            child: isLoading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2.5,
                    ),
                  )
                // Button sits on the primary gradient in both themes, so
                // its label stays white regardless of theme mode.
                : Text(
                    label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                      letterSpacing: 0.5,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
