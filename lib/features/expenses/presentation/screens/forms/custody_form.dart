import 'package:flutter/material.dart';

import '../../../../../core/design/design.dart';
import '../../../../../core/di/injection.dart' as di;
import '../../../../../core/presentation/form_helpers.dart';
import '../../../../../core/services/operations_service.dart';

/// عهدة: cash handed to a person (driver, worker) from the treasury.
class CustodyForm extends StatefulWidget {
  const CustodyForm({super.key});

  @override
  State<CustodyForm> createState() => _CustodyFormState();
}

class _CustodyFormState extends State<CustodyForm> with FormSaver {
  final _holder = TextEditingController();
  final _amount = TextEditingController();
  final _notes = TextEditingController();

  @override
  void dispose() {
    for (final c in [_holder, _amount, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppFormScreen(
      title: 'عهدة جديدة',
      saving: saving,
      error: error,
      onSave: () => save(
        () => di.sl<OperationsService>().giveCustody(
          holder: _holder.text,
          amount: numberOf(_amount),
          date: isoDate,
          notes: textOf(_notes),
        ),
      ),
      fields: [
        AppTextField(label: 'اسم المستلم', controller: _holder),
        AppTextField(label: 'المبلغ', controller: _amount, isNumber: true),
        AppDateField(value: date, onChanged: (d) => setState(() => date = d)),
        AppTextField(label: 'ملاحظات', controller: _notes),
      ],
    );
  }
}
