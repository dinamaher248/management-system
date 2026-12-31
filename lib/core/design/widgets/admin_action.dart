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

/// The cancel icon that sits next to the edit action: it reverses the
/// operation instead of changing it. Admin only; for anyone else it stays on
/// screen, greyed out, with the reason on hover.
class ReverseIconButton extends StatelessWidget {
  const ReverseIconButton({
    super.key,
    required this.allowed,
    required this.onPressed,
    this.permission = AppPermission.reverseTransactions,
  });

  final bool allowed;
  final VoidCallback onPressed;
  final AppPermission permission;

  @override
  Widget build(BuildContext context) {
    if (allowed) {
      return IconButton(
        tooltip: 'إلغاء العملية',
        icon: const Icon(Icons.undo, size: 20, color: AppTokens.danger),
        visualDensity: VisualDensity.compact,
        onPressed: onPressed,
      );
    }
    return Tooltip(
      message: Permissions.denialReason(permission),
      child: IconButton(
        icon: const Icon(Icons.lock_outline, size: 18, color: AppTokens.secondary),
        visualDensity: VisualDensity.compact,
        onPressed: null,
      ),
    );
  }
}

/// Asks why, then runs the reversal. The reason is optional but kept on the
/// record with the name of whoever cancelled.
Future<void> confirmReverse(
  BuildContext context, {
  required String what,
  required Future<void> Function(String? reason) onConfirm,
}) async {
  final controller = TextEditingController();
  final ok = await showDialog<bool>(
    context: context,
    builder: (dCtx) => AlertDialog(
      title: Text('إلغاء $what'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'العملية تفضل في السجل كملغاة، وأثرها على المخزن والخزينة والأرصدة يرجع زي ما كان.',
            style: AppType.body,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: controller,
            decoration: const InputDecoration(labelText: 'سبب الإلغاء (اختياري)'),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dCtx).pop(false),
          child: const Text('رجوع'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppTokens.danger),
          onPressed: () => Navigator.of(dCtx).pop(true),
          child: const Text('إلغاء العملية'),
        ),
      ],
    ),
  );
  if (ok != true) return;
  final reason = controller.text.trim();
  await onConfirm(reason.isEmpty ? null : reason);
}
