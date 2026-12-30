import 'package:flutter/material.dart';

import '../../../../../core/design/design.dart';
import '../../../../../core/di/injection.dart' as di;
import '../../../../../core/presentation/form_helpers.dart';
import '../../../../../core/services/operations_service.dart';
import '../../../../../core/services/permissions.dart';
import '../../../../../core/services/session_service.dart';

/// مورد جديد. The opening balance can be in either direction.
class SupplierForm extends StatefulWidget {
  const SupplierForm({super.key});

  @override
  State<SupplierForm> createState() => _SupplierFormState();
}

class _SupplierFormState extends State<SupplierForm> with FormSaver {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _balance = TextEditingController();
  final _notes = TextEditingController();

  /// true = we owe the supplier; false = the supplier owes us (negative).
  bool _weOwe = true;

  @override
  void dispose() {
    for (final c in [_name, _phone, _balance, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppFormScreen(
      title: 'مورد جديد',
      saving: saving,
      error: error,
      onSave: () => save(() async {
        final amount = numberOf(_balance);
        await di.sl<OperationsService>().addSupplier(
          name: _name.text,
          phone: textOf(_phone),
          openingBalance: _weOwe ? amount : -amount,
          notes: textOf(_notes),
        );
      }),
      fields: [
        AppTextField(label: 'اسم المورد', controller: _name),
        AppTextField(label: 'الهاتف', controller: _phone),
        if (di.sl<SessionService>().can(AppPermission.correctBalances)) ...[
          AppTextField(label: 'الرصيد الافتتاحي', controller: _balance, isNumber: true),
          AppDropdownField<bool>(
            label: 'نوع الرصيد',
            value: _weOwe,
            items: const {true: 'علينا للمورد', false: 'المورد مدين لنا'},
            onChanged: (v) => setState(() => _weOwe = v ?? true),
          ),
        ] else
          const AdminOnlyNote(permission: AppPermission.correctBalances),
        AppTextField(label: 'ملاحظات', controller: _notes),
      ],
    );
  }
}
