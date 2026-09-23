import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/widgets.dart';

import '../config/app_config.dart';

/// Thin wrapper over Firebase Analytics.
///
/// The point of this during the tester phase is one question: which features
/// do studios actually open and finish? Screen views answer the first half
/// automatically via [observer]; the handful of explicit events below answer
/// the second.
///
/// Disabled in dev builds for the same reason crash reporting is — developer
/// traffic would drown out the signal from a handful of real studios.
///
/// Every call is wrapped: analytics must never be the reason a user-facing
/// action fails.
class AnalyticsService {
  AnalyticsService({FirebaseAnalytics? analytics})
      : _analytics = analytics ?? FirebaseAnalytics.instance;

  final FirebaseAnalytics _analytics;

  /// Attach to MaterialApp's navigatorObservers for automatic screen views.
  NavigatorObserver get observer =>
      FirebaseAnalyticsObserver(analytics: _analytics);

  Future<void> setEnabled() async {
    try {
      await _analytics.setAnalyticsCollectionEnabled(AppConfig.isProd);
    } catch (_) {}
  }

  Future<void> _log(String name, [Map<String, Object>? params]) async {
    if (!AppConfig.isProd) return;
    try {
      await _analytics.logEvent(name: name, parameters: params);
    } catch (_) {}
  }

  // Tamamlanan eylemler. İsimler Firebase'in sınırlarına uyuyor:
  // 40 karaktere kadar, harf/rakam/alt çizgi.
  Future<void> appointmentCreated({required bool hasPrice}) =>
      _log('appointment_created', {'has_price': hasPrice ? 1 : 0});

  Future<void> customerCreated() => _log('customer_created');

  Future<void> paymentRecorded({required String type}) =>
      _log('payment_recorded', {'payment_type': type});

  Future<void> expenseRecorded({required String category}) =>
      _log('expense_recorded', {'category': category});

  Future<void> consentFormSigned({required String formType}) =>
      _log('consent_form_signed', {'form_type': formType});

  Future<void> bookingRequestApproved() => _log('booking_request_approved');
}
