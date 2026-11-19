import 'package:flutter/material.dart';
import 'package:mobile_hearing_app/core/services/global_settings.dart';

import 'package:mobile_hearing_app/pages/home/home_page.dart';
import 'package:mobile_hearing_app/app/theme/app_theme.dart';
import 'package:mobile_hearing_app/pages/welcome/welcome_page.dart';
import 'package:mobile_hearing_app/core/services/assessment_session.dart';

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
        initialRoute: '/',
        routes: {
          '/': (_) => const WelcomePage(),
          '/home': (_) => AssessmentSession.ready
              ? const HomePage()
              : const WelcomePage(),
        },
      ),
    );
  }
}
