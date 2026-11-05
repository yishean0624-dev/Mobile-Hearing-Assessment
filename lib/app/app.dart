import 'package:flutter/material.dart';
import 'package:mobile_hearing_app/core/services/global_settings.dart';

import '../features/auth/presentation/login_screen.dart';
import 'router/app_router.dart';

class HearingTestApp extends StatelessWidget {
  const HearingTestApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: GlobalSettings.language,
      builder: (context, lang, child) => MaterialApp(
        title: 'Smart Hearing Test',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          primarySwatch: Colors.blue,
          useMaterial3: true,
          scaffoldBackgroundColor: Colors.grey[50],
          appBarTheme: const AppBarTheme(
            backgroundColor: Colors.white,
            foregroundColor: Colors.black87,
            elevation: 0,
            centerTitle: true,
          ),
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
        home: const LoginScreen(),
        routes: AppRouter.routes,
      ),
    );
  }
}
