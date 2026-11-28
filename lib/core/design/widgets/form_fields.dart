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
  }) : assert(fields.length <= 6, 'A form may have at most 6 fields');

  final String title;
  final List<Widget> fields;
  final VoidCallback? onSave;
  final String saveLabel;
  final bool saving;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView.separated(
            padding: const EdgeInsets.all(AppTokens.s3),
            itemCount: fields.length,
            separatorBuilder: (_, __) => const SizedBox(height: AppTokens.s2),
            itemBuilder: (_, i) => fields[i],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.all(AppTokens.s2),
          decoration: const BoxDecoration(
            color: AppTokens.card,
            border: Border(top: BorderSide(color: AppTokens.border)),
          ),
          child: Align(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton(
                  onPressed: saving ? null : onSave,
                  child: saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(saveLabel),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
