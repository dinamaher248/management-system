import 'package:flutter/material.dart';

import '../design/design.dart';
import '../di/injection.dart' as di;
import '../services/operations_models.dart';
import '../services/operations_service.dart';

/// Picks the cash account the money goes through: الخزنة, a person holding
/// custody, or a wallet. Loads the accounts itself; الخزنة (1) is the default.
class AccountField extends StatefulWidget {
  const AccountField({
    super.key,
    required this.value,
    required this.onChanged,
    this.label = 'من / إلى حساب',
  });

  final int value;
  final ValueChanged<int> onChanged;
  final String label;

  @override
  State<AccountField> createState() => _AccountFieldState();
}

class _AccountFieldState extends State<AccountField> {
  List<OptionItem> _accounts = const [OptionItem(1, 'الخزنة')];

  @override
  void initState() {
    super.initState();
    di.sl<OperationsService>().accountOptions().then((list) {
      if (mounted && list.isNotEmpty) setState(() => _accounts = list);
    });
  }

  @override
  Widget build(BuildContext context) {
    final items = {for (final a in _accounts) a.id: a.name};
    return AppDropdownField<int>(
      label: widget.label,
      value: items.containsKey(widget.value) ? widget.value : null,
      items: items,
      onChanged: (v) {
        if (v != null) widget.onChanged(v);
      },
    );
  }
}

/// Two fields side by side in one form row (keeps forms at ≤ 6 rows).
class FieldPair extends StatelessWidget {
  const FieldPair(this.first, this.second, {super.key});
  final Widget first;
  final Widget second;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: first),
        const SizedBox(width: AppTokens.s2),
        Expanded(child: second),
      ],
    );
  }
}
