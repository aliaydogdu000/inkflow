import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

/// Brand mark shown above the sign-in and sign-up forms: the app icon with a
/// hairline border, so the black tile still reads on the dark background.
class AuthLogo extends StatelessWidget {
  const AuthLogo({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.of(context).line),
      ),
      clipBehavior: Clip.antiAlias,
      child: Image.asset('assets/icon/app_icon.png', fit: BoxFit.cover),
    );
  }
}

/// The card the auth forms sit in.
class AuthCard extends StatelessWidget {
  final Widget child;

  const AuthCard({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: child,
      ),
    );
  }
}

/// Full-width primary action that swaps its label for a spinner while the
/// request runs (and ignores taps meanwhile).
class AuthPrimaryButton extends StatelessWidget {
  final String label;
  final bool isLoading;
  final VoidCallback onPressed;

  const AuthPrimaryButton({
    super.key,
    required this.label,
    required this.isLoading,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SizedBox(
      height: 52,
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        // Keep the ink fill while loading instead of the disabled grey.
        style: ElevatedButton.styleFrom(
          disabledBackgroundColor: colors.primary,
          disabledForegroundColor: colors.onPrimary,
        ),
        child: isLoading
            ? SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  color: colors.onPrimary,
                  strokeWidth: 2.5,
                ),
              )
            : Text(label),
      ),
    );
  }
}
