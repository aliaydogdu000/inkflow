import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';

/// RevenueCat configuration.
///
/// API keys are injected at build time so they never live in source control:
/// ```
/// flutter run --dart-define=REVENUECAT_APPLE_KEY=appl_xxx \
///             --dart-define=REVENUECAT_GOOGLE_KEY=goog_xxx
/// ```
/// When no key is provided for the current platform, the app falls back to
/// the DB-driven trial status on `studios` (see SubscriptionRepository), so
/// development builds keep working without a store account.
abstract final class RevenueCatConfig {
  static const String _appleKey = String.fromEnvironment('REVENUECAT_APPLE_KEY');
  static const String _googleKey = String.fromEnvironment('REVENUECAT_GOOGLE_KEY');

  /// Entitlement identifier configured in the RevenueCat dashboard.
  static const String entitlementId = 'pro';

  static String get apiKey {
    if (kIsWeb) return '';
    if (Platform.isIOS || Platform.isMacOS) return _appleKey;
    if (Platform.isAndroid) return _googleKey;
    return '';
  }

  static bool get isConfigured => apiKey.isNotEmpty;
}
