import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../../../firebase_options.dart';

/// Background/terminated push handler (must be top-level).
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  debugPrint('Background push: ${message.messageId}');
}

/// Push notifications client (FCM + local notifications):
/// - requests permission, saves the device token to users/{uid}
///   (fcmToken + fcmTokens array) and keeps it fresh on rotation
/// - foreground pushes show as local notifications
/// - tapping a push routes via data['route'] (e.g. /notifications)
///
/// SENDING pushes needs a server: Cloud Functions (Blaze plan) or any
/// backend with the FCM server key, triggered by the notification
/// documents the app already writes to users/{uid}/notifications.
/// See PLAY_STORE.md / README for the exact sender options.
class PushNotificationService {
  PushNotificationService._();
  static final instance = PushNotificationService._();

  final _local = FlutterLocalNotificationsPlugin();
  GlobalKey<NavigatorState>? _navigatorKey;
  bool _initialized = false;

  Future<void> initialize(GlobalKey<NavigatorState> navigatorKey) async {
    if (_initialized) return;
    _initialized = true;
    _navigatorKey = navigatorKey;
    try {
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(alert: true, badge: true, sound: true);

      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const initSettings = InitializationSettings(
        android: androidInit,
        iOS: DarwinInitializationSettings(),
      );
      await _local.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: (response) =>
            _openRoute(response.payload),
      );

      FirebaseMessaging.onMessage.listen(_showForeground);
      FirebaseMessaging.onMessageOpenedApp.listen(
        (message) => _openRoute(message.data['route'] as String?),
      );
      final initial = await messaging.getInitialMessage();
      if (initial != null) {
        _openRoute(initial.data['route'] as String?);
      }
    } catch (e) {
      // Push is best-effort; in-app notifications still work.
      debugPrint('Push init skipped: $e');
    }
  }

  void _openRoute(String? route) {
    if (route == null || route.isEmpty) return;
    final path = route.startsWith('/') ? route : '/$route';
    _navigatorKey?.currentState?.pushNamed(path);
  }

  Future<void> _showForeground(RemoteMessage message) async {
    final notification = message.notification;
    if (notification == null) return;
    await _local.show(
      id: notification.hashCode,
      title: notification.title,
      body: notification.body,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'talaash_default',
          'Talaash notifications',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      payload: message.data['route'] as String?,
    );
  }

  /// Saves this device's FCM token on the user profile.
  Future<void> saveTokenForUser(String uid) async {
    try {
      final messaging = FirebaseMessaging.instance;
      // Web needs a VAPID key from Firebase Console (Cloud Messaging
      // -> Web Push certificates), passed at build time:
      // --dart-define=FCM_VAPID_KEY=...
      const vapidKey = String.fromEnvironment('FCM_VAPID_KEY');
      final token = await messaging.getToken(
        vapidKey: kIsWeb && vapidKey.isNotEmpty ? vapidKey : null,
      );
      if (token != null) await _writeToken(uid, token);
      messaging.onTokenRefresh.listen((token) => _writeToken(uid, token));
    } catch (e) {
      debugPrint('FCM token skipped: $e');
    }
  }

  Future<void> _writeToken(String uid, String token) =>
      FirebaseFirestore.instance.collection('users').doc(uid).set({
        'fcmToken': token,
        'fcmTokens': FieldValue.arrayUnion([token]),
        'fcmUpdatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
}
