import 'package:flutter/foundation.dart';

import '../../features/auth/domain/entities/user.dart';
import 'permissions.dart';

/// Who is signed in on this machine.
///
/// The app runs on a desktop with its database file on the same disk, so this
/// decides what the screens offer; it does not lock the data file itself.
class SessionService extends ChangeNotifier {
  User? _user;

  User? get user => _user;
  String? get role => _user?.role;
  String get userName => _user?.username ?? '';
  bool get isSignedIn => _user != null;
  bool get isAdmin => Permissions.isAdmin(role);
  String get roleLabel => Permissions.roleLabel(role);

  /// Whether the signed-in user may do [permission].
  bool can(AppPermission permission) => Permissions.allows(role, permission);

  void signIn(User user) {
    _user = user;
    notifyListeners();
  }

  void signOut() {
    _user = null;
    notifyListeners();
  }
}
