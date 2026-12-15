import 'package:flutter/material.dart';

import 'bookings_screen.dart';
import 'dashboard_screen.dart';
import 'housekeeping_screen.dart';
import 'rooms_screen.dart';

/// Hosts the four main screens behind a bottom navigation bar.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    // Screens are rebuilt on tab change so they always reload fresh data.
    final pages = <Widget>[
      const DashboardScreen(),
      const RoomsScreen(),
      const BookingsScreen(),
      const HousekeepingScreen(),
    ];
    return Scaffold(
      body: pages[_index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(Icons.dashboard),
              label: 'Dashboard'),
          NavigationDestination(
              icon: Icon(Icons.hotel_outlined),
              selectedIcon: Icon(Icons.hotel),
              label: 'Rooms'),
          NavigationDestination(
              icon: Icon(Icons.calendar_month_outlined),
              selectedIcon: Icon(Icons.calendar_month),
              label: 'Bookings'),
          NavigationDestination(
              icon: Icon(Icons.cleaning_services_outlined),
              selectedIcon: Icon(Icons.cleaning_services),
              label: 'Housekeeping'),
        ],
      ),
    );
  }
}
