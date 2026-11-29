import 'package:flutter/material.dart';

import '../../../../../core/design/design.dart';
import '../../../../../core/di/injection.dart' as di;
import '../../../../../core/presentation/account_field.dart';
import '../../../../../core/presentation/form_helpers.dart';
import '../../../../../core/services/operations_models.dart';
import '../../../../../core/services/operations_service.dart';

/// سداد مورد: cash out of the treasury, lowers what we owe.
class SupplierPaymentForm extends StatefulWidget {
  const SupplierPaymentForm({super.key, required this.suppliers, this.initial});

  final List<SupplierRow> suppliers;
  final SupplierRow? initial;

  @override
  State<SupplierPaymentForm> createState() => _SupplierPaymentFormState();
}

class _SupplierPaymentFormState extends State<SupplierPaymentForm> with FormSaver {
  int? _supplierId;
  int _accountId = 1;
  final _amount = TextEditingController();
  final _notes = TextEditingController();

  @override
  void initState() {
    super.initState();
    _supplierId = widget.initial?.id;
  }

  @override
  void dispose() {
    _amount.dispose();
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selected = widget.suppliers.where((s) => s.id == _supplierId).firstOrNull;
    return AppFormScreen(
      title: 'سداد مورد',
      saving: saving,
      error: error,
      onSave: () => save(
        () => di.sl<OperationsService>().paySupplier(
          supplierId: requireValue(_supplierId, 'اختر المورد'),
          amount: numberOf(_amount),
          date: isoDate,
          notes: textOf(_notes),
          accountId: _accountId,
        ),
      ),
      fields: [
        AppDropdownField<int>(
          label: 'المورد',
          value: _supplierId,
          items: {for (final s in widget.suppliers) s.id: s.name},
          onChanged: (v) => setState(() => _supplierId = v),
        ),
        if (selected != null)
          Text(
            selected.balance >= 0
                ? 'علينا للمورد: ${Fmt.money(selected.balance)}'
                : 'المورد مدين لنا: ${Fmt.money(-selected.balance)}',
            style: AppType.bodyBold.copyWith(
              color: selected.balance >= 0 ? AppTokens.danger : AppTokens.success,
            ),
          ),
        AppTextField(label: 'المبلغ', controller: _amount, isNumber: true),
        AccountField(label: 'من حساب', value: _accountId, onChanged: (v) => setState(() => _accountId = v)),
        AppDateField(value: date, onChanged: (d) => setState(() => date = d)),
        AppTextField(label: 'ملاحظات', controller: _notes),
      ],
    );
  }
}
