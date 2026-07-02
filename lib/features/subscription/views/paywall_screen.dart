import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../data/models/subscription_info.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../bloc/subscription_bloc.dart';

const _kBackground = Color(0xFF0D0D0D);
const _kPrimary = Color(0xFFBB86FC);
const _kSecondary = Color(0xFF03DAC6);
const _kError = Color(0xFFCF6679);

// TODO: replace with the real hosted legal documents before store submission.
const _kTermsUrl = 'https://inkflow.app/terms';
const _kPrivacyUrl = 'https://inkflow.app/privacy';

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

    return Scaffold(
      backgroundColor: _kBackground,
      body: BlocConsumer<SubscriptionBloc, SubscriptionState>(
        listener: (context, state) {
          if (state is SubscriptionExpired && state.error != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(_errorText(l10n, state.error!)),
                backgroundColor: _kError.withValues(alpha: 0.9),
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
                        _buildHeader(l10n),
                        const SizedBox(height: 24),
                        _buildFeatureList(l10n),
                        const SizedBox(height: 24),
                        _buildPlanSelector(l10n, expired),
                        const SizedBox(height: 24),
                        _buildSubscribeButton(l10n, expired, isBusy),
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
                              color: Colors.white.withValues(alpha: 0.7),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        _buildFooter(l10n, isBusy),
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

  Widget _buildHeader(AppLocalizations l10n) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _kPrimary.withValues(alpha: 0.1),
            boxShadow: [
              BoxShadow(
                color: _kPrimary.withValues(alpha: 0.4),
                blurRadius: 24,
              ),
            ],
          ),
          child: const Icon(Icons.workspace_premium_rounded,
              size: 48, color: _kPrimary),
        ),
        const SizedBox(height: 16),
        Text(
          l10n.paywallTitle,
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: Colors.white,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          l10n.paywallHeadline,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 15,
            color: Colors.white.withValues(alpha: 0.7),
          ),
        ),
      ],
    );
  }

  Widget _buildFeatureList(AppLocalizations l10n) {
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
                const Icon(Icons.check_circle_rounded,
                    size: 20, color: _kSecondary),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    feature,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildPlanSelector(AppLocalizations l10n, SubscriptionExpired state) {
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
                  ? _kPrimary.withValues(alpha: 0.15)
                  : Colors.white.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: selected
                    ? _kPrimary
                    : Colors.white.withValues(alpha: 0.08),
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
                      color: _kSecondary.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      badge,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: _kSecondary,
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
                        ? Colors.white
                        : Colors.white.withValues(alpha: 0.8),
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
                        ? _kPrimary
                        : Colors.white.withValues(alpha: 0.6),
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
            color: _kPrimary.withValues(alpha: 0.3),
            blurRadius: 16,
          ),
        ],
      ),
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: _kPrimary,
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

  Widget _buildFooter(AppLocalizations l10n, bool isBusy) {
    final linkStyle = TextStyle(
      fontSize: 12,
      color: Colors.white.withValues(alpha: 0.5),
      decoration: TextDecoration.underline,
      decorationColor: Colors.white.withValues(alpha: 0.3),
    );

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            GestureDetector(
              onTap: () => _openUrl(_kTermsUrl),
              child: Text(l10n.paywallTerms, style: linkStyle),
            ),
            const SizedBox(width: 24),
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
          icon: const Icon(Icons.logout_rounded, size: 16, color: _kError),
          label: Text(
            l10n.signOut,
            style: const TextStyle(fontSize: 13, color: _kError),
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
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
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
