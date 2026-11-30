import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../firebase_options.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
}

class PushNotificationService {
  PushNotificationService._();

  static final instance = PushNotificationService._();
  final _messaging = FirebaseMessaging.instance;
  final _localNotifications = FlutterLocalNotificationsPlugin();
  StreamSubscription<RemoteMessage>? _foregroundSubscription;
  StreamSubscription<RemoteMessage>? _openedSubscription;
  StreamSubscription<String>? _tokenSubscription;
  void Function(String userId, String taskId)? _onTaskNotificationTap;

  Future<void> initializeForUser(String userId) async {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      return;
    }
    final preferences = await SharedPreferences.getInstance();
    if (!(preferences.getBool('notificationsEnabled') ?? true)) return;

    await _localNotifications.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
        iOS: DarwinInitializationSettings(),
      ),
      onDidReceiveNotificationResponse: (response) {
        final parts = response.payload?.split(':') ?? const <String>[];
        if (parts.length == 3 && parts.first == 'taskflow') {
          _onTaskNotificationTap?.call(parts[1], parts[2]);
        }
      },
    );
    await _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(
          const AndroidNotificationChannel(
            'task_updates',
            'Task updates',
            description: 'Updates about your TaskFlow tasks',
            importance: Importance.high,
          ),
        );

    final permission = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    if (permission.authorizationStatus == AuthorizationStatus.denied) return;

    await _messaging.setForegroundNotificationPresentationOptions(
      alert: false,
      badge: true,
      sound: false,
    );

    final token = await _messaging.getToken();
    if (token != null) await _saveToken(userId, token);

    await _foregroundSubscription?.cancel();
    _foregroundSubscription = FirebaseMessaging.onMessage.listen(
      _showForegroundMessage,
    );
    await _openedSubscription?.cancel();
    _openedSubscription = FirebaseMessaging.onMessageOpenedApp.listen(
      _handleTap,
    );
    await _tokenSubscription?.cancel();
    _tokenSubscription = _messaging.onTokenRefresh.listen(
      (token) => _saveToken(userId, token),
    );

    final initialMessage = await _messaging.getInitialMessage();
    if (initialMessage != null) _handleTap(initialMessage);
  }

  void setTapHandler(void Function(String userId, String taskId) handler) {
    _onTaskNotificationTap = handler;
  }

  Future<void> disableForUser(String userId) async {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      return;
    }
    final token = await _messaging.getToken();
    if (token != null) {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('devices')
          .doc(token)
          .delete();
    }
    await _messaging.deleteToken();
    await _foregroundSubscription?.cancel();
    await _openedSubscription?.cancel();
    await _tokenSubscription?.cancel();
  }

  Future<void> _saveToken(String userId, String token) => FirebaseFirestore
      .instance
      .collection('users')
      .doc(userId)
      .collection('devices')
      .doc(token)
      .set({'updatedAt': FieldValue.serverTimestamp()});

  Future<void> _showForegroundMessage(RemoteMessage message) async {
    final title = message.notification?.title;
    final body = message.notification?.body;
    if (title == null && body == null) return;
    final data = message.data;
    final payload = data['userId'] != null && data['taskId'] != null
        ? 'taskflow:${data['userId']}:${data['taskId']}'
        : null;
    await _localNotifications.show(
      id: message.hashCode & 0x7fffffff,
      title: title ?? 'TaskFlow',
      body: body ?? '',
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'task_updates',
          'Task updates',
          channelDescription: 'Updates about your TaskFlow tasks',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      payload: payload,
    );
  }

  void _handleTap(RemoteMessage message) {
    final userId = message.data['userId'];
    final taskId = message.data['taskId'];
    if (userId != null && taskId != null) {
      _onTaskNotificationTap?.call(userId, taskId);
    }
  }

  Future<void> dispose() async {
    await _foregroundSubscription?.cancel();
    await _openedSubscription?.cancel();
    await _tokenSubscription?.cancel();
    _onTaskNotificationTap = null;
  }
}
