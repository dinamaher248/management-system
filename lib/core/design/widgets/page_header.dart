import 'package:flutter/material.dart';

import '../app_tokens.dart';

/// Component 3: page title row with ONE primary "+ إضافة" button.
///
/// In RTL the title sits on the right and the primary button on the far left.
/// Any other actions are secondary (outlined) and come before it in the row.
class PageHeader extends StatelessWidget {
  const PageHeader({
    super.key,
    required this.title,
    this.onAdd,
    this.addLabel = '+ إضافة',
    this.secondaryActions = const [],
  });

  final String title;
  final VoidCallback? onAdd;
  final String addLabel;

  /// Build these with [SecondaryButton].
  final List<Widget> secondaryActions;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(title, style: AppType.title)),
        for (final a in secondaryActions) ...[
          a,
          const SizedBox(width: AppTokens.s1),
        ],
        if (onAdd != null) AddButton(label: addLabel, onPressed: onAdd),
      ],
    );
  }
}

/// The one primary button of a page.
class AddButton extends StatelessWidget {
  const AddButton({super.key, this.label = '+ إضافة', required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) =>
      FilledButton(onPressed: onPressed, child: Text(label));
}

/// Every other button on a page.
class SecondaryButton extends StatelessWidget {
  const SecondaryButton({super.key, required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) =>
      OutlinedButton(onPressed: onPressed, child: Text(label));
}
