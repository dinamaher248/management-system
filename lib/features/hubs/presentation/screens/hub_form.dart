import 'package:flutter/material.dart';

import '../../../../core/design/design.dart';
import '../../../../core/di/injection.dart' as di;
import '../../../../core/presentation/account_field.dart';
import '../../../../core/presentation/form_helpers.dart';
import '../../../../core/services/operations_service.dart';

/// مخزن جديد — a warehouse or a car (سيارة), each with its own stock.
class HubForm extends StatefulWidget {
  const HubForm({super.key});

  @override
  State<HubForm> createState() => _HubFormState();
}

class _HubFormState extends State<HubForm> with FormSaver {
  final _name = TextEditingController();
  final _description = TextEditingController();
  String _type = 'warehouse';

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppFormScreen(
      title: 'مخزن جديد',
      saving: saving,
      error: error,
      onSave: () => save(
        () => di.sl<OperationsService>().addHub(
          name: _name.text,
          hubType: _type,
          description: textOf(_description),
        ),
      ),
      fields: [
        AppTextField(label: 'اسم المخزن', controller: _name),
        FieldPair(
          AppDropdownField<String>(
            label: 'النوع',
            value: _type,
            items: const {'warehouse': 'مخزن', 'vehicle': 'سيارة'},
            onChanged: (v) => setState(() => _type = v ?? 'warehouse'),
          ),
          AppTextField(label: 'وصف (اختياري)', controller: _description),
        ),
      ],
    );
  }
}
