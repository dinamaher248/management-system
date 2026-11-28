import '../database/database_service.dart';

class AuditService {
  final DatabaseService _dbService;

  AuditService(this._dbService);

  Future<void> log({
    int? userId,
    required String action,
    String? oldValue,
    String? newValue,
  }) async {
    await _dbService.insert('audit_logs', {
      'user_id': userId,
      'action': action,
      'old_value': oldValue,
      'new_value': newValue,
      'timestamp': DateTime.now().toIso8601String(),
    });
  }
}
