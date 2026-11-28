import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'core/database/database_service.dart';
import 'core/di/injection.dart' as di;
import 'core/services/daily_backup_schedule.dart';
import 'presentation/my_app.dart';

final ValueNotifier<Locale> appLocale = ValueNotifier(const Locale('ar'));

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Verify that localization assets are available early to provide clearer errors
  await verifyL10nAssets();
  await di.init();
  final dbService = di.sl<DatabaseService>();
  await dbService.init();
  // بدء النسخ الاحتياطي اليومي التلقائي على Drive (بنفس الملف الثابت erp_daily_backup.db)
  di.sl<DailyBackupScheduler>().start();

  runApp(const MyApp());
}

/// Attempt to load both locales from the bundle and log a friendly error
Future<void> verifyL10nAssets() async {
  final locales = ['ar', 'en'];
  for (final l in locales) {
    final candidates = [
      'lib/l10n/intl_$l.json',
      'assets/l10n/intl_$l.json',
      'l10n/intl_$l.json',
      'intl_$l.json',
    ];
    var found = false;
    for (final c in candidates) {
      try {
        await rootBundle.loadString(c);
        found = true;
        break;
      } catch (_) {}
    }
    if (!found) {
      // Print to console; the app will still fail later with clearer message.
      // This helps diagnose packaging issues early.
      // ignore: avoid_print
      print(
        'Warning: localization asset not found for $l. Searched: $candidates',
      );
    }
  }
}
