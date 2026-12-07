
import 'package:flutter/material.dart';

import '../models/app_notification.dart';
import '../services/api_service.dart';

class NotificationService extends ChangeNotifier {
  NotificationService._();

  static final NotificationService instance =
  NotificationService._();

  final List<AppNotification> notifications = [];

  int unreadCount = 0;

  bool isLoading = false;
  String? errorMessage;

  Future<void> loadNotifications() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final responses = await Future.wait([
        ApiService.get(
          'notifications.php?action=list',
          requiresAuth: true,
        ),
        ApiService.get(
          'notifications.php?action=unread_count',
          requiresAuth: true,
        ),
      ]);

      final notificationData = responses[0]['data'];
      final unreadData = responses[1]['data'];

      if (notificationData is! List) {
        throw Exception('Invalid notification response.');
      }

      notifications
        ..clear()
        ..addAll(
          notificationData.map(
                (item) => AppNotification.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          ),
        );

      if (unreadData is Map) {
        unreadCount = int.tryParse(
          unreadData['unread_count'].toString(),
        ) ??
            0;
      } else {
        unreadCount =
            notifications.where((n) => !n.isRead).length;
      }

      errorMessage = null;
    } catch (e) {
      errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> markRead(String id) async {
    final notification = notifications.firstWhere(
          (n) => n.id == id,
    );

    if (notification.isRead) return;

    await ApiService.post(
      'notifications.php?action=mark_read',
      body: {
        'notification_id': int.parse(id),
      },
      requiresAuth: true,
    );

    notification.isRead = true;

    if (unreadCount > 0) {
      unreadCount--;
    }

    notifyListeners();
  }

  Future<void> markAllRead() async {
    await ApiService.post(
      'notifications.php?action=mark_all_read',
      requiresAuth: true,
    );

    for (final notification in notifications) {
      notification.isRead = true;
    }

    unreadCount = 0;
    notifyListeners();
  }

  void clear() {
    notifications.clear();
    unreadCount = 0;
    errorMessage = null;
    isLoading = false;
    notifyListeners();
  }
}
