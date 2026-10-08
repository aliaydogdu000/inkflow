import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/status_pill.dart';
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
                  child: Card(
                    child: Padding(
                    padding: const EdgeInsets.all(24),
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
                          child: Text(l10n.paywallRestore),
                        ),
                        const SizedBox(height: 8),
                        _buildFooter(l10n, colors, isBusy),
                      ],
                    ),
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
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: colors.primary,
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          child: Icon(Icons.workspace_premium_rounded,
              size: 32, color: colors.onPrimary),
        ),
        const SizedBox(height: 16),
        Text(
          l10n.paywallTitle,
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 8),
        Text(
          l10n.paywallHeadline,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.of(context).muted),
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
                Icon(Icons.check_rounded,
                    size: 20, color: colors.onSurface),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    feature,
                    style: Theme.of(context).textTheme.bodyMedium,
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
              color: selected ? AppColors.of(context).card : AppColors.of(context).tile,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(
                color: selected ? colors.onSurface : AppColors.of(context).line,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Column(
              children: [
                if (badge != null) ...[
                  StatusPill(label: badge, color: AppColors.of(context).success),
                  const SizedBox(height: 8),
                ],
                Text(
                  label,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 4),
                Text(
                  offer?.priceString ?? l10n.paywallPriceAtCheckout,
                  textAlign: TextAlign.center,
                  style: offer?.priceString != null
                      ? Theme.of(context).textTheme.titleMedium
                      : Theme.of(context).textTheme.bodySmall,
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

    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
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
            : Text(l10n.paywallSubscribe),
      ),
    );
  }

  Widget _buildFooter(AppLocalizations l10n, ColorScheme colors, bool isBusy) {
    final linkStyle = Theme.of(context).textTheme.bodySmall?.copyWith(
          decoration: TextDecoration.underline,
          decorationColor: AppColors.of(context).faint,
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
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: colors.error),
          ),
        ),
      ],
    );
  }
}
