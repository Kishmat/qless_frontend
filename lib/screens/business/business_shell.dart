
import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../widgets/refreshable_tab.dart';

import 'business_dashboard_screen.dart';
import 'business_queue_screen.dart';
import 'business_statistics_screen.dart';
import 'business_profile_screen.dart';

class BusinessShell extends StatefulWidget {
  const BusinessShell({
    super.key,
    this.initialIndex = 0,
  });

  final int initialIndex;

  @override
  State<BusinessShell> createState() => _BusinessShellState();
}

class _BusinessShellState extends State<BusinessShell> {
  late int _selectedIndex;

  final GlobalKey _dashboardKey = GlobalKey();
  final GlobalKey _queueKey = GlobalKey();
  final GlobalKey _statisticsKey = GlobalKey();
  final GlobalKey _profileKey = GlobalKey();

  late final List<GlobalKey> _pageKeys = [
    _dashboardKey,
    _queueKey,
    _statisticsKey,
    _profileKey,
  ];

  @override
  void initState() {
    super.initState();

    _selectedIndex = widget.initialIndex.clamp(
      0,
      _pageKeys.length - 1,
    );
  }

  List<Widget> get _pages => [
    BusinessDashboardScreen(
      key: _dashboardKey,
      onNavigate: _navigateToTab,
    ),
    BusinessQueueScreen(
      key: _queueKey,
      isActive: _selectedIndex == 1,
    ),
    BusinessStatisticsScreen(
      key: _statisticsKey,
    ),
    BusinessProfileScreen(
      key: _profileKey,
    ),
  ];

  void _navigateToTab(int index) {
    if (index < 0 || index >= _pageKeys.length) return;
    if (index == _selectedIndex) return;

    setState(() {
      _selectedIndex = index;
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      final state = _pageKeys[index].currentState;

      if (state is RefreshableTab) {
        (state as RefreshableTab).refresh();
      }
    });
  }


  @override
  Widget build(BuildContext context) {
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
        body: IndexedStack(
          index: _selectedIndex,
          children: _pages,
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: _navigateToTab,
          backgroundColor: Colors.white,
          indicatorColor: const Color(0xFFE2F2EF),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(Icons.dashboard_rounded),
              label: 'Dashboard',
            ),
            NavigationDestination(
              icon: Icon(Icons.people_outline),
              selectedIcon: Icon(Icons.people_rounded),
              label: 'Queue',
            ),
            NavigationDestination(
              icon: Icon(Icons.bar_chart_outlined),
              selectedIcon: Icon(Icons.bar_chart_rounded),
              label: 'Statistics',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person_rounded),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }

}
