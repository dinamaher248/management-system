/// What each kind of user may do.
///
/// The client asked for two users: an admin (him) who runs the system, and an
/// accountant who does the day-to-day work. Returns, corrections to a
/// customer's or supplier's balance, and reversing a transaction are the
/// admin's alone.
enum AppPermission { manageReturns, correctBalances, reverseTransactions }

class Permissions {
  const Permissions._();

  static const String admin = 'admin';
  static const String accountant = 'accountant';

  static bool isAdmin(String? role) => role == admin;

  /// Admin: everything. Anyone else (the accountant, or nobody signed in):
  /// the day-to-day work only.
  static bool allows(String? role, AppPermission permission) => switch (permission) {
        AppPermission.manageReturns ||
        AppPermission.correctBalances ||
        AppPermission.reverseTransactions =>
          isAdmin(role),
      };

  /// The role as the user sees it on screen.
  static String roleLabel(String? role) => switch (role) {
        admin => 'مدير',
        accountant => 'محاسب',
        _ => 'مستخدم',
      };

  /// Why the action is not available, shown on the disabled button.
  static String denialReason(AppPermission permission) => switch (permission) {
        AppPermission.manageReturns => 'تسجيل المرتجعات للمدير فقط',
        AppPermission.correctBalances => 'تعديل الأرصدة للمدير فقط',
        AppPermission.reverseTransactions => 'إلغاء عملية مسجّلة للمدير فقط',
      };
}
