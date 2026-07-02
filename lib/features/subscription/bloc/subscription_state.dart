import 'package:equatable/equatable.dart';

import '../../../data/models/subscription_info.dart';

enum SubscriptionErrorCode {
  checkFailed,
  storeNotConfigured,
  purchaseFailed,
  restoreFailed,
  restoreNothingToRestore,
}

abstract class SubscriptionState extends Equatable {
  const SubscriptionState();

  @override
  List<Object?> get props => [];
}

/// Entitlement not resolved yet — gate shows the splash screen.
class SubscriptionUnknown extends SubscriptionState {
  const SubscriptionUnknown();
}

/// Trial period is running — full app access.
class SubscriptionTrial extends SubscriptionState {
  final SubscriptionInfo info;

  const SubscriptionTrial(this.info);

  @override
  List<Object?> get props => [info];
}

/// Paid subscription is active — full app access.
class SubscriptionActive extends SubscriptionState {
  final SubscriptionInfo info;

  const SubscriptionActive(this.info);

  @override
  List<Object?> get props => [info];
}

/// No access — gate locks the app to the PaywallScreen.
class SubscriptionExpired extends SubscriptionState {
  final List<SubscriptionOffer> offers;
  final bool isPurchasing;
  final SubscriptionErrorCode? error;

  const SubscriptionExpired({
    this.offers = const [],
    this.isPurchasing = false,
    this.error,
  });

  SubscriptionExpired copyWith({
    List<SubscriptionOffer>? offers,
    bool? isPurchasing,
    SubscriptionErrorCode? error,
  }) {
    return SubscriptionExpired(
      offers: offers ?? this.offers,
      isPurchasing: isPurchasing ?? this.isPurchasing,
      error: error,
    );
  }

  @override
  List<Object?> get props => [offers, isPurchasing, error];
}

/// Entitlement could not be resolved (e.g. network) — gate shows retry.
class SubscriptionCheckFailed extends SubscriptionState {
  const SubscriptionCheckFailed();
}
