import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import 'app_logger.dart';

/// Top-level FCM background message handler registered on startup.
@pragma('vm:entry-point')
Future<void> vabcFirebaseBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
  } catch (error, stack) {
    AppLogger.capture(
      error,
      stack,
      tag: 'FirebasePushMessaging.backgroundHandler',
    );
  }
}

typedef ForegroundPushCallback = void Function({
  required String title,
  required String body,
  String? payload,
  bool isUrgent,
});

/// Abstract push messaging client interface for testability.
abstract class PushMessagingClient {
  Future<String?> initializeAndGetToken({
    required void Function(String token) onTokenRefresh,
    required ForegroundPushCallback onForegroundMessage,
    void Function(String? payload)? onNotificationTap,
  });

  Future<void> dispose();
}

/// Concrete Firebase Cloud Messaging service that degrades gracefully when
/// `google-services.json` or `GoogleService-Info.plist` is absent.
class FirebasePushMessagingService implements PushMessagingClient {
  StreamSubscription<String>? _tokenSub;
  StreamSubscription<RemoteMessage>? _messageSub;
  StreamSubscription<RemoteMessage>? _openedAppSub;

  bool get _isSupportedMobilePlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  Future<String?> initializeAndGetToken({
    required void Function(String token) onTokenRefresh,
    required ForegroundPushCallback onForegroundMessage,
    void Function(String? payload)? onNotificationTap,
  }) async {
    if (!_isSupportedMobilePlatform) return null;

    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
    } catch (error, stack) {
      AppLogger.capture(error, stack, tag: 'FirebasePushMessaging.initializeApp');
      return null;
    }

    try {
      FirebaseMessaging.onBackgroundMessage(vabcFirebaseBackgroundHandler);

      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      await _tokenSub?.cancel();
      _tokenSub = messaging.onTokenRefresh.listen(onTokenRefresh);

      await _messageSub?.cancel();
      _messageSub = FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        final title = message.notification?.title ??
            message.data['title']?.toString() ??
            'Victorio ABC Reminder';
        final body = message.notification?.body ??
            message.data['body']?.toString() ??
            '';
        final payload = message.data['payload']?.toString();
        final urgentRaw = message.data['is_urgent']?.toString().toLowerCase();
        final isUrgent = urgentRaw == 'true' || urgentRaw == '1';
        onForegroundMessage(
          title: title,
          body: body,
          payload: payload,
          isUrgent: isUrgent,
        );
      });

      await _openedAppSub?.cancel();
      _openedAppSub =
          FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        onNotificationTap?.call(message.data['payload']?.toString());
      });

      final initialMessage = await messaging.getInitialMessage();
      if (initialMessage != null) {
        onNotificationTap?.call(initialMessage.data['payload']?.toString());
      }

      return await messaging.getToken();
    } catch (error, stack) {
      AppLogger.capture(error, stack, tag: 'FirebasePushMessaging.getToken');
      return null;
    }
  }

  @override
  Future<void> dispose() async {
    await _tokenSub?.cancel();
    _tokenSub = null;
    await _messageSub?.cancel();
    _messageSub = null;
    await _openedAppSub?.cancel();
    _openedAppSub = null;
  }
}
