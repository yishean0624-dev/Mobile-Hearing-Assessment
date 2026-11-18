import 'package:flutter/material.dart';
import 'package:mobile_hearing_app/core/services/global_settings.dart';

import 'package:mobile_hearing_app/pages/dashboard/dashboard_page.dart';
import 'package:mobile_hearing_app/app/theme/app_theme.dart';

class HearingTestApp extends StatelessWidget {
  const HearingTestApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: GlobalSettings.language,
      builder: (context, lang, child) => MaterialApp(
        title: 'Auricheck',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: ThemeMode.light,
        initialRoute: '/dashboard',
        routes: {'/dashboard': (context) => const DashboardScreen()},
      ),
    );
  }
}
