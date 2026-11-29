import 'package:flutter/material.dart';

import '../../../../../core/design/design.dart';
import '../../../../../core/di/injection.dart' as di;
import '../../../../../core/presentation/form_helpers.dart';
import '../../../../../core/services/operations_service.dart';

/// حساب نقدي جديد: a person holding custody (e.g. أحمد) or a wallet.
class CashAccountForm extends StatefulWidget {
  const CashAccountForm({super.key});

  @override
  State<CashAccountForm> createState() => _CashAccountFormState();
}

class _CashAccountFormState extends State<CashAccountForm> with FormSaver {
  final _name = TextEditingController();
  String _kind = 'person';

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppFormScreen(
      title: 'حساب جديد',
      saving: saving,
      error: error,
      onSave: () => save(
        () => di.sl<OperationsService>().addCashAccount(name: _name.text, kind: _kind),
      ),
      fields: [
        AppTextField(label: 'الاسم (شخص أو محفظة)', controller: _name),
        AppDropdownField<String>(
          label: 'النوع',
          value: _kind,
          items: const {'person': 'عهدة شخص', 'wallet': 'محفظة'},
          onChanged: (v) => setState(() => _kind = v ?? 'person'),
        ),
        Text(
          'الرصيد يتحسب من التحويلات والعمليات اللي بتتسجل على الحساب. '
          'لتسليم عهدة: "تحويل" من الخزنة للشخص.',
          style: AppType.secondary,
        ),
      ],
    );
  }
}
