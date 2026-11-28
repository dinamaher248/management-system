import '../../../../core/database/database_service.dart';
import '../../domain/entities/user.dart';

class AuthLocalDataSource {
  final DatabaseService db;
  AuthLocalDataSource(this.db);

  Future<User?> getUserByUsername(String username) async {
    final res = await db.query('SELECT * FROM users WHERE username = ?', [
      username,
    ]);
    if (res.isNotEmpty) {
      final row = res.first;
      return User(
        id: row['id'] as int,
        username: row['username'] as String,
        passwordHash: row['password_hash'] as String,
        role: row['role'] as String,
        createdAt: row['created_at'] as String,
      );
    }
    return null;
  }
}
