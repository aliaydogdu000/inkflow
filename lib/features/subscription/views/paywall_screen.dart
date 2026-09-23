import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/models/subscription_info.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../bloc/subscription_bloc.dart';

// Source lives in public/terms.html and public/privacy.html. These URLs are
// live only once those files are copied into the inkflow-booking repo — see
// public/README.md. Until then the links 404; they previously pointed at
// inkflow.app, a domain this project does not own.
const _kTermsUrl = 'https://booking.inkflowpro.studio/terms.html';
const _kPrivacyUrl = 'https://booking.inkflowpro.studio/privacy.html';

/// Shown by the app gate when the studio has no active entitlement.
/// The only ways out are a successful purchase/restore or signing out.
class PaywallScreen extends StatefulWidget {
  const PaywallScreen({super.key});

  @override
  State<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends State<PaywallScreen> {
  SubscriptionPlan _selectedPlan = SubscriptionPlan.yearly;

  String _errorText(AppLocalizations l10n, SubscriptionErrorCode code) {
    return switch (code) {
      SubscriptionErrorCode.storeNotConfigured =>
        l10n.paywallErrorStoreNotConfigured,
      SubscriptionErrorCode.purchaseFailed => l10n.paywallErrorPurchaseFailed,
      SubscriptionErrorCode.restoreFailed => l10n.paywallErrorRestoreFailed,
      SubscriptionErrorCode.restoreNothingToRestore =>
        l10n.paywallErrorNothingToRestore,
      SubscriptionErrorCode.checkFailed => l10n.subscriptionCheckFailed,
    };
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.parse(url);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      body: BlocConsumer<SubscriptionBloc, SubscriptionState>(
        listener: (context, state) {
          if (state is SubscriptionExpired && state.error != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(_errorText(l10n, state.error!)),
                backgroundColor: colors.error.withValues(alpha: 0.9),
              ),
            );
          }
        },
        builder: (context, state) {
          final expired =
              state is SubscriptionExpired ? state : const SubscriptionExpired();
          final isBusy = expired.isPurchasing || state is SubscriptionUnknown;

          return SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: _GlassCard(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildHeader(l10n, colors),
                        const SizedBox(height: 24),
                        _buildFeatureList(l10n, colors),
                        const SizedBox(height: 24),
                        _buildPlanSelector(l10n, colors, expired),
                        const SizedBox(height: 24),
                        _buildSubscribeButton(l10n, colors, expired, isBusy),
                        const SizedBox(height: 12),
                        TextButton(
                          onPressed: isBusy
                              ? null
                              : () => context
                                  .read<SubscriptionBloc>()
                                  .add(const SubscriptionRestoreRequested()),
                          child: Text(
                            l10n.paywallRestore,
                            style: TextStyle(
                              color: colors.onSurfaceAt(0.7),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        _buildFooter(l10n, colors, isBusy),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeader(AppLocalizations l10n, ColorScheme colors) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: colors.primary.withValues(alpha: 0.1),
            boxShadow: [
              BoxShadow(
                color: colors.primary.withValues(alpha: 0.4),
                blurRadius: 24,
              ),
            ],
          ),
          child: Icon(Icons.workspace_premium_rounded,
              size: 48, color: colors.primary),
        ),
        const SizedBox(height: 16),
        Text(
          l10n.paywallTitle,
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: colors.onSurface,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          l10n.paywallHeadline,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 15,
            color: colors.onSurfaceAt(0.7),
          ),
        ),
      ],
    );
  }

  Widget _buildFeatureList(AppLocalizations l10n, ColorScheme colors) {
    final features = [
      l10n.paywallFeatureAppointments,
      l10n.paywallFeatureConsent,
      l10n.paywallFeatureInventory,
      l10n.paywallFeatureFinance,
    ];
    return Column(
      children: [
        for (final feature in features)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                Icon(Icons.check_circle_rounded,
                    size: 20, color: colors.secondary),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    feature,
                    style: TextStyle(
                      fontSize: 14,
                      color: colors.onSurfaceAt(0.85),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildPlanSelector(
      AppLocalizations l10n, ColorScheme colors, SubscriptionExpired state) {
    SubscriptionOffer? offerFor(SubscriptionPlan plan) {
      for (final offer in state.offers) {
        if (offer.plan == plan) return offer;
      }
      return null;
    }

    Widget planCard(SubscriptionPlan plan, String label, {String? badge}) {
      final selected = _selectedPlan == plan;
      final offer = offerFor(plan);
      return Expanded(
        child: GestureDetector(
          onTap: () => setState(() => _selectedPlan = plan),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
            decoration: BoxDecoration(
              color: selected
                  ? colors.primary.withValues(alpha: 0.15)
                  : colors.onSurfaceAt(0.04),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: selected
                    ? colors.primary
                    : colors.onSurfaceAt(0.08),
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Column(
              children: [
                if (badge != null) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: colors.secondary.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      badge,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: colors.secondary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: selected
                        ? colors.onSurface
                        : colors.onSurfaceAt(0.8),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  offer?.priceString ?? l10n.paywallPriceAtCheckout,
                  style: TextStyle(
                    fontSize: offer?.priceString != null ? 16 : 11,
                    fontWeight: offer?.priceString != null
                        ? FontWeight.bold
                        : FontWeight.normal,
                    color: selected
                        ? colors.primary
                        : colors.onSurfaceAt(0.6),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        planCard(SubscriptionPlan.monthly, l10n.paywallMonthly),
        const SizedBox(width: 12),
        planCard(SubscriptionPlan.yearly, l10n.paywallYearly,
            badge: l10n.paywallBestValue),
      ],
    );
  }

  Widget _buildSubscribeButton(
    AppLocalizations l10n,
    ColorScheme colors,
    SubscriptionExpired state,
    bool isBusy,
  ) {
    SubscriptionOffer? selectedOffer;
    for (final offer in state.offers) {
      if (offer.plan == _selectedPlan) selectedOffer = offer;
    }

    return Container(
      width: double.infinity,
      height: 52,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: colors.primary.withValues(alpha: 0.3),
            blurRadius: 16,
          ),
        ],
      ),
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: colors.primary,
          foregroundColor: Colors.black,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        onPressed: isBusy || selectedOffer == null
            ? null
            : () => context
                .read<SubscriptionBloc>()
                .add(SubscriptionPurchaseRequested(selectedOffer!)),
        child: isBusy
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2.5),
              )
            : Text(
                l10n.paywallSubscribe,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
      ),
    );
  }

  Widget _buildFooter(AppLocalizations l10n, ColorScheme colors, bool isBusy) {
    final linkStyle = TextStyle(
      fontSize: 12,
      color: colors.onSurfaceAt(0.5),
      decoration: TextDecoration.underline,
      decorationColor: colors.onSurfaceAt(0.3),
    );

    return Column(
      children: [
        // Wrap, not Row: "Kullanım Koşulları" and "Gizlilik Politikası" side
        // by side already overflow the 440pt card, and these two links are
        // the ones App Review taps.
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 24,
          runSpacing: 8,
          children: [
            GestureDetector(
              onTap: () => _openUrl(_kTermsUrl),
              child: Text(l10n.paywallTerms, style: linkStyle),
            ),
            GestureDetector(
              onTap: () => _openUrl(_kPrivacyUrl),
              child: Text(l10n.paywallPrivacy, style: linkStyle),
            ),
          ],
        ),
        const SizedBox(height: 12),
        TextButton.icon(
          onPressed: isBusy
              ? null
              : () =>
                  context.read<AuthBloc>().add(const SignOutRequested()),
          icon: Icon(Icons.logout_rounded, size: 16, color: colors.error),
          label: Text(
            l10n.signOut,
            style: TextStyle(fontSize: 13, color: colors.error),
          ),
        ),
      ],
    );
  }
}

class _GlassCard extends StatelessWidget {
  final Widget child;

  const _GlassCard({required this.child});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: colors.onSurfaceAt(0.05),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: colors.onSurfaceAt(0.08)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.3),
                blurRadius: 30,
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}
