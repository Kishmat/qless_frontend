
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;

class PushNotificationService {
  PushNotificationService._();

  static final PushNotificationService instance =
  PushNotificationService._();

  // Firebase Messaging
  final FirebaseMessaging _messaging =
      FirebaseMessaging.instance;

  // Local Notifications
  final FlutterLocalNotificationsPlugin _localNotifications =
  FlutterLocalNotificationsPlugin();

  // Backend URL
  // Android emulator: 10.0.2.2
  // Physical device: use your computer's LAN IP address.
  static const String baseUrl = 'http://qless.cu.ma';

  static const String channelId = 'qless_notifications';
  static const String channelName = 'Q-Less Notifications';

  String? _apiToken;

  bool _localNotificationsInitialized = false;
  bool _initialized = false;

  StreamSubscription<String>? _tokenRefreshSubscription;
  StreamSubscription<RemoteMessage>? _foregroundSubscription;
  StreamSubscription<RemoteMessage>? _openedAppSubscription;

  // -----------------------------------------
  // INITIALIZE LOCAL NOTIFICATIONS
  // -----------------------------------------

  Future<void> initializeLocalNotifications() async {
    if (_localNotificationsInitialized) return;

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );

    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    const initializationSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _localNotifications.initialize(
      settings: initializationSettings,
      onDidReceiveNotificationResponse: (response) {
        debugPrint(
          'Local notification tapped: ${response.payload}',
        );
      },
    );

    const androidChannel = AndroidNotificationChannel(
      channelId,
      channelName,
      description: 'Queue updates and service notifications',
      importance: Importance.max,
      playSound: true,
    );

    await _localNotifications
        .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(androidChannel);

    _localNotificationsInitialized = true;

    debugPrint('Local notifications initialized.');
  }

  // -----------------------------------------
  // REQUEST NOTIFICATION PERMISSION
  // -----------------------------------------

  Future<bool> requestNotificationPermission() async {
    try {
      // Firebase notification permission.
      final settings = await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );

      final authorized =
          settings.authorizationStatus ==
              AuthorizationStatus.authorized ||
              settings.authorizationStatus ==
                  AuthorizationStatus.provisional;

      if (!authorized) {
        debugPrint('Firebase notification permission denied.');
        return false;
      }

      // Android 13+ local notification permission.
      if (Platform.isAndroid) {
        final androidImplementation =
        _localNotifications
            .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

        final localPermission =
        await androidImplementation
            ?.requestNotificationsPermission();

        if (localPermission == false) {
          debugPrint('Android notification permission denied.');
          return false;
        }
      }

      debugPrint('Notification permission granted.');

      return true;
    } catch (e) {
      debugPrint('Permission request error: $e');
      return false;
    }
  }

  // -----------------------------------------
  // MAIN INITIALIZATION
  // -----------------------------------------

  Future<bool> initialize(String apiToken) async {
    if (apiToken.trim().isEmpty) {
      debugPrint('Authentication token is empty.');
      return false;
    }

    _apiToken = apiToken;

    try {
      // Initialize local notification plugin.
      await initializeLocalNotifications();

      // Request notification permission.
      final permissionGranted =
      await requestNotificationPermission();

      if (!permissionGranted) {
        return false;
      }

      // Enable foreground notification presentation on iOS.
      if (Platform.isIOS) {
        await _messaging.setForegroundNotificationPresentationOptions(
          alert: true,
          badge: true,
          sound: true,
        );
      }

      // Obtain Firebase device token.
      final fcmToken = await _messaging.getToken();

      if (fcmToken == null || fcmToken.isEmpty) {
        debugPrint('Unable to obtain FCM token.');
        return false;
      }

      debugPrint('FCM token obtained successfully.');

      // Register device in PHP backend.
      final registered = await registerDevice(fcmToken);

      if (!registered) {
        debugPrint('Device registration failed.');
        return false;
      }

      // Avoid duplicate subscriptions.
      await _foregroundSubscription?.cancel();
      await _openedAppSubscription?.cancel();
      await _tokenRefreshSubscription?.cancel();

      // Listen for foreground notifications.
      _listenForForegroundMessages();

      // Listen for notification taps.
      _listenForNotificationTaps();

      // Listen for token refresh.
      _listenForTokenRefresh();

      _initialized = true;

      debugPrint('Push notification service initialized.');

      return true;
    } catch (e, stackTrace) {
      debugPrint('Push notification initialization error: $e');
      debugPrintStack(stackTrace: stackTrace);

      return false;
    }
  }

  // -----------------------------------------
  // FOREGROUND MESSAGE LISTENER
  // -----------------------------------------

  void _listenForForegroundMessages() {
    _foregroundSubscription =
        FirebaseMessaging.onMessage.listen(
              (RemoteMessage message) async {
            debugPrint('--------------------------------');
            debugPrint('FOREGROUND FCM MESSAGE RECEIVED');
            debugPrint('Message ID: ${message.messageId}');
            debugPrint('Title: ${message.notification?.title}');
            debugPrint('Body: ${message.notification?.body}');
            debugPrint('Data: ${message.data}');
            debugPrint('--------------------------------');

            await showNotification(message);
          },
          onError: (error) {
            debugPrint('Foreground listener error: $error');
          },
        );
  }

  // -----------------------------------------
  // DISPLAY LOCAL NOTIFICATION
  // -----------------------------------------

  Future<void> showNotification(RemoteMessage message) async {
    if (!_localNotificationsInitialized) {
      await initializeLocalNotifications();
    }

    final title = message.notification?.title ??
        message.data['title']?.toString() ??
        'Q-Less';

    final body = message.notification?.body ??
        message.data['body']?.toString() ??
        'You have a new notification.';

    try {
      await _localNotifications.show(
        id: message.messageId?.hashCode ?? message.hashCode,
        title: title,
        body: body,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            channelName,
            channelDescription:
            'Queue updates and service notifications',
            importance: Importance.max,
            priority: Priority.high,
            playSound: true,
            icon: '@mipmap/ic_launcher',
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        payload: jsonEncode(message.data),
      );

      debugPrint('Local notification displayed.');
    } catch (e) {
      debugPrint('Unable to display local notification: $e');
    }
  }

  // -----------------------------------------
  // HANDLE NOTIFICATION TAPS
  // -----------------------------------------

  void _listenForNotificationTaps() {
    _openedAppSubscription =
        FirebaseMessaging.onMessageOpenedApp.listen(
              (RemoteMessage message) {
            debugPrint('Notification opened from background.');
            debugPrint('Notification data: ${message.data}');

            // Add queue screen navigation here when required.
          },
          onError: (error) {
            debugPrint('Notification tap error: $error');
          },
        );

    _checkInitialMessage();
  }

  // -----------------------------------------
  // CHECK TERMINATED APP NOTIFICATION
  // -----------------------------------------

  Future<void> _checkInitialMessage() async {
    try {
      final message = await _messaging.getInitialMessage();

      if (message != null) {
        debugPrint('App opened from terminated state.');
        debugPrint('Initial message data: ${message.data}');

        // Add queue screen navigation here when required.
      }
    } catch (e) {
      debugPrint('Initial message error: $e');
    }
  }

  // -----------------------------------------
  // FCM TOKEN REFRESH LISTENER
  // -----------------------------------------

  void _listenForTokenRefresh() {
    _tokenRefreshSubscription =
        _messaging.onTokenRefresh.listen(
              (newToken) async {
            debugPrint('FCM device token refreshed.');

            if (_apiToken != null && _apiToken!.isNotEmpty) {
              await registerDevice(newToken);
            }
          },
          onError: (error) {
            debugPrint('Token refresh error: $error');
          },
        );
  }

  // -----------------------------------------
  // REGISTER DEVICE IN PHP / MYSQL
  // -----------------------------------------

  Future<bool> registerDevice(String fcmToken) async {
    if (_apiToken == null || _apiToken!.isEmpty) {
      debugPrint('Authentication token is missing.');
      return false;
    }

    try {
      final response = await http.post(
        Uri.parse(
          '$baseUrl/api/device.php?action=register_token',
        ),
        headers: {
          'Content-Type': 'application/json',
          'X-Authorization': 'Bearer $_apiToken',
        },
        body: jsonEncode({
          'fcm_token': fcmToken,
          'device_type': Platform.isIOS ? 'ios' : 'android',
        }),
      ).timeout(
        const Duration(seconds: 20),
      );

      debugPrint(
        'Device API status: ${response.statusCode}',
      );

      final dynamic decoded = jsonDecode(response.body);

      if (decoded is! Map<String, dynamic>) {
        debugPrint('Invalid device API response.');
        return false;
      }

      if (response.statusCode == 200 &&
          decoded['success'] == true) {
        debugPrint('Device token registered successfully.');
        return true;
      }

      debugPrint(
        'Device registration failed: ${decoded['message']}',
      );

      return false;
    } catch (e) {
      debugPrint('Device registration error: $e');
      return false;
    }
  }

  // -----------------------------------------
  // LOGOUT / CLEAR SESSION
  // -----------------------------------------

  Future<void> clearSession() async {
    _apiToken = null;
    _initialized = false;

    await _tokenRefreshSubscription?.cancel();
    await _foregroundSubscription?.cancel();
    await _openedAppSubscription?.cancel();

    _tokenRefreshSubscription = null;
    _foregroundSubscription = null;
    _openedAppSubscription = null;

    debugPrint('Push notification session cleared.');
  }

  // -----------------------------------------
  // CHECK INITIALIZATION STATUS
  // -----------------------------------------

  bool get isInitialized => _initialized;
}
