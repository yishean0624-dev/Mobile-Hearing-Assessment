import 'package:flutter/widgets.dart';

import '../../features/auth/presentation/signup_screen.dart';
import '../../features/assessment/presentation/dashboard_screen.dart';

class AppRouter {
  static final Map<String, WidgetBuilder> routes = {
    '/signup': (context) => const SignUpScreen(),
    '/dashboard': (context) => const DashboardScreen(),
  };
}
