import 'package:flutter/material.dart';

import '../../../../core/design/design.dart';
import '../../../../core/di/injection.dart' as di;
import '../../../../core/presentation/form_helpers.dart';
import '../../../../core/services/operations_service.dart';

class ProductForm extends StatefulWidget {
  const ProductForm({super.key});

  @override
  State<ProductForm> createState() => _ProductFormState();
}

class _ProductFormState extends State<ProductForm> with FormSaver {
  static const _units = ['كرتون', 'كيس', 'كيلو', 'قطعة'];

  final _name = TextEditingController();
  final _min = TextEditingController();
  String _unit = _units.first;

  @override
  void dispose() {
    _name.dispose();
    _min.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppFormScreen(
      title: 'صنف جديد',
      saving: saving,
      error: error,
      onSave: () => save(
        () => di.sl<OperationsService>().addProduct(
          name: _name.text,
          unit: _unit,
          minAlert: numberOf(_min),
        ),
      ),
      fields: [
        AppTextField(label: 'اسم الصنف', controller: _name),
        AppDropdownField<String>(
          label: 'الوحدة',
          value: _unit,
          items: {for (final u in _units) u: u},
          onChanged: (v) => setState(() => _unit = v ?? _units.first),
        ),
        AppTextField(label: 'حد التنبيه', controller: _min, isNumber: true),
      ],
    );
  }
}
