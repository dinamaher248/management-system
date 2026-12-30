import 'package:flutter_test/flutter_test.dart';

import 'package:crates_management_system/core/services/permissions.dart';
import 'package:crates_management_system/core/services/session_service.dart';
import 'package:crates_management_system/features/auth/domain/entities/user.dart';

User _user(String role, {String name = 'u'}) => User(
      id: 1,
      username: name,
      passwordHash: 'x',
      role: role,
      createdAt: '2026-12-30',
    );

void main() {
  group('Permissions', () {
    test('the admin may do the restricted work', () {
      for (final p in AppPermission.values) {
        expect(Permissions.allows(Permissions.admin, p), isTrue);
      }
    });

    test('the accountant may not manage returns, correct balances or reverse', () {
      expect(
        Permissions.allows(Permissions.accountant, AppPermission.manageReturns),
        isFalse,
      );
      expect(
        Permissions.allows(
          Permissions.accountant,
          AppPermission.correctBalances,
        ),
        isFalse,
      );
      expect(
        Permissions.allows(
          Permissions.accountant,
          AppPermission.reverseTransactions,
        ),
        isFalse,
      );
    });

    test('nobody signed in is treated as an accountant', () {
      expect(Permissions.allows(null, AppPermission.manageReturns), isFalse);
      expect(Permissions.isAdmin(null), isFalse);
    });

    test('roles read in Arabic on screen', () {
      expect(Permissions.roleLabel(Permissions.admin), 'مدير');
      expect(Permissions.roleLabel(Permissions.accountant), 'محاسب');
      expect(Permissions.roleLabel('something-else'), 'مستخدم');
    });

    test('every restricted action explains itself', () {
      for (final p in AppPermission.values) {
        expect(Permissions.denialReason(p), isNotEmpty);
      }
    });
  });

  group('SessionService', () {
    test('starts signed out and not admin', () {
      final session = SessionService();
      expect(session.isSignedIn, isFalse);
      expect(session.isAdmin, isFalse);
      expect(session.can(AppPermission.manageReturns), isFalse);
    });

    test('signing in as admin unlocks the restricted work', () {
      final session = SessionService()..signIn(_user(Permissions.admin));
      expect(session.isSignedIn, isTrue);
      expect(session.isAdmin, isTrue);
      expect(session.roleLabel, 'مدير');
      expect(session.can(AppPermission.correctBalances), isTrue);
    });

    test('signing in as the accountant keeps the restricted work off', () {
      final session = SessionService()..signIn(_user(Permissions.accountant));
      expect(session.isAdmin, isFalse);
      expect(session.roleLabel, 'محاسب');
      expect(session.can(AppPermission.manageReturns), isFalse);
    });

    test('signing out drops the role again', () {
      final session = SessionService()..signIn(_user(Permissions.admin));
      session.signOut();
      expect(session.isSignedIn, isFalse);
      expect(session.can(AppPermission.manageReturns), isFalse);
    });

    test('listeners hear about a sign in and a sign out', () {
      final session = SessionService();
      var heard = 0;
      session.addListener(() => heard++);
      session.signIn(_user(Permissions.admin));
      session.signOut();
      expect(heard, 2);
    });
  });
}
