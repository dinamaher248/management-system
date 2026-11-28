import 'package:flutter_test/flutter_test.dart';

import 'package:crates_management_system/core/services/backup_service.dart';

void main() {
  test('backup files carry a running version and the schema version', () {
    final name = BackupService.versionedFileName(7, DateTime(2026, 11, 28, 16, 5));
    expect(name, 'alruya_backup_v0007_s18_20261128_1605.db');
  });
}
