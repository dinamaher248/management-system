import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../design/app_tokens.dart';
import '../design/fmt.dart';
import '../design/widgets/form_fields.dart';
import '../services/operations_service.dart';

/// Opens a form over the current page; returns true if it saved.
Future<bool> openForm(BuildContext context, Widget form) => showAppForm(context, form);

/// Opens a large window (card, statement) over the current page.
Future<void> openPanel(BuildContext context, Widget panel) => showAppPanel(context, panel);

void showMessage(BuildContext context, String text, {bool error = false}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(text),
      backgroundColor: error ? AppTokens.danger : AppTokens.success,
    ),
  );
}

/// Shared save flow for every form: one tap, errors shown in Arabic,
/// closes with `true` on success.
mixin FormSaver<T extends StatefulWidget> on State<T> {
  bool saving = false;

  /// Shown inside the form window (the page's snackbars sit behind it).
  String? error;
  DateTime date = AppConfig.defaultOperationDate();

  String get isoDate => AppConfig.isoDate(date);

  /// Reads a number typed with thousands separators; empty = 0.
  double numberOf(TextEditingController c) => Fmt.parse(c.text) ?? 0;

  String? textOf(TextEditingController c) {
    final t = c.text.trim();
    return t.isEmpty ? null : t;
  }

  Future<void> save(Future<void> Function() action, {String done = 'تم الحفظ'}) async {
    if (saving) return;
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await action();
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop(true);
      messenger.showSnackBar(
        SnackBar(content: Text(done), backgroundColor: AppTokens.success),
      );
    } on OperationException catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (e) {
      if (mounted) setState(() => error = 'تعذر الحفظ: $e');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }
}

/// Throws if a dropdown was left empty.
T requireValue<T>(T? value, String message) {
  if (value == null) throw OperationException(message);
  return value;
}
