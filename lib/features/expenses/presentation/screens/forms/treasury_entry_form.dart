import 'package:flutter/material.dart';

import '../../../../../core/design/design.dart';
import '../../../../../core/di/injection.dart' as di;
import '../../../../../core/presentation/account_field.dart';
import '../../../../../core/presentation/form_helpers.dart';
import '../../../../../core/services/operations_service.dart';

/// إيداع أو سحب من حساب (الخزنة أو شخص أو محفظة). الرصيد الافتتاحي
/// للخزنة إيداع بتاريخ يوم الافتتاح.
class TreasuryEntryForm extends StatefulWidget {
  const TreasuryEntryForm({super.key});

  @override
  State<TreasuryEntryForm> createState() => _TreasuryEntryFormState();
}

class _TreasuryEntryFormState extends State<TreasuryEntryForm> with FormSaver {
  bool _deposit = true;
  int _accountId = 1;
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
      title: 'إيداع / سحب',
      saving: saving,
      error: error,
      onSave: () => save(
        () => di.sl<OperationsService>().addTreasuryEntry(
          deposit: _deposit,
          amount: numberOf(_amount),
          date: isoDate,
          notes: textOf(_notes),
          accountId: _accountId,
        ),
      ),
      fields: [
        AppDropdownField<bool>(
          label: 'النوع',
          value: _deposit,
          items: const {true: 'إيداع', false: 'سحب'},
          onChanged: (v) => setState(() => _deposit = v ?? true),
        ),
        AppTextField(label: 'المبلغ', controller: _amount, isNumber: true),
        AccountField(label: 'الحساب', value: _accountId, onChanged: (v) => setState(() => _accountId = v)),
        AppDateField(value: date, onChanged: (d) => setState(() => date = d)),
        AppTextField(label: 'البيان', controller: _notes),
      ],
    );
  }
}
