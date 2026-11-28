import 'package:flutter/material.dart';

import '../../features/auth/presentation/screens/login_screen.dart';
import '../../presentation/main_navigation.dart';
import '../../presentation/trail.config.dart';

class AppRouter {
  static const login = '/';
  static const dashboard = '/dashboard';
  static const trialExpired = '/trialExpired';

  static Route<dynamic> generate(RouteSettings settings) {
    switch (settings.name) {
      case dashboard:
        return MaterialPageRoute(builder: (_) => const NavigationShell());
      case login:
        return MaterialPageRoute(builder: (_) => const LoginScreen());
      case trialExpired:
        return MaterialPageRoute(builder: (_) => const TrialExpiredScreen());
      default:
        return MaterialPageRoute(builder: (_) => const LoginScreen());
    }
  }
}
