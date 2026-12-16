import 'package:flutter/material.dart';

import '../../../../core/design/design.dart';
import '../../../../core/di/injection.dart' as di;
import '../../../../core/presentation/form_helpers.dart';
import '../../../../core/services/operations_models.dart';
import '../../../../core/services/operations_service.dart';

class ProductForm extends StatefulWidget {
  const ProductForm({super.key, this.product});

  final StockRow? product;

  @override
  State<ProductForm> createState() => _ProductFormState();
}

class _ProductFormState extends State<ProductForm> with FormSaver {
  static const _units = ['كرتون', 'كيس', 'كيلو', 'قطعة'];

  final _name = TextEditingController();
  final _color = TextEditingController();
  final _size = TextEditingController();
  final _min = TextEditingController();
  late final List<String> _unitOptions;
  late String _unit;

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    final units = List<String>.from(_units);
    if (p != null) {
      _name.text = p.name;
      _color.text = p.color;
      _size.text = p.size;
      _min.text = Fmt.qty(p.minAlert);
      final u = p.unit.trim();
      if (u.isNotEmpty && !units.contains(u)) {
        units.add(u);
      }
      _unit = u.isNotEmpty ? u : _units.first;
    } else {
      _unit = _units.first;
    }
    _unitOptions = units;
  }

  @override
  void dispose() {
    for (final c in [_name, _color, _size, _min]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    return AppFormScreen(
      title: p == null ? 'صنف جديد' : 'تعديل الصنف',
      saving: saving,
      error: error,
      onSave: () => save(() {
        final ops = di.sl<OperationsService>();
        if (p == null) {
          return ops.addProduct(
            name: _name.text,
            unit: _unit,
            minAlert: numberOf(_min),
            color: _color.text,
            size: _size.text,
          );
        }
        return ops.updateProduct(
          id: p.productId,
          name: _name.text,
          unit: _unit,
          minAlert: numberOf(_min),
          color: _color.text,
          size: _size.text,
        );
      }),
      fields: [
        AppTextField(label: 'اسم الصنف', controller: _name),
        Row(
          children: [
            Expanded(child: AppTextField(label: 'اللون (اختياري)', controller: _color)),
            const SizedBox(width: AppTokens.s2),
            Expanded(child: AppTextField(label: 'المقاس (اختياري)', controller: _size)),
          ],
        ),
        AppDropdownField<String>(
          label: 'الوحدة',
          value: _unit,
          items: {for (final u in _unitOptions) u: u},
          onChanged: (v) => setState(() => _unit = v ?? _unitOptions.first),
        ),
        AppTextField(label: 'حد التنبيه', controller: _min, isNumber: true),
      ],
    );
  }
}
