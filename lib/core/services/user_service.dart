import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../../features/auth/domain/entities/user.dart';
import '../database/database_service.dart';

/// The accounts that can sign in on this machine: the admin and the
/// accountant the client asked for.
class UserService {
  UserService(this._db);

  final DatabaseService _db;

  Future<List<User>> list() async {
    final rows = await _db.query('SELECT * FROM users ORDER BY id');
    return [
      for (final r in rows)
        User(
          id: r['id'] as int,
          username: r['username'] as String,
          passwordHash: r['password_hash'] as String,
          role: r['role'] as String,
          createdAt: r['created_at'] as String,
        ),
    ];
  }

  /// Adds an account. The password is stored as a SHA-256 hash, the same way
  /// the default admin is stored, so signing in works the same for both.
  Future<int> add({
    required String username,
    required String password,
    required String role,
  }) async {
    final hash = sha256.convert(utf8.encode(password)).toString();
    return _db.insert('users', {
      'username': username.trim(),
      'password_hash': hash,
      'role': role,
      'created_at': DateTime.now().toIso8601String(),
    });
  }
}
