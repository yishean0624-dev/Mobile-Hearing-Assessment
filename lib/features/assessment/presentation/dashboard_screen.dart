import 'package:flutter/material.dart';
import 'package:mobile_hearing_app/core/utils/app_translations.dart';

import 'home_tab.dart';
import '../../results/presentation/history_tab.dart';
import '../../auth/presentation/profile_screens.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _selectedIndex = 0;
  final List<Widget> _pages = [
    const HomeTab(),
    const HistoryTab(),
    const ProfileTab(),
  ];
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) => setState(() => _selectedIndex = index),
        selectedItemColor: Colors.blue,
        unselectedItemColor: Colors.grey,
        items: [
          BottomNavigationBarItem(
            icon: const Icon(Icons.home),
            label: t('dashboard'),
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.history),
            label: t('history'),
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.person),
            label: t('profile'),
          ),
        ],
      ),
    );
  }
}
