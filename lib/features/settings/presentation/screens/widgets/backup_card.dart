import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../../../core/di/injection.dart' as di;
import '../../../../../core/services/backup_service.dart';
import '../../../../../core/services/google_drive_service.dart';
import 'settings_shared_widgets.dart';

class BackupCard extends StatefulWidget {
  const BackupCard({super.key});
  @override
  State<BackupCard> createState() => _BackupCardState();
}

class _BackupCardState extends State<BackupCard> {
  bool _autoBackup = true;
  String _backupFreq = 'daily';
  List<Map<String, Object?>> _backups = [];
  bool _backingUp = false;
  bool _uploadingToDrive = false;
  bool _restoringFromDrive = false;
  bool _runningDailyBackup = false;
  String? _lastMessage;
  bool _messageIsError = false;
  String? _lastDailyBackupTime;

  // Google Drive state
  bool _driveConnected = false;
  bool _driveConnecting = false;
  String _driveEmail = '';

  @override
  void initState() {
    super.initState();
    _loadBackups();
    _restoreDriveSession();
    _loadLastDailyBackupInfo();
  }

  // ── استعادة جلسة Drive المحفوظة تلقائياً ─────────────────────
  Future<void> _restoreDriveSession() async {
    try {
      final g = di.sl<GoogleDriveService>();
      final restored = await g.tryRestoreSession();
      if (mounted && restored) {
        setState(() {
          _driveConnected = true;
          _driveEmail = g.connectedEmail ?? 'متصل';
        });
      }
    } catch (_) {}
  }

  // ── جلب وقت آخر نسخة يومية تلقائية (من audit_logs) ──────────
  Future<void> _loadLastDailyBackupInfo() async {
    try {
      final svc = di.sl<BackupService>();
      final time = await svc.getLastDailyBackupTime();
      if (mounted) setState(() => _lastDailyBackupTime = time);
    } catch (_) {}
  }

  Future<void> _loadBackups() async {
    try {
      final svc = di.sl<BackupService>();
      final list = await svc.listBackups();
      if (mounted) setState(() => _backups = list);
    } catch (_) {}
  }

  // ── اتصال Google Drive ────────────────────────────────────────
  Future<void> _connectDrive() async {
    setState(() {
      _driveConnecting = true;
      _lastMessage = null;
    });
    try {
      final g = di.sl<GoogleDriveService>();
      final email = await g.connect();
      if (mounted) {
        setState(() {
          _driveConnected = true;
          _driveEmail = email;
          _driveConnecting = false;
          _lastMessage = 'تم الاتصال بـ Google Drive بنجاح ✓';
          _messageIsError = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _driveConnecting = false;
          _lastMessage = 'فشل الاتصال: $e';
          _messageIsError = true;
        });
      }
    }
  }

  // ── قطع الاتصال بـ Drive ─────────────────────────────────────
  Future<void> _disconnectDrive() async {
    try {
      final g = di.sl<GoogleDriveService>();
      await g.disconnect();
    } catch (_) {}
    if (mounted) {
      setState(() {
        _driveConnected = false;
        _driveEmail = '';
        _lastMessage = 'تم قطع الاتصال بـ Google Drive';
        _messageIsError = false;
      });
    }
  }

  // ── استعادة من Drive مباشرة ───────────────────────────────────
  Future<void> _restoreFromDrive() async {
    if (!_driveConnected) {
      setState(() {
        _lastMessage = 'يجب الاتصال بـ Google Drive أولاً';
        _messageIsError = true;
      });
      return;
    }
    setState(() {
      _restoringFromDrive = true;
      _lastMessage = null;
    });
    try {
      final g = di.sl<GoogleDriveService>();
      // جلب قائمة النسخ من Drive
      final driveFiles = await g.listDriveBackups();
      if (driveFiles.isEmpty) {
        if (mounted) {
          setState(() {
            _restoringFromDrive = false;
            _lastMessage = 'لا توجد نسخ احتياطية على Google Drive';
            _messageIsError = true;
          });
        }
        return;
      }

      // عرض قائمة النسخ للمستخدم
      if (!mounted) return;
      final selected = await showDialog<drive.File>(
        context: context,
        builder: (ctx) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: const Row(
              children: [
                Icon(Icons.cloud_download_rounded, color: Color(0xFF0288D1)),
                SizedBox(width: 10),
                Text(
                  'اختر نسخة للاستعادة',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            content: SizedBox(
              width: 400,
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: driveFiles.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (_, i) {
                  final f = driveFiles[i];
                  final name = f.name ?? 'نسخة غير معروفة';
                  final isDaily = name == BackupService.dailyBackupFileName;
                  final date = f.createdTime != null
                      ? '${f.createdTime!.day}/${f.createdTime!.month}/${f.createdTime!.year}'
                      : '';
                  return ListTile(
                    leading: Icon(
                      isDaily
                          ? Icons.event_repeat_rounded
                          : Icons.storage_rounded,
                      color: const Color(0xFF0288D1),
                    ),
                    title: Row(
                      children: [
                        Text(
                          name,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (isDaily) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: SettingsColors.success.withOpacity(.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'يومية',
                              style: TextStyle(
                                fontSize: 9,
                                color: SettingsColors.success,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    subtitle: Text(
                      date,
                      style: const TextStyle(
                        fontSize: 11,
                        color: SettingsColors.textSecondary,
                      ),
                    ),
                    trailing: const Icon(Icons.download_rounded, size: 18),
                    onTap: () => Navigator.pop(ctx, f),
                  );
                },
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('إلغاء'),
              ),
            ],
          ),
        ),
      );

      if (selected == null || !mounted) {
        setState(() => _restoringFromDrive = false);
        return;
      }

      // تنزيل الملف المختار في مجلد مؤقت
      final appDir = await getApplicationDocumentsDirectory();
      final tempPath = p.join(
        appDir.path,
        'temp_restore_${DateTime.now().millisecondsSinceEpoch}.db',
      );

      await g.downloadFile(fileId: selected.id!, destinationPath: tempPath);

      // استعادة من الملف المؤقت
      final svc = di.sl<BackupService>();
      await svc.restoreBackup(tempPath);

      // احذف الملف المؤقت
      try {
        await File(tempPath).delete();
      } catch (_) {}

      if (mounted) {
        setState(() {
          _restoringFromDrive = false;
          _lastMessage = 'تمت الاستعادة من Drive بنجاح ✓\n${selected.name}';
          _messageIsError = false;
        });
        _showRestartDialog(selected.name ?? '');
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _restoringFromDrive = false;
          _lastMessage = 'فشل الاستعادة من Drive: $e';
          _messageIsError = true;
        });
      }
    }
  }

  // ── إنشاء نسخة محلية ─────────────────────────────────────────
  Future<void> _createBackup() async {
    setState(() {
      _backingUp = true;
      _lastMessage = null;
    });
    try {
      final svc = di.sl<BackupService>();
      final path = await svc.createBackup();
      await _loadBackups();
      if (mounted) {
        setState(() {
          _backingUp = false;
          _lastMessage = 'تم إنشاء النسخة بنجاح ✓\n${_fileName(path)}';
          _messageIsError = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _backingUp = false;
          _lastMessage = 'فشل الإنشاء: $e';
          _messageIsError = true;
        });
      }
    }
  }

  // ── إنشاء نسخة ورفعها على Drive (نسخة منفصلة) ─────────────────
  Future<void> _createAndUploadToDrive() async {
    if (!_driveConnected) {
      setState(() {
        _lastMessage = 'يجب الاتصال بـ Google Drive أولاً';
        _messageIsError = true;
      });
      return;
    }
    setState(() {
      _uploadingToDrive = true;
      _lastMessage = null;
    });
    try {
      final svc = di.sl<BackupService>();
      final result = await svc.createAndUploadToDrive();
      await _loadBackups();
      if (mounted) {
        setState(() {
          _uploadingToDrive = false;
          _lastMessage =
              'تم الرفع على Google Drive بنجاح ✓\n'
              'الملف: ${_fileName(result.localPath)}\n'
              'Drive ID: ${result.driveId}';
          _messageIsError = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _uploadingToDrive = false;
          _lastMessage = 'فشل الرفع: $e';
          _messageIsError = true;
        });
      }
    }
  }

  // ── تشغيل النسخة اليومية يدوياً الآن (بنفس الملف الثابت) ───────
  Future<void> _runDailyBackupNow() async {
    if (!_driveConnected) {
      setState(() {
        _lastMessage = 'يجب الاتصال بـ Google Drive أولاً';
        _messageIsError = true;
      });
      return;
    }
    setState(() {
      _runningDailyBackup = true;
      _lastMessage = null;
    });
    try {
      final svc = di.sl<BackupService>();
      await svc.dailyAutoBackupToDrive();
      await _loadLastDailyBackupInfo();
      if (mounted) {
        setState(() {
          _runningDailyBackup = false;
          _lastMessage =
              'تم تحديث النسخة اليومية على Drive بنجاح ✓\n(نفس الملف، بدون تكرار المساحة)';
          _messageIsError = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _runningDailyBackup = false;
          _lastMessage = 'فشل تحديث النسخة اليومية: $e';
          _messageIsError = true;
        });
      }
    }
  }

  // ── استعادة نسخة محلية ───────────────────────────────────────
  Future<void> _restoreBackup() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['db'],
    );
    if (result == null || result.files.isEmpty) return;
    final path = result.files.first.path!;
    try {
      final svc = di.sl<BackupService>();
      await svc.restoreBackup(path);
      if (mounted) {
        setState(() {
          _lastMessage = 'تمت الاستعادة بنجاح ✓';
          _messageIsError = false;
        });
        _showRestartDialog(result.files.first.name);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _lastMessage = 'فشل الاستعادة: $e';
          _messageIsError = true;
        });
      }
    }
  }

  // ── حوار إعادة التشغيل بعد الاستعادة ────────────────────────
  void _showRestartDialog(String fileName) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          backgroundColor: Colors.white,
          icon: Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: SettingsColors.success.withOpacity(.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_circle_rounded,
              color: SettingsColors.success,
              size: 34,
            ),
          ),
          title: const Text(
            'تمت الاستعادة بنجاح',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: SettingsColors.textPrimary,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'تم استعادة النسخة الاحتياطية:\n$fileName',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  color: SettingsColors.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF3E0),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFFFE0B2)),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      color: SettingsColors.warning,
                      size: 18,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'يجب إغلاق التطبيق وإعادة فتحه حتى تظهر البيانات المستعادة بشكل صحيح.',
                        style: TextStyle(
                          fontSize: 12,
                          color: SettingsColors.warning,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  // أغلق التطبيق
                  exit(0);
                },
                icon: const Icon(Icons.power_settings_new_rounded, size: 18),
                label: const Text(
                  'إغلاق التطبيق الآن',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: SettingsColors.success,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text(
                  'لاحقاً',
                  style: TextStyle(color: SettingsColors.textSecondary),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── تنزيل نسخة محلياً ────────────────────────────────────────
  Future<void> _downloadBackup() async {
    if (_backups.isEmpty) return;
    final latest = _backups.first;
    final srcPath = latest['file_path'] as String? ?? '';
    final name = _fileName(srcPath);
    final destPath = await FilePicker.saveFile(
      dialogTitle: 'حفظ النسخة الاحتياطية',
      fileName: name,
    );
    if (destPath == null) return;
    try {
      await File(srcPath).copy(destPath);
      if (mounted) {
        setState(() {
          _lastMessage = 'تم التنزيل إلى:\n$destPath';
          _messageIsError = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _lastMessage = 'فشل التنزيل: $e';
          _messageIsError = true;
        });
      }
    }
  }

  String _fileName(String path) => path.split('/').last.split('\\').last;

  String _formatDate(String? iso) {
    if (iso == null) return '-';
    try {
      final dt = DateTime.parse(iso);
      return '${dt.day}/${dt.month}/${dt.year} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return iso;
    }
  }

  @override
  Widget build(BuildContext context) {
    final lastBackup = _backups.isNotEmpty
        ? _formatDate(_backups.first['created_at'] as String?)
        : 'لا توجد نسخ بعد';

    return SCard(
      title: 'النسخ الاحتياطي',
      icon: Icons.backup_rounded,
      iconColor: const Color(0xFF0288D1),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── حالة ─────────────────────────────────────────────
          Row(
            children: [
              StatusTile(
                icon: Icons.history_rounded,
                label: 'آخر نسخة',
                value: lastBackup,
                color: const Color(0xFF0288D1),
              ),
              const SizedBox(width: 12),
              StatusTile(
                icon: Icons.folder_rounded,
                label: 'عدد النسخ',
                value: '${_backups.length} نسخة',
                color: const Color(0xFF6A1B9A),
              ),
              const SizedBox(width: 12),
              StatusTile(
                icon: Icons.schedule_rounded,
                label: 'الجدولة',
                value: _autoBackup
                    ? (_backupFreq == 'daily'
                          ? 'يومي'
                          : _backupFreq == 'weekly'
                          ? 'أسبوعي'
                          : 'شهري')
                    : 'معطّل',
                color: _autoBackup
                    ? SettingsColors.success
                    : SettingsColors.textSecondary,
              ),
            ],
          ),

          const SizedBox(height: 20),
          const SettingsDivider(),
          const SizedBox(height: 20),

          // ── Google Drive ──────────────────────────────────────
          const SectionLabel('Google Drive'),
          const SizedBox(height: 12),

          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _driveConnected
                  ? SettingsColors.success.withOpacity(.04)
                  : const Color(0xFFF8FAFD),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: _driveConnected
                    ? SettingsColors.success.withOpacity(.3)
                    : SettingsColors.divider,
                width: _driveConnected ? 1.5 : 1,
              ),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: _driveConnected
                            ? SettingsColors.success.withOpacity(.1)
                            : Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: _driveConnecting
                          ? const Padding(
                              padding: EdgeInsets.all(12),
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Icon(
                              Icons.cloud_rounded,
                              color: _driveConnected
                                  ? SettingsColors.success
                                  : Colors.grey.shade400,
                              size: 24,
                            ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _driveConnecting
                                ? 'جاري الاتصال...'
                                : _driveConnected
                                ? 'متصل بـ Google Drive ✓'
                                : 'غير متصل',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                              color: _driveConnected
                                  ? SettingsColors.success
                                  : SettingsColors.textSecondary,
                            ),
                          ),
                          Text(
                            _driveConnected
                                ? _driveEmail
                                : 'اضغط "اتصال" لتسجيل الدخول بحسابك',
                            style: const TextStyle(
                              fontSize: 12,
                              color: SettingsColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: _driveConnecting
                          ? null
                          : _driveConnected
                          ? _disconnectDrive
                          : _connectDrive,
                      style: TextButton.styleFrom(
                        foregroundColor: _driveConnected
                            ? SettingsColors.danger
                            : SettingsColors.primary,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                      ),
                      child: Text(
                        _driveConnected ? 'قطع الاتصال' : 'اتصال',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),

                // ── النسخة اليومية الثابتة (overwrite) ─────────────
                if (_driveConnected) ...[
                  const SizedBox(height: 14),
                  const Divider(height: 1),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF8FF),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFBBDEFB)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.event_repeat_rounded,
                              color: Color(0xFF0288D1),
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            const Expanded(
                              child: Text(
                                'النسخة اليومية التلقائية (ملف ثابت — لا يستهلك مساحة إضافية)',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF0277BD),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _lastDailyBackupTime != null
                              ? 'آخر تحديث: ${_formatDate(_lastDailyBackupTime)}'
                              : 'لم يتم تحديثها بعد — تعمل تلقائياً مرة كل يوم',
                          style: const TextStyle(
                            fontSize: 11,
                            color: SettingsColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: _runningDailyBackup
                                ? null
                                : _runDailyBackupNow,
                            icon: _runningDailyBackup
                                ? const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.sync_rounded, size: 16),
                            label: Text(
                              _runningDailyBackup
                                  ? 'جاري التحديث...'
                                  : 'تحديث النسخة اليومية الآن',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFF0288D1),
                              side: const BorderSide(color: Color(0xFF0288D1)),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  // زرار رفع نسخة جديدة منفصلة
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _uploadingToDrive
                          ? null
                          : _createAndUploadToDrive,
                      icon: _uploadingToDrive
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.cloud_upload_rounded, size: 18),
                      label: Text(
                        _uploadingToDrive
                            ? 'جاري المزامنة...'
                            : 'مزامنة: نسخة مرقّمة جديدة + رفعها على Drive',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: SettingsColors.success,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 14,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        elevation: 0,
                        disabledBackgroundColor: SettingsColors.success
                            .withOpacity(.4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  // زرار استعادة من Drive
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _restoringFromDrive ? null : _restoreFromDrive,
                      icon: _restoringFromDrive
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.cloud_download_rounded, size: 18),
                      label: Text(
                        _restoringFromDrive
                            ? 'جاري الاستعادة...'
                            : 'استعادة نسخة من Drive',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0288D1),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 14,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        elevation: 0,
                        disabledBackgroundColor: const Color(
                          0xFF0288D1,
                        ).withOpacity(.4),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 20),
          const SettingsDivider(),
          const SizedBox(height: 20),

          // ── إجراءات محلية ────────────────────────────────────
          const SectionLabel('إجراءات النسخ الاحتياطي المحلي'),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              ActionButton(
                icon: _backingUp
                    ? Icons.hourglass_top_rounded
                    : Icons.add_circle_outline_rounded,
                label: _backingUp ? 'جاري الإنشاء...' : 'إنشاء نسخة محلية',
                color: SettingsColors.primary,
                loading: _backingUp,
                onTap: _backingUp ? null : _createBackup,
              ),
              ActionButton(
                icon: Icons.restore_rounded,
                label: 'استعادة نسخة',
                color: SettingsColors.warning,
                onTap: _restoreBackup,
              ),
              ActionButton(
                icon: Icons.download_rounded,
                label: 'تنزيل محلياً',
                color: const Color(0xFF0288D1),
                onTap: _backups.isEmpty ? null : _downloadBackup,
              ),
            ],
          ),

          // ── رسالة الحالة ──────────────────────────────────────
          if (_lastMessage != null) ...[
            const SizedBox(height: 14),
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _messageIsError
                    ? SettingsColors.danger.withOpacity(.08)
                    : SettingsColors.success.withOpacity(.08),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: _messageIsError
                      ? SettingsColors.danger.withOpacity(.2)
                      : SettingsColors.success.withOpacity(.2),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    _messageIsError
                        ? Icons.error_outline
                        : Icons.check_circle_outline,
                    color: _messageIsError
                        ? SettingsColors.danger
                        : SettingsColors.success,
                    size: 18,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _lastMessage!,
                      style: TextStyle(
                        fontSize: 12,
                        color: _messageIsError
                            ? SettingsColors.danger
                            : SettingsColors.success,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 20),
          const SettingsDivider(),
          const SizedBox(height: 20),

          // ── النسخ التلقائي ────────────────────────────────────
          const SectionLabel('النسخ الاحتياطي التلقائي'),
          const SizedBox(height: 12),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'تفعيل النسخ الاحتياطي التلقائي',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                ),
              ),
              Switch(
                value: _autoBackup,
                onChanged: (v) => setState(() => _autoBackup = v),
                activeColor: SettingsColors.primary,
              ),
            ],
          ),
          if (_autoBackup) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                FreqChip(
                  label: 'يومي',
                  value: 'daily',
                  selected: _backupFreq == 'daily',
                  onTap: () => setState(() => _backupFreq = 'daily'),
                ),
                const SizedBox(width: 8),
                FreqChip(
                  label: 'أسبوعي',
                  value: 'weekly',
                  selected: _backupFreq == 'weekly',
                  onTap: () => setState(() => _backupFreq = 'weekly'),
                ),
                const SizedBox(width: 8),
                FreqChip(
                  label: 'شهري',
                  value: 'monthly',
                  selected: _backupFreq == 'monthly',
                  onTap: () => setState(() => _backupFreq = 'monthly'),
                ),
              ],
            ),
          ],

          // ── قائمة آخر النسخ ──────────────────────────────────
          if (_backups.isNotEmpty) ...[
            const SizedBox(height: 20),
            const SettingsDivider(),
            const SizedBox(height: 16),
            const SectionLabel('آخر النسخ الاحتياطية'),
            const SizedBox(height: 10),
            ..._backups.take(3).map((b) {
              final path = b['file_path'] as String? ?? '';
              final date = _formatDate(b['created_at'] as String?);
              final hasRemote = b['remote_id'] != null;
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFD),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: SettingsColors.divider),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.storage_rounded,
                      size: 16,
                      color: SettingsColors.textSecondary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _fileName(path),
                        style: const TextStyle(
                          fontSize: 12,
                          fontFamily: 'monospace',
                          color: SettingsColors.textPrimary,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (hasRemote)
                      const Tooltip(
                        message: 'مرفوعة على Google Drive',
                        child: Icon(
                          Icons.cloud_done_rounded,
                          size: 14,
                          color: SettingsColors.success,
                        ),
                      ),
                    const SizedBox(width: 8),
                    Text(
                      date,
                      style: const TextStyle(
                        fontSize: 11,
                        color: SettingsColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}
