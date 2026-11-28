class User {
  final int id;
  final String username;
  final String passwordHash;
  final String role;
  final String createdAt;

  User({
    required this.id,
    required this.username,
    required this.passwordHash,
    required this.role,
    required this.createdAt,
  });
}
