import 'package:flutter/services.dart';
import 'package:purchases_flutter/purchases_flutter.dart' as rc;

import '../../core/config/revenue_cat_config.dart';
import '../models/studio_model.dart';
import '../models/subscription_info.dart';

/// Thrown when a purchase is attempted while RevenueCat is not configured
/// (no --dart-define API key for this platform).
class StoreNotConfiguredException implements Exception {}

/// Thrown when the user dismisses the native purchase sheet.
class PurchaseCancelledException implements Exception {}

class SubscriptionRepository {
  bool _rcInitialized = false;

  /// Configure the RevenueCat SDK once, keyed to the studio
  /// (subscriptions are per-studio, not per-user).
  Future<void> init(String studioId) async {
    if (!RevenueCatConfig.isConfigured || _rcInitialized) return;
    final configuration = rc.PurchasesConfiguration(RevenueCatConfig.apiKey)
      ..appUserID = studioId;
    await rc.Purchases.configure(configuration);
    _rcInitialized = true;
  }

  /// Resolve the current entitlement.
  /// Store entitlement wins; otherwise fall back to the DB trial columns.
  Future<SubscriptionInfo> fetchStatus(StudioModel studio) async {
    await init(studio.id);

    if (_rcInitialized) {
      try {
        final customerInfo = await rc.Purchases.getCustomerInfo();
        final entitlement =
            customerInfo.entitlements.active[RevenueCatConfig.entitlementId];
        if (entitlement != null) {
          return SubscriptionInfo(
            access: SubscriptionAccess.active,
            expiresAt: entitlement.expirationDate != null
                ? DateTime.tryParse(entitlement.expirationDate!)?.toLocal()
                : null,
          );
        }
      } on PlatformException {
        // Store unreachable — fall through to the DB status below.
      }
    }

    return _statusFromDb(studio);
  }

  SubscriptionInfo _statusFromDb(StudioModel studio) {
    final now = DateTime.now();

    if (studio.subscriptionStatus == 'active' &&
        (studio.subscriptionExpiresAt == null ||
            studio.subscriptionExpiresAt!.isAfter(now))) {
      return SubscriptionInfo(
        access: SubscriptionAccess.active,
        expiresAt: studio.subscriptionExpiresAt,
      );
    }

    if (studio.subscriptionStatus == 'trial' &&
        studio.trialEndsAt != null &&
        studio.trialEndsAt!.isAfter(now)) {
      return SubscriptionInfo(
        access: SubscriptionAccess.trial,
        trialEndsAt: studio.trialEndsAt,
      );
    }

    return const SubscriptionInfo(access: SubscriptionAccess.expired);
  }

  /// Fetch purchasable plans. Without a store configuration, returns
  /// placeholder offers so the paywall can still render.
  Future<List<SubscriptionOffer>> fetchOffers() async {
    if (!_rcInitialized) {
      return const [
        SubscriptionOffer(plan: SubscriptionPlan.monthly),
        SubscriptionOffer(plan: SubscriptionPlan.yearly),
      ];
    }

    final offerings = await rc.Purchases.getOfferings();
    final current = offerings.current;
    final offers = <SubscriptionOffer>[];
    if (current != null) {
      for (final package in current.availablePackages) {
        final plan = switch (package.packageType) {
          rc.PackageType.monthly => SubscriptionPlan.monthly,
          rc.PackageType.annual => SubscriptionPlan.yearly,
          _ => null,
        };
        if (plan != null) {
          offers.add(SubscriptionOffer(
            plan: plan,
            priceString: package.storeProduct.priceString,
            storePackage: package,
          ));
        }
      }
    }
    return offers;
  }

  /// Purchase an offer. Returns true when the entitlement became active.
  Future<bool> purchase(SubscriptionOffer offer) async {
    final package = offer.storePackage;
    if (!_rcInitialized || package is! rc.Package) {
      throw StoreNotConfiguredException();
    }
    try {
      final result =
          await rc.Purchases.purchase(rc.PurchaseParams.package(package));
      return result.customerInfo.entitlements
          .active[RevenueCatConfig.entitlementId] !=
          null;
    } on PlatformException catch (e) {
      if (rc.PurchasesErrorHelper.getErrorCode(e) ==
          rc.PurchasesErrorCode.purchaseCancelledError) {
        throw PurchaseCancelledException();
      }
      rethrow;
    }
  }

  /// Restore previous purchases. Returns true when the entitlement is active.
  Future<bool> restore() async {
    if (!_rcInitialized) throw StoreNotConfiguredException();
    final customerInfo = await rc.Purchases.restorePurchases();
    return customerInfo.entitlements.active[RevenueCatConfig.entitlementId] !=
        null;
  }
}
