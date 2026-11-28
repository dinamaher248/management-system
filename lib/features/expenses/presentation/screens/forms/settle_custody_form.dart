import 'package:flutter/material.dart';

import '../../../../../core/design/design.dart';
import '../../../../../core/di/injection.dart' as di;
import '../../../../../core/presentation/form_helpers.dart';
import '../../../../../core/services/operations_models.dart';
import '../../../../../core/services/operations_service.dart';

/// تسوية عهدة: the cash handed back returns to the treasury; the rest is
/// recorded as an expense.
class SettleCustodyForm extends StatefulWidget {
  const SettleCustodyForm({super.key, required this.custody});

  final CustodyRow custody;

  @override
  State<SettleCustodyForm> createState() => _SettleCustodyFormState();
}

class _SettleCustodyFormState extends State<SettleCustodyForm> with FormSaver {
  final _returned = TextEditingController();

  @override
  void dispose() {
    _returned.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.custody;
    final spent = c.amount - numberOf(_returned);
    return AppFormScreen(
      title: 'تسوية عهدة ${c.holder}',
      saving: saving,
      error: error,
      onSave: () => save(
        () => di.sl<OperationsService>().settleCustody(
          custodyId: c.id,
          returned: numberOf(_returned),
          date: isoDate,
        ),
      ),
      fields: [
        Text('قيمة العهدة: ${Fmt.money(c.amount)}', style: AppType.bodyBold),
        AppTextField(
          label: 'المبلغ المرتجع نقداً',
          controller: _returned,
          isNumber: true,
          onChanged: (_) => setState(() {}),
        ),
        Text(
          'يسجل كمصروف: ${Fmt.money(spent < 0 ? 0 : spent)}',
          style: AppType.body.copyWith(color: AppTokens.danger),
        ),
        AppDateField(value: date, onChanged: (d) => setState(() => date = d)),
      ],
    );
  }
}
