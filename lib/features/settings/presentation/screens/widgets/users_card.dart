import 'package:flutter/material.dart';

import '../../../../../core/di/injection.dart' as di;
import '../../../../../core/services/permissions.dart';
import '../../../../../core/services/session_service.dart';
import '../../../../../core/services/user_service.dart';
import '../../../../auth/domain/entities/user.dart';
import 'settings_shared_widgets.dart';

/// The accounts that sign in to the system: the admin and the accountant.
/// Only the admin can add one, since adding a user is adding a role.
class UsersCard extends StatefulWidget {
  const UsersCard({super.key});

  @override
  State<UsersCard> createState() => _UsersCardState();
}

class _UsersCardState extends State<UsersCard> {
  late Future<List<User>> _users;
  final _username = TextEditingController();
  final _password = TextEditingController();
  String _role = Permissions.accountant;
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _users = di.sl<UserService>().list();
  }

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final name = _username.text.trim();
    final pass = _password.text;
    if (name.isEmpty || pass.isEmpty) {
      setState(() => _error = 'اكتب اسم المستخدم وكلمة السر');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await di.sl<UserService>().add(
            username: name,
            password: pass,
            role: _role,
          );
      _username.clear();
      _password.clear();
      setState(() {
        _users = di.sl<UserService>().list();
        _saving = false;
      });
    } catch (e) {
      setState(() {
        _error = 'مش قادر أضيف المستخدم: $e';
        _saving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = di.sl<SessionService>().isAdmin;
    return SCard(
      title: 'المستخدمون',
      icon: Icons.people_outline_rounded,
      iconColor: SettingsColors.primary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FutureBuilder<List<User>>(
            future: _users,
            builder: (context, snap) {
              final users = snap.data ?? const <User>[];
              if (snap.connectionState != ConnectionState.done) {
                return const Padding(
                  padding: EdgeInsets.all(8),
                  child: Text('...', style: TextStyle(fontSize: 12)),
                );
              }
              return Column(
                children: [
                  for (final u in users)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Icon(
                            u.role == Permissions.admin
                                ? Icons.admin_panel_settings_outlined
                                : Icons.person_outline,
                            size: 18,
                            color: SettingsColors.textSecondary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              u.username,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: SettingsColors.textPrimary,
                              ),
                            ),
                          ),
                          Text(
                            Permissions.roleLabel(u.role),
                            style: const TextStyle(
                              fontSize: 12,
                              color: SettingsColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          const SettingsDivider(),
          const SizedBox(height: 12),
          if (!isAdmin)
            const Text(
              'إضافة مستخدم للمدير فقط',
              style: TextStyle(fontSize: 12, color: SettingsColors.textSecondary),
            )
          else ...[
            TextField(
              controller: _username,
              decoration: const InputDecoration(
                labelText: 'اسم المستخدم',
                isDense: true,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _password,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'كلمة السر',
                isDense: true,
              ),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: _role,
              decoration: const InputDecoration(
                labelText: 'الصلاحية',
                isDense: true,
              ),
              items: const [
                DropdownMenuItem(
                  value: Permissions.accountant,
                  child: Text('محاسب'),
                ),
                DropdownMenuItem(
                  value: Permissions.admin,
                  child: Text('مدير'),
                ),
              ],
              onChanged: (v) => setState(() => _role = v ?? Permissions.accountant),
            ),
            if (_error != null) ...[
              const SizedBox(height: 6),
              Text(
                _error!,
                style: const TextStyle(fontSize: 12, color: SettingsColors.danger),
              ),
            ],
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: FilledButton(
                onPressed: _saving ? null : _add,
                child: Text(_saving ? '...' : '+ مستخدم'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
