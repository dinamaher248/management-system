import '../../../../core/utils/hash_utils.dart';
import '../../domain/entities/user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_local_datasource.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthLocalDataSource datasource;
  AuthRepositoryImpl(this.datasource);

  @override
  Future<User?> getUserByUsername(String username) =>
      datasource.getUserByUsername(username);

  @override
  Future<bool> verifyCredentials(String username, String password) async {
    final user = await datasource.getUserByUsername(username);
    if (user == null) return false;
    final hashed = HashUtils.sha256Hash(password);
    return hashed == user.passwordHash;
  }
}
