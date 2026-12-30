import 'package:flutter/material.dart';

import '../../../../../core/design/design.dart';
import '../../../../../core/di/injection.dart' as di;
import '../../../../../core/presentation/form_helpers.dart';
import '../../../../../core/services/operations_service.dart';
import '../../../../../core/services/permissions.dart';
import '../../../../../core/services/session_service.dart';

class CustomerForm extends StatefulWidget {
  const CustomerForm({super.key});

  @override
  State<CustomerForm> createState() => _CustomerFormState();
}

class _CustomerFormState extends State<CustomerForm> with FormSaver {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _opening = TextEditingController();

  @override
  void dispose() {
    for (final c in [_name, _phone, _address, _opening]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppFormScreen(
      title: 'عميل جديد',
      saving: saving,
      error: error,
      onSave: () => save(
        () => di.sl<OperationsService>().addCustomer(
          name: _name.text,
          phone: textOf(_phone),
          address: textOf(_address),
          openingDebt: numberOf(_opening),
        ),
      ),
      fields: [
        AppTextField(label: 'اسم العميل', controller: _name),
        AppTextField(label: 'الهاتف', controller: _phone),
        AppTextField(label: 'العنوان', controller: _address),
        if (di.sl<SessionService>().can(AppPermission.correctBalances))
          AppTextField(label: 'آجل سابق (رصيد افتتاحي)', controller: _opening, isNumber: true)
        else
          const AdminOnlyNote(permission: AppPermission.correctBalances),
      ],
    );
  }
}
