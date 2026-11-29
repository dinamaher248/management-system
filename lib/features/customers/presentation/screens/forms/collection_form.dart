import 'package:flutter/material.dart';

import '../../../../../core/design/design.dart';
import '../../../../../core/di/injection.dart' as di;
import '../../../../../core/presentation/account_field.dart';
import '../../../../../core/presentation/form_helpers.dart';
import '../../../../../core/services/operations_models.dart';
import '../../../../../core/services/operations_service.dart';

/// تحصيل من عميل: cash into the treasury, settles the oldest credit first.
class CollectionForm extends StatefulWidget {
  const CollectionForm({super.key, required this.customer});

  final CustomerRow customer;

  @override
  State<CollectionForm> createState() => _CollectionFormState();
}

class _CollectionFormState extends State<CollectionForm> with FormSaver {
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
    final c = widget.customer;
    return AppFormScreen(
      title: 'تحصيل من ${c.name}',
      saving: saving,
      error: error,
      onSave: () => save(
        () => di.sl<OperationsService>().collectFromCustomer(
          customerId: c.id,
          amount: numberOf(_amount),
          date: isoDate,
          notes: textOf(_notes),
          accountId: _accountId,
        ),
      ),
      fields: [
        Text(
          'الآجل المتبقي: ${Fmt.money(c.balance)}',
          style: AppType.bodyBold.copyWith(color: AppTokens.secondary),
        ),
        AppTextField(label: 'المبلغ', controller: _amount, isNumber: true),
        AccountField(label: 'استلمها', value: _accountId, onChanged: (v) => setState(() => _accountId = v)),
        AppDateField(value: date, onChanged: (d) => setState(() => date = d)),
        AppTextField(label: 'ملاحظات', controller: _notes),
      ],
    );
  }
}
