import 'dart:io';

import 'package:firebase_messaging/firebase_messaging.dart';

import '../../data/repositories/device_token_repository.dart';

/// Registers this device for push notifications and keeps the server-side
/// token in sync. Every step is wrapped so a missing/misconfigured Firebase
/// project (before the user finishes the console setup) never crashes the
/// app — it just means push silently doesn't work yet.
class PushNotificationService {
  final DeviceTokenRepository _repository;

  PushNotificationService({required DeviceTokenRepository repository})
      : _repository = repository;

  Future<void> initialize() async {
    try {
      final messaging = FirebaseMessaging.instance;
      final settings = await messaging.requestPermission();
      if (settings.authorizationStatus == AuthorizationStatus.denied) return;

      // Without this, iOS delivers foreground messages silently — the studio
      // owner would never see an incoming booking request while the app is
      // open, which is the main way they use it.
      await messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      final token = await messaging.getToken();
      if (token != null) {
        await _repository.upsertToken(token: token, platform: _platform);
      }

      messaging.onTokenRefresh.listen((newToken) {
        _repository.upsertToken(token: newToken, platform: _platform);
      });
    } catch (e) {
      // Firebase not configured yet, or permission/network failure — push
      // registration is best-effort and must never block app usage.
    }
  }

  String get _platform => Platform.isIOS ? 'ios' : 'android';
}
