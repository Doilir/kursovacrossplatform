import 'package:flutter/material.dart';

import 'history_tab.dart';
import 'profile_tab.dart';
import 'today_tab.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: const [TodayTab(), HistoryTab(), ProfileTab()],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.restaurant_menu), label: 'Щоденник'),
          NavigationDestination(
              icon: Icon(Icons.bar_chart), label: 'Історія'),
          NavigationDestination(
              icon: Icon(Icons.person_outline), label: 'Профіль'),
        ],
      ),
    );
  }
}
