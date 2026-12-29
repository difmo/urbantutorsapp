import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

/// Provides this device's Firebase Cloud Messaging token.
///
/// Needs `android/app/google-services.json` and
/// `ios/Runner/GoogleService-Info.plist` from the Firebase console. Without
/// them, or if Firebase is unreachable, [getToken] returns null so that login
/// never depends on push notifications.
class PushTokenService {
  static const _timeout = Duration(seconds: 5);

  static Future<String?> getToken() async {
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp().timeout(_timeout);
      }
      final token =
          await FirebaseMessaging.instance.getToken().timeout(_timeout);
      return (token == null || token.isEmpty) ? null : token;
    } catch (e) {
      debugPrint('Push token unavailable: $e');
      return null;
    }
  }

  /// Asks for notification permission (iOS and Android 13+).
  static Future<void> requestPermission() async {
    try {
      if (Firebase.apps.isEmpty) return;
      await FirebaseMessaging.instance.requestPermission();
    } catch (e) {
      debugPrint('Notification permission request failed: $e');
    }
  }
}
