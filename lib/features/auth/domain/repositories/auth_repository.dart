import '../entities/user.dart';

abstract class AuthRepository {
  Future<User?> getUserByUsername(String username);
  Future<bool> verifyCredentials(String username, String password);
}
