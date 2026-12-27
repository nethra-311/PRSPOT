import 'package:flutter/material.dart';

import '../themes/app_colors.dart';
import 'admin_screen.dart';
import 'booking_history_screen.dart';
import 'dashboard_screen.dart';
import 'map_screen.dart';

/// Main navigation shell preserving state across the four core ParkSpot sections:
/// Map, Availability, Bookings, and Admin.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  static const int _mapTabIndex = 0;

  int _currentIndex = _mapTabIndex;

  static const List<Widget> _pages = [
    MapScreen(),
    DashboardScreen(),
    BookingHistoryScreen(),
    AdminScreen(),
  ];

  static const List<NavigationDestination> _destinations = [
    NavigationDestination(
      icon: Icon(Icons.map_outlined),
      selectedIcon: Icon(Icons.map_rounded),
      label: 'Map',
    ),
    NavigationDestination(
      icon: Icon(Icons.dashboard_outlined),
      selectedIcon: Icon(Icons.dashboard_rounded),
      label: 'Availability',
    ),
    NavigationDestination(
      icon: Icon(Icons.receipt_long_outlined),
      selectedIcon: Icon(Icons.receipt_long_rounded),
      label: 'Bookings',
    ),
    NavigationDestination(
      icon: Icon(Icons.admin_panel_settings_outlined),
      selectedIcon: Icon(Icons.admin_panel_settings_rounded),
      label: 'Admin',
    ),
  ];

  static const List<NavigationRailDestination> _railDestinations = [
    NavigationRailDestination(
      icon: Icon(Icons.map_outlined),
      selectedIcon: Icon(Icons.map_rounded),
      label: Text('Map'),
    ),
    NavigationRailDestination(
      icon: Icon(Icons.dashboard_outlined),
      selectedIcon: Icon(Icons.dashboard_rounded),
      label: Text('Availability'),
    ),
    NavigationRailDestination(
      icon: Icon(Icons.receipt_long_outlined),
      selectedIcon: Icon(Icons.receipt_long_rounded),
      label: Text('Bookings'),
    ),
    NavigationRailDestination(
      icon: Icon(Icons.admin_panel_settings_outlined),
      selectedIcon: Icon(Icons.admin_panel_settings_rounded),
      label: Text('Admin'),
    ),
  ];

  void _selectTab(int index) {
    if (index == _currentIndex || index < 0 || index >= _pages.length) {
      return;
    }
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bodyContent = IndexedStack(
      index: _currentIndex,
      children: _pages,
    );

    return PopScope(
      canPop: _currentIndex == _mapTabIndex,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _currentIndex != _mapTabIndex) {
          setState(() => _currentIndex = _mapTabIndex);
        }
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          final useRail = constraints.maxWidth >= 600;

          if (useRail) {
            return Scaffold(
              body: Row(
                children: [
                  NavigationRail(
                    selectedIndex: _currentIndex,
                    onDestinationSelected: _selectTab,
                    labelType: NavigationRailLabelType.all,
                    backgroundColor: theme.colorScheme.surface,
                    indicatorColor: theme.colorScheme.primaryContainer,
                    leading: Padding(
                      padding: const EdgeInsets.only(
                        top: AppSpacing.md,
                        bottom: AppSpacing.sm,
                      ),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.local_parking_rounded,
                          color: theme.colorScheme.onPrimary,
                          size: 22,
                        ),
                      ),
                    ),
                    destinations: _railDestinations,
                  ),
                  VerticalDivider(
                    width: 1,
                    thickness: 1,
                    color: theme.colorScheme.outlineVariant.withOpacity(0.6),
                  ),
                  Expanded(child: bodyContent),
                ],
              ),
            );
          }

          return Scaffold(
            body: bodyContent,
            bottomNavigationBar: DecoratedBox(
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(
                    color: theme.colorScheme.outlineVariant.withOpacity(0.6),
                  ),
                ),
              ),
              child: NavigationBar(
                selectedIndex: _currentIndex,
                destinations: _destinations,
                onDestinationSelected: _selectTab,
              ),
            ),
          );
        },
      ),
    );
  }
}
