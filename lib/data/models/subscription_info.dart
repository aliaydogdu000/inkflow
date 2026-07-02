import 'package:equatable/equatable.dart';

enum SubscriptionAccess { trial, active, expired }

enum SubscriptionPlan { monthly, yearly }

/// Snapshot of the studio's subscription entitlement, resolved either from
/// RevenueCat (when configured) or from the DB trial columns as fallback.
class SubscriptionInfo extends Equatable {
  final SubscriptionAccess access;
  final DateTime? trialEndsAt;
  final DateTime? expiresAt;

  const SubscriptionInfo({
    required this.access,
    this.trialEndsAt,
    this.expiresAt,
  });

  int get trialDaysLeft {
    if (trialEndsAt == null) return 0;
    final diff = trialEndsAt!.difference(DateTime.now()).inDays;
    return diff < 0 ? 0 : diff + 1;
  }

  @override
  List<Object?> get props => [access, trialEndsAt, expiresAt];
}

/// A purchasable plan shown on the paywall. [priceString] and the underlying
/// store package are null when the store (RevenueCat) is not configured.
class SubscriptionOffer extends Equatable {
  final SubscriptionPlan plan;
  final String? priceString;
  final Object? storePackage; // rc.Package; typed loosely so UI never imports the SDK

  const SubscriptionOffer({
    required this.plan,
    this.priceString,
    this.storePackage,
  });

  @override
  List<Object?> get props => [plan, priceString];
}
