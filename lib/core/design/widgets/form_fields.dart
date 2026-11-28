import 'package:flutter/material.dart';

import '../app_tokens.dart';
import '../fmt.dart';

/// Text / number field. With [isNumber] the thousands separators appear live.
class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.label,
    this.controller,
    this.isNumber = false,
    this.validator,
    this.onChanged,
    this.maxLines = 1,
  });

  final String label;
  final TextEditingController? controller;
  final bool isNumber;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: isNumber
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.text,
      inputFormatters: isNumber ? [ThousandsInputFormatter()] : null,
      validator: validator,
      onChanged: onChanged,
      style: AppType.body,
      decoration: InputDecoration(labelText: label),
    );
  }
}

/// Dropdown for item / customer / warehouse selection.
class AppDropdownField<T> extends StatelessWidget {
  const AppDropdownField({
    super.key,
    required this.label,
    required this.items,
    required this.onChanged,
    this.value,
    this.validator,
  });

  final String label;

  /// value -> text shown to the user.
  final Map<T, String> items;
  final T? value;
  final ValueChanged<T?> onChanged;
  final String? Function(T?)? validator;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<T>(
      key: ValueKey(value),
      initialValue: value,
      isExpanded: true,
      validator: validator,
      style: AppType.body,
      decoration: InputDecoration(labelText: label),
      items: [
        for (final e in items.entries)
          DropdownMenuItem<T>(value: e.key, child: Text(e.value)),
      ],
      onChanged: onChanged,
    );
  }
}

/// Component 4: one operation = one screen, at most 6 fields, sticky "حفظ".
///
/// Each entry in [fields] counts as one field (a Row of two inputs counts as
/// one; keep it to six entries).
/// Form shown as a window over the current page (see [showAppForm]):
/// title + close, up to 6 fields, an error line, one save button.
class AppFormScreen extends StatelessWidget {
  // Not const: the 6-field assert reads fields.length.
  // ignore: prefer_const_constructors_in_immutables
  AppFormScreen({
    super.key,
    required this.title,
    required this.fields,
    required this.onSave,
    this.saveLabel = 'حفظ',
    this.saving = false,
    this.error,
  }) : assert(fields.length <= 6, 'A form may have at most 6 fields');

  final String title;
  final List<Widget> fields;
  final VoidCallback? onSave;
  final String saveLabel;
  final bool saving;

  /// Shown in red above the save button (inside the window).
  final String? error;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTokens.card,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OverlayHeader(title: title),
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              padding: const EdgeInsets.all(AppTokens.s3),
              itemCount: fields.length,
              separatorBuilder: (_, __) => const SizedBox(height: AppTokens.s2),
              itemBuilder: (_, i) => fields[i],
            ),
          ),
          if (error != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(AppTokens.s3, 0, AppTokens.s3, AppTokens.s1),
              child: Text(error!, style: AppType.bodyBold.copyWith(color: AppTokens.danger)),
            ),
          Container(
            padding: const EdgeInsets.all(AppTokens.s2),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: AppTokens.border)),
            ),
            child: SizedBox(
              height: 48,
              child: FilledButton(
                onPressed: saving ? null : onSave,
                child: saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : Text(saveLabel),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Title bar of every overlay window: title + close (X).
class OverlayHeader extends StatelessWidget {
  const OverlayHeader({super.key, required this.title, this.actions = const []});

  final String title;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(AppTokens.s3, AppTokens.s1, AppTokens.s1, AppTokens.s1),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppTokens.border)),
      ),
      child: Row(
        children: [
          Expanded(child: Text(title, style: AppType.subtitle.copyWith(color: AppTokens.primary))),
          ...actions,
          IconButton(
            tooltip: 'إغلاق',
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ],
      ),
    );
  }
}

/// Large window over the current page (customer card, statement, settings).
class OverlayPanel extends StatelessWidget {
  const OverlayPanel({super.key, required this.title, required this.child, this.actions = const []});

  final String title;
  final Widget child;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTokens.background,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(color: AppTokens.card, child: OverlayHeader(title: title, actions: actions)),
          Expanded(child: child),
        ],
      ),
    );
  }
}

/// Shows a form over the current page. Resolves true when it saved.
Future<bool> showAppForm(BuildContext context, Widget form) async {
  final saved = await showDialog<bool>(
    context: context,
    builder: (ctx) => Dialog(
      insetPadding: const EdgeInsets.all(AppTokens.s3),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: AppTokens.borderRadius),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 560,
          maxHeight: MediaQuery.sizeOf(ctx).height * 0.9,
        ),
        child: form,
      ),
    ),
  );
  return saved ?? false;
}

/// Shows a large panel over the current page.
Future<void> showAppPanel(BuildContext context, Widget panel) {
  return showDialog<void>(
    context: context,
    builder: (ctx) {
      final size = MediaQuery.sizeOf(ctx);
      return Dialog(
        insetPadding: const EdgeInsets.all(AppTokens.s3),
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: AppTokens.borderRadius),
        child: SizedBox(
          width: size.width > 1180 ? 1100 : size.width * 0.94,
          height: size.height * 0.88,
          child: panel,
        ),
      );
    },
  );
}
