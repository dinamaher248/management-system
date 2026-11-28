import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../core/design/app_theme.dart';
import '../core/design/design_gallery.dart';
import '../core/routing/app_route.dart';
import '../main.dart';
import '../core/localization/app_localization.dart';

/// `flutter run --dart-define=DESIGN_GALLERY=true` opens the component preview.
const bool _designGallery = bool.fromEnvironment('DESIGN_GALLERY');

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale>(
      valueListenable: appLocale,
      builder: (context, locale, _) {
        return MaterialApp(
          title: 'الرؤية',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          locale: locale,
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          // The whole app is RTL, whatever the locale.
          builder: (context, child) => Directionality(
            textDirection: TextDirection.rtl,
            child: child ?? const SizedBox.shrink(),
          ),
          home: _designGallery ? const DesignGallery() : null,
          initialRoute: _designGallery ? null : AppRouter.login,
          onGenerateRoute: (settings) => AppRouter.generate(settings),
        );
      },
    );
  }
}
