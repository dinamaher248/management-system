import 'package:flutter/material.dart';

import '../../../../../core/design/design.dart';
import '../../../../../core/di/injection.dart' as di;
import '../../../../../core/presentation/account_field.dart';
import '../../../../../core/presentation/form_helpers.dart';
import '../../../../../core/services/operations_service.dart';

/// تحويل بين الحسابات: custody from الخزنة to a person, or cash handed back.
/// The treasury total stays the same.
class TransferForm extends StatefulWidget {
  const TransferForm({super.key, this.fromAccountId = 1, this.toAccountId});

  final int fromAccountId;
  final int? toAccountId;

  @override
  State<TransferForm> createState() => _TransferFormState();
}

class _TransferFormState extends State<TransferForm> with FormSaver {
  late int _from = widget.fromAccountId;
  late int _to = widget.toAccountId ?? 0;
  final _amount = TextEditingController();
  final _notes = TextEditingController();

  @override
  void dispose() {
    _amount.dispose();
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppFormScreen(
      title: 'تحويل بين الحسابات',
      saving: saving,
      error: error,
      onSave: () => save(
        () => di.sl<OperationsService>().transferCash(
          fromAccountId: _from,
          toAccountId: requireValue(_to == 0 ? null : _to, 'اختر الحساب المحوَّل إليه'),
          amount: numberOf(_amount),
          date: isoDate,
          notes: textOf(_notes),
        ),
      ),
      fields: [
        FieldPair(
          AccountField(label: 'من', value: _from, onChanged: (v) => setState(() => _from = v)),
          AccountField(label: 'إلى', value: _to, onChanged: (v) => setState(() => _to = v)),
        ),
        AppTextField(label: 'المبلغ', controller: _amount, isNumber: true),
        AppDateField(value: date, onChanged: (d) => setState(() => date = d)),
        AppTextField(label: 'البيان', controller: _notes),
      ],
    );
  }
}
