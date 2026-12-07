
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import 'firebase_options.dart';

import 'screens/auth/login_screen.dart';
import 'screens/customer/customer_shell.dart';
import 'screens/business/business_shell.dart';
import 'screens/business/business_application_status_screen.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'services/auth_session_service.dart';
import 'services/token_storage.dart';
import 'services/push_notification_service.dart';

import 'theme/app_theme.dart';

// -----------------------------------------
// FIREBASE BACKGROUND MESSAGE HANDLER
// -----------------------------------------


@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(
    RemoteMessage message) async {

  // Initialize Firebase in the background isolate.
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  debugPrint('--------------------------------');
  debugPrint('BACKGROUND FCM MESSAGE RECEIVED');
  debugPrint('Message ID: ${message.messageId}');
  debugPrint('Title: ${message.notification?.title}');
  debugPrint('Body: ${message.notification?.body}');
  debugPrint('Data: ${message.data}');
  debugPrint('--------------------------------');

  // Notification payloads are displayed automatically
  // by Android/iOS when the app is in the background.
  //
  // Only create a local notification for data-only messages
  // to avoid displaying duplicate notifications.
  if (message.notification == null) {

    final FlutterLocalNotificationsPlugin localNotifications =
    FlutterLocalNotificationsPlugin();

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

    await localNotifications.initialize(
      settings: initializationSettings,
    );

    const androidChannel = AndroidNotificationChannel(
      'qless_notifications',
      'Q-Less Notifications',
      description: 'Queue updates and service notifications',
      importance: Importance.max,
      playSound: true,
    );

    await localNotifications
        .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(androidChannel);

    final title = message.data['title'] ?? 'Q-Less';

    final body = message.data['body'] ??
        'You have a new notification.';

    await localNotifications.show(
      id: message.messageId?.hashCode ?? message.hashCode,
      title: title,
      body: body,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'qless_notifications',
          'Q-Less Notifications',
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
    );

    debugPrint('Background local notification displayed.');
  }
}


// -----------------------------------------
// MAIN
// -----------------------------------------

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  FirebaseMessaging.onBackgroundMessage(
    firebaseMessagingBackgroundHandler,
  );

  runApp(const QLessApp());
}

// -----------------------------------------
// Q-LESS APPLICATION
// -----------------------------------------

class QLessApp extends StatelessWidget {
  const QLessApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Q-Less',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const StartupGate(),
    );
  }
}

// -----------------------------------------
// STARTUP GATE
// -----------------------------------------

class StartupGate extends StatefulWidget {
  const StartupGate({super.key});

  @override
  State<StartupGate> createState() => _StartupGateState();
}

class _StartupGateState extends State<StartupGate> {
  bool _isChecking = true;

  String? _errorMessage;
  String? _restoredRole;

  String? _businessApprovalStatus;
  String? _businessRejectionReason;

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  // -----------------------------------------
  // RESTORE SAVED LOGIN SESSION
  // -----------------------------------------

  Future<void> _restoreSession() async {
    if (!mounted) return;

    setState(() {
      _isChecking = true;
      _errorMessage = null;
      _restoredRole = null;
      _businessApprovalStatus = null;
      _businessRejectionReason = null;
    });

    try {
      final role = await AuthSessionService.restoreSession();

      // Initialize push notifications for logged-in users.
      if (role == 'customer'){
        final savedToken = await TokenStorage.getToken();

        if (savedToken != null && savedToken.trim().isNotEmpty) {
          final initialized =
          await PushNotificationService.instance.initialize(
            savedToken,
          );

          debugPrint(
            'Push notification initialization: $initialized',
          );
        }
      }

      String? approvalStatus;
      String? rejectionReason;

      // Retrieve business application status.
      if (role == 'business') {
        final businessData =
        await AuthSessionService.getBusinessApplicationStatus();

        approvalStatus = businessData['approval_status']
            ?.toString()
            .toLowerCase();

        rejectionReason =
            businessData['rejection_reason']?.toString();
      }

      if (!mounted) return;

      setState(() {
        _restoredRole = role;
        _businessApprovalStatus = approvalStatus;
        _businessRejectionReason = rejectionReason;
        _isChecking = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage =
            e.toString().replaceFirst('Exception: ', '');
        _isChecking = false;
      });
    }
  }

  // -----------------------------------------
  // BUILD STARTUP SCREEN
  // -----------------------------------------

  @override
  Widget build(BuildContext context) {
    if (_isChecking) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    // Session restoration error.
    if (_errorMessage != null) {
      return Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.cloud_off_outlined,
                    size: 54,
                    color: AppTheme.primary,
                  ),

                  const SizedBox(height: 18),

                  const Text(
                    'Unable to restore your session',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textPrimary,
                    ),
                  ),

                  const SizedBox(height: 10),

                  Text(
                    _errorMessage!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                    ),
                  ),

                  const SizedBox(height: 22),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _restoreSession,
                      child: const Text('Try Again'),
                    ),
                  ),

                  const SizedBox(height: 8),

                  TextButton(
                    onPressed: () {
                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute(
                          builder: (_) => const LoginScreen(),
                        ),
                      );
                    },
                    child: const Text('Go to Login'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    // Customer dashboard.
    if (_restoredRole == 'customer') {
      return const CustomerShell();
    }

    // Business dashboard or application status.
    if (_restoredRole == 'business') {
      if (_businessApprovalStatus == 'approved') {
        return const BusinessShell();
      }

      return BusinessApplicationStatusScreen(
        initialStatus: _businessApprovalStatus ?? 'pending',
        initialRejectionReason: _businessRejectionReason,
      );
    }

    // No saved session.
    return const LoginScreen();
  }
}
