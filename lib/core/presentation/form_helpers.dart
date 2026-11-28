import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../design/app_tokens.dart';
import '../design/fmt.dart';
import '../services/operations_service.dart';

/// Opens a form screen; returns true if it saved.
Future<bool> openForm(BuildContext context, Widget form) async {
  final saved = await Navigator.of(context).push<bool>(
    MaterialPageRoute(builder: (_) => form),
  );
  return saved ?? false;
}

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
    setState(() => saving = true);
    try {
      await action();
      if (!mounted) return;
      showMessage(context, done);
      Navigator.of(context).pop(true);
    } on OperationException catch (e) {
      if (mounted) showMessage(context, e.message, error: true);
    } catch (e) {
      if (mounted) showMessage(context, 'تعذر الحفظ: $e', error: true);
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
