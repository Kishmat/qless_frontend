
import 'package:flutter/material.dart';

import '../../services/notification_service.dart';
import '../../widgets/refreshable_tab.dart';

import 'home_screen.dart';
import 'my_queue_screen.dart';
import 'history_screen.dart';
import 'notifications_screen.dart';
import 'profile_screen.dart';

class CustomerShell extends StatefulWidget {
  const CustomerShell({
    super.key,
    this.initialIndex = 0,
  });

  final int initialIndex;

  @override
  State<CustomerShell> createState() => _CustomerShellState();
}

class _CustomerShellState extends State<CustomerShell> {
  int _selectedIndex = 0;

  bool _pagesInitialized = false;
  bool _notificationUpdateScheduled = false;

  final NotificationService _notificationService =
      NotificationService.instance;

  final GlobalKey _homeKey = GlobalKey();
  final GlobalKey _queueKey = GlobalKey();
  final GlobalKey _historyKey = GlobalKey();
  final GlobalKey _notificationsKey = GlobalKey();
  final GlobalKey _profileKey = GlobalKey();

  late final List<GlobalKey> _pageKeys = [
    _homeKey,
    _queueKey,
    _historyKey,
    _notificationsKey,
    _profileKey,
  ];

  List<Widget> get _pages => [
    HomeScreen(key: _homeKey),
    MyQueueScreen(
      key: _queueKey,
      isActive: _selectedIndex == 1,
    ),
    HistoryScreen(key: _historyKey),
    NotificationsScreen(key: _notificationsKey),
    ProfileScreen(key: _profileKey),
  ];

  @override
  void initState() {
    super.initState();

    _selectedIndex = widget.initialIndex.clamp(
      0,
      _pageKeys.length - 1,
    );

    // Listen for notification changes.
    _notificationService.addListener(
      _handleNotificationUpdate,
    );

    // Initialize pages after the first frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      setState(() {
        _pagesInitialized = true;
      });
    });
  }

  // Safely update the notification badge after the current frame.
  void _handleNotificationUpdate() {
    if (!mounted || _notificationUpdateScheduled) return;

    _notificationUpdateScheduled = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _notificationUpdateScheduled = false;

      if (!mounted) return;

      setState(() {});
    });
  }

  void _navigateToTab(int index) {
    if (index < 0 || index >= _pageKeys.length) return;
    if (index == _selectedIndex) return;

    setState(() {
      _selectedIndex = index;
    });

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted || !_pagesInitialized) return;

      final state = _pageKeys[index].currentState;

      if (state is RefreshableTab) {
        await (state as RefreshableTab).refresh();
      }
    });
  }

  @override
  void dispose() {
    // Remove listener to prevent memory leaks.
    _notificationService.removeListener(
      _handleNotificationUpdate,
    );

    super.dispose();
  }


  @override
  Widget build(BuildContext context) {
    final unread = _notificationService.unreadCount;

    return PopScope(
      canPop: _selectedIndex == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;

        if (_selectedIndex != 0) {
          setState(() {
            _selectedIndex = 0;
          });
        }
      },
      child: Scaffold(
        body: _pagesInitialized
            ? IndexedStack(
          index: _selectedIndex,
          children: _pages,
        )
            : const SizedBox.shrink(),

        bottomNavigationBar: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: _navigateToTab,
          backgroundColor: Colors.white,
          indicatorColor: const Color(0xFFE2F2EF),
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded),
              label: 'Home',
            ),
            const NavigationDestination(
              icon: Icon(Icons.confirmation_number_outlined),
              selectedIcon: Icon(Icons.confirmation_number_rounded),
              label: 'My Queue',
            ),
            const NavigationDestination(
              icon: Icon(Icons.history_rounded),
              label: 'History',
            ),
            NavigationDestination(
              icon: unread == 0
                  ? const Icon(Icons.notifications_outlined)
                  : Badge(
                label: Text('$unread'),
                child: const Icon(Icons.notifications_outlined),
              ),
              selectedIcon: unread == 0
                  ? const Icon(Icons.notifications_rounded)
                  : Badge(
                label: Text('$unread'),
                child: const Icon(Icons.notifications_rounded),
              ),
              label: 'Notifications',
            ),
            const NavigationDestination(
              icon: Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(Icons.person_rounded),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }

}
