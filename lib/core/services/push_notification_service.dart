import 'dart:io';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../data/repositories/device_token_repository.dart';

/// Registers this device for push notifications and keeps the server-side
/// token in sync. Every step is wrapped so a missing/misconfigured Firebase
/// project (before the user finishes the console setup) never crashes the
/// app — it just means push silently doesn't work yet.
class PushNotificationService {
  final DeviceTokenRepository _repository;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  /// Must match `com.google.firebase.messaging.default_notification_channel_id`
  /// in the Android manifest, so foreground and background notifications land
  /// on the same high-importance channel.
  static const String _androidChannelId = 'inkflow_high_importance';

  /// Stream listeners are attached once per app run. [initialize] is called on
  /// every sign-in, and without this guard a sign-out/sign-in cycle would stack
  /// a second listener and show every notification twice.
  bool _listenersAttached = false;

  String _channelName = '';
  String _channelDescription = '';

  PushNotificationService({required DeviceTokenRepository repository})
      : _repository = repository;

  /// [channelName] and [channelDescription] are what the user sees in the
  /// Android system notification settings, so they are passed in localized
  /// rather than hardcoded here.
  Future<void> initialize({
    required String channelName,
    required String channelDescription,
  }) async {
    try {
      _channelName = channelName;
      _channelDescription = channelDescription;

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

      // Android has no equivalent switch: a foreground message is handed to
      // the app and never reaches the system tray on its own, so it has to be
      // drawn as a local notification instead.
      if (Platform.isAndroid) {
        await _setUpAndroidChannel();
        if (!_listenersAttached) {
          FirebaseMessaging.onMessage.listen(_showAndroidNotification);
        }
      }

      final token = await messaging.getToken();
      if (token != null) {
        await _repository.upsertToken(token: token, platform: _platform);
      }

      if (!_listenersAttached) {
        messaging.onTokenRefresh.listen((newToken) {
          _repository.upsertToken(token: newToken, platform: _platform);
        });
        _listenersAttached = true;
      }
    } catch (e) {
      // Firebase not configured yet, or permission/network failure — push
      // registration is best-effort and must never block app usage.
    }
  }

  /// Android 8+ drops notifications that reference an unknown channel, so the
  /// channel has to exist before the first one is shown.
  Future<void> _setUpAndroidChannel() async {
    await _localNotifications.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    await _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(
          AndroidNotificationChannel(
            _androidChannelId,
            _channelName,
            description: _channelDescription,
            importance: Importance.high,
          ),
        );
  }

  Future<void> _showAndroidNotification(RemoteMessage message) async {
    final notification = message.notification;
    if (notification == null) return;
    await _localNotifications.show(
      id: notification.hashCode,
      title: notification.title,
      body: notification.body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _androidChannelId,
          _channelName,
          channelDescription: _channelDescription,
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
      ),
    );
  }

  /// Removes this device's registration. Must run **before** signing out:
  /// the row is protected by RLS on `user_id = auth.uid()`, so once the
  /// session is gone the delete would silently affect nothing and the device
  /// would keep receiving the studio's notifications.
  Future<void> unregisterDevice() async {
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null) {
        await _repository.deleteToken(token: token);
      }
    } catch (e) {
      // Best-effort, exactly like registration — never block signing out.
    }
  }

  String get _platform => Platform.isIOS ? 'ios' : 'android';
}
