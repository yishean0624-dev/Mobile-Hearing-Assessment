import 'package:flutter/material.dart';
import 'package:mobile_hearing_app/core/utils/app_translations.dart';

import 'package:mobile_hearing_app/pages/take_assessment/assessment_selection_page.dart';
import 'package:mobile_hearing_app/pages/review_results/test_history_page.dart';
import 'package:mobile_hearing_app/pages/developer_tools/developer_settings_page.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _selectedIndex = 0;
  int _sequence = 0;
  DateTime? _sequenceStarted;
  void _tap(int index) {
    final now = DateTime.now();
    if (_sequenceStarted == null ||
        now.difference(_sequenceStarted!) > const Duration(seconds: 8)) {
      _sequence = 0;
    }
    const sequence = [0, 1, 1, 1, 0];
    if (index == sequence[_sequence]) {
      if (_sequence == 0) _sequenceStarted = now;
      _sequence++;
    } else {
      _sequence = index == 0 ? 1 : 0;
      _sequenceStarted = now;
    }
    setState(() => _selectedIndex = index);
    if (_sequence == sequence.length) {
      _sequence = 0;
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const DeveloperScreen()),
      );
    }
  }

  final List<Widget> _pages = [const HomeTab(), const HistoryTab()];
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: _tap,
        selectedItemColor: Theme.of(context).colorScheme.primary,
        unselectedItemColor: Theme.of(context).colorScheme.onSurfaceVariant,
        items: [
          BottomNavigationBarItem(
            icon: const Icon(Icons.home),
            label: t('dashboard'),
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.history),
            label: t('history'),
          ),
        ],
      ),
    );
  }
}
