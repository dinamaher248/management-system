import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../database/database_service.dart';
import '../di/injection.dart' as di;
import 'audit_service.dart';
import 'google_drive_service.dart';

class BackupService {
  final DatabaseService _dbService;

  BackupService(this._dbService);

  // اسم ثابت للنسخة اليومية — بيستبدل نفسه دايماً على Drive
  static const String dailyBackupFileName = 'erp_daily_backup.db';

  /// Database schema version written into every backup's file name.
  static const int schemaVersion = 18;

  /// Versioned backup file name, e.g. `alruya_backup_v0007_s18_20261128_1615.db`
  /// (v = running backup number, s = database schema version).
  static String versionedFileName(int version, DateTime at) {
    String two(int n) => n.toString().padLeft(2, '0');
    return 'alruya_backup_v${version.toString().padLeft(4, '0')}_s${schemaVersion}_'
        '${at.year}${two(at.month)}${two(at.day)}_${two(at.hour)}${two(at.minute)}.db';
  }

  // ── إنشاء نسخة احتياطية محلية مرقّمة (رقم إصدار جديد لكل نسخة) ──
  Future<String> createBackup() async {
    final appDir = await getApplicationDocumentsDirectory();
    final dbPath = p.join(appDir.path, _dbService.dbName);
    final countRows = await _dbService.query('SELECT COUNT(*) AS n FROM backups');
    final version = ((countRows.first['n'] as num?)?.toInt() ?? 0) + 1;
    final filename = versionedFileName(version, DateTime.now());
    final backupPath = p.join(appDir.path, filename);
    final src = File(dbPath);
    final dst = File(backupPath);
    await src.copy(dst.path);
    await _dbService.insert('backups', {
      'file_path': dst.path,
      'created_at': DateTime.now().toIso8601String(),
    });
    try {
      final audit = di.sl<AuditService>();
      await audit.log(action: 'create_backup', newValue: dst.path);
    } catch (_) {}
    return dst.path;
  }

  // ── استعادة نسخة احتياطية محلية ──────────────────────────────
  Future<void> restoreBackup(String backupPath) async {
    final appDir = await getApplicationDocumentsDirectory();
    final dbPath = p.join(appDir.path, _dbService.dbName);
    final src = File(backupPath);
    if (!await src.exists()) throw Exception('Backup file not found');

    if (p.canonicalize(backupPath) == p.canonicalize(dbPath)) {
      throw Exception('الملف المختار هو نفس قاعدة البيانات الحالية');
    }

    await _dbService.closeDatabase();

    try {
      final dst = File(dbPath);
      if (await dst.exists()) await dst.delete();
      await src.copy(dbPath);

      try {
        await _dbService.reopenDatabase();
        await di.sl<AuditService>().log(
          action: 'restore_backup',
          newValue: backupPath,
        );
      } catch (_) {
        await _dbService.reopenDatabase();
      }
    } catch (e) {
      try {
        await _dbService.reopenDatabase();
      } catch (_) {}
      rethrow;
    }
  }

  // ── قائمة النسخ المحلية ───────────────────────────────────────
  Future<List<Map<String, Object?>>> listBackups() async {
    final rows = await _dbService.query(
      'SELECT * FROM backups ORDER BY created_at DESC',
    );
    return rows;
  }

  // ── المزامنة: نسخة مرقّمة جديدة + رفعها على Drive ─────────────
  // This is the app's sync: a versioned backup file uploaded to Drive.
  Future<({String localPath, String driveId})> createAndUploadToDrive() async {
    final localPath = await createBackup();

    final driveService = di.sl<GoogleDriveService>();
    final driveId = await driveService.uploadFile(
      file: File(localPath),
      folderName: 'DistributionErpBackups',
    );

    try {
      await _dbService.update(
        'backups',
        {'remote_id': driveId},
        'file_path = ?',
        [localPath],
      );
      final audit = di.sl<AuditService>();
      await audit.log(action: 'upload_backup_drive', newValue: driveId);
    } catch (_) {}

    return (localPath: localPath, driveId: driveId);
  }

  // ── النسخ اليومي التلقائي: بيستبدل نفس الملف دايماً على Drive ──
  // الميزة: مهما اتكررت، بتاخد مساحة ملف واحد بس على Drive
  Future<String> dailyAutoBackupToDrive() async {
    // 1. نسخة محلية مؤقتة (مش بتُسجَّل في جدول backups لتجنب التكرار المحلي)
    final appDir = await getApplicationDocumentsDirectory();
    final dbPath = p.join(appDir.path, _dbService.dbName);
    final tempPath = p.join(appDir.path, dailyBackupFileName);

    final src = File(dbPath);
    final dst = File(tempPath);
    await src.copy(dst.path);

    // 2. رفعها على Drive بنفس الاسم الثابت — يستبدل القديمة
    final driveService = di.sl<GoogleDriveService>();
    final driveId = await driveService.uploadOrReplaceFile(
      file: dst,
      fixedFileName: dailyBackupFileName,
      folderName: 'DistributionErpBackups',
    );

    // 3. سجّل وقت آخر نسخة يومية في الإعدادات أو audit_logs
    try {
      final audit = di.sl<AuditService>();
      await audit.log(
        action: 'daily_auto_backup_drive',
        newValue: 'fileId=$driveId, time=${DateTime.now().toIso8601String()}',
      );
    } catch (_) {}

    return driveId;
  }

  /// جلب وقت آخر نسخة يومية تلقائية تمت (من audit_logs)
  Future<String?> getLastDailyBackupTime() async {
    try {
      final rows = await _dbService.query(
        "SELECT timestamp FROM audit_logs WHERE action = 'daily_auto_backup_drive' ORDER BY timestamp DESC LIMIT 1",
      );
      if (rows.isEmpty) return null;
      return rows.first['timestamp'] as String?;
    } catch (_) {
      return null;
    }
  }

  // ── رفع نسخة موجودة على Drive ────────────────────────────────
  Future<String> uploadBackupToDrive(
    String backupFilePath, {
    String? folderId,
  }) async {
    final file = File(backupFilePath);
    if (!await file.exists()) throw Exception('Backup file not found');
    final driveService = di.sl<GoogleDriveService>();
    final remoteId = await driveService.uploadFile(
      file: file,
      folderId: folderId,
      folderName: 'DistributionErpBackups',
    );
    try {
      await _dbService.update(
        'backups',
        {'remote_id': remoteId},
        'file_path = ?',
        [backupFilePath],
      );
      final audit = di.sl<AuditService>();
      await audit.log(action: 'upload_backup_drive', newValue: remoteId);
    } catch (_) {}
    return remoteId;
  }
}
