import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../core/routing/app_route.dart';
import '../main.dart';
import '../core/localization/app_localization.dart';

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF1565C0), // Primary Blue
      brightness: Brightness.light,
    );

    return ValueListenableBuilder<Locale>(
      valueListenable: appLocale,
      builder: (context, locale, _) {
        return MaterialApp(
          title: 'Distribution ERP',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            useMaterial3: true,
            colorScheme: colorScheme,
            textTheme: Typography.material2021(
              platform: TargetPlatform.windows,
            ).black,
            fontFamily: 'NotoSans',
            visualDensity: VisualDensity.adaptivePlatformDensity,
          ),
          locale: locale,
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          initialRoute: AppRouter.login,

          // TrialConfig.isExpired
          //     ? AppRouter.trialExpired
          //     : AppRouter.login,
          onGenerateRoute: (settings) => AppRouter.generate(settings),
        );
      },
    );
  }
}
