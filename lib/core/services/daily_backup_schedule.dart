import 'dart:async';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../di/injection.dart' as di;
import 'backup_service.dart';
import 'google_drive_service.dart';

/// مسؤول عن تشغيل نسخة احتياطية تلقائية على Drive مرة واحدة كل يوم،
/// باستخدام نفس الملف الثابت (daily_backup.db) بدل تكديس نسخ جديدة
/// على Drive — بهذا تبقى مساحة النسخة اليومية ثابتة دايماً.
class DailyBackupScheduler {
  static const String _markerFileName = '.last_daily_backup_date.txt';

  Timer? _timer;

  /// يبدأ الفحص الدوري — يفحص كل ساعة هل حان وقت نسخة جديدة
  void start() {
    // فحص فوري عند بدء التطبيق (لو فاتت أكتر من يوم وهو مقفول)
    _checkAndRun();
    // فحص كل ساعة — خفيف جداً ومش بيأثر على الأداء
    _timer = Timer.periodic(const Duration(hours: 1), (_) => _checkAndRun());
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> _checkAndRun() async {
    try {
      final today = DateTime.now().toIso8601String().substring(0, 10);
      final lastRun = await _getLastRunDate();

      if (lastRun == today) return; // تمت النسخة اليومية بالفعل اليوم

      // تحقق من وجود اتصال فعلي بـ Drive (بدون فتح متصفح)
      final driveService = di.sl<GoogleDriveService>();
      final connected = await driveService.tryRestoreSession();
      if (!connected) return; // لا تحاول لو المستخدم غير متصل بـ Drive

      final backupService = di.sl<BackupService>();
      await backupService.dailyAutoBackupToDrive();

      await _setLastRunDate(today);
    } catch (_) {
      // فشل (لا إنترنت، انتهاء صلاحية التوكن، إلخ) — تجاهل بصمت
      // سيحاول تلقائياً في الفحص القادم بعد ساعة
    }
  }

  Future<String?> _getLastRunDate() async {
    try {
      final file = await _markerFile();
      if (!await file.exists()) return null;
      return (await file.readAsString()).trim();
    } catch (_) {
      return null;
    }
  }

  Future<void> _setLastRunDate(String date) async {
    try {
      final file = await _markerFile();
      await file.writeAsString(date);
    } catch (_) {}
  }

  Future<File> _markerFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File(p.join(dir.path, _markerFileName));
  }
}
