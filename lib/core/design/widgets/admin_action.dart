import 'package:flutter/material.dart';

import '../../services/permissions.dart';
import '../app_tokens.dart';
import 'page_header.dart';

/// A secondary button that only the admin may use.
///
/// For everyone else it stays on screen, disabled, with the reason on hover,
/// so the action is visible but clearly not theirs.
class AdminOnlyButton extends StatelessWidget {
  const AdminOnlyButton({
    super.key,
    required this.label,
    required this.allowed,
    required this.onPressed,
    this.permission = AppPermission.manageReturns,
  });

  final String label;
  final bool allowed;
  final VoidCallback onPressed;
  final AppPermission permission;

  @override
  Widget build(BuildContext context) {
    if (allowed) return SecondaryButton(label: label, onPressed: onPressed);
    final reason = Permissions.denialReason(permission);
    return Tooltip(
      message: reason,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SecondaryButton(label: label, onPressed: null),
          const SizedBox(width: 4),
          Icon(Icons.lock_outline, size: 14, color: AppTokens.secondary),
        ],
      ),
    );
  }
}

/// Shown in place of a field the accountant may not set, with the reason.
class AdminOnlyNote extends StatelessWidget {
  const AdminOnlyNote({super.key, required this.permission});

  final AppPermission permission;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(Icons.lock_outline, size: 16, color: AppTokens.secondary),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            '${Permissions.denialReason(permission)} — يُسجَّل من حساب المدير',
            style: AppType.secondary,
          ),
        ),
      ],
    );
  }
}
