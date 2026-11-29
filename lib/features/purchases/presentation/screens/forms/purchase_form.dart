import 'package:flutter/material.dart';

import '../../../../../core/design/design.dart';
import '../../../../../core/di/injection.dart' as di;
import '../../../../../core/presentation/account_field.dart';
import '../../../../../core/presentation/form_helpers.dart';
import '../../../../../core/services/operations_models.dart';
import '../../../../../core/services/operations_service.dart';

/// فاتورة شراء: one product into the main warehouse.
class PurchaseForm extends StatefulWidget {
  const PurchaseForm({super.key, required this.suppliers, required this.products});

  final List<SupplierRow> suppliers;
  final List<OptionItem> products;

  @override
  State<PurchaseForm> createState() => _PurchaseFormState();
}

class _PurchaseFormState extends State<PurchaseForm> with FormSaver {
  int? _supplierId;
  int? _productId;
  int _accountId = 1;
  final _qty = TextEditingController();
  final _cost = TextEditingController();
  final _paid = TextEditingController();
  final _notes = TextEditingController();

  @override
  void dispose() {
    for (final c in [_qty, _cost, _paid, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  double get _total => numberOf(_qty) * numberOf(_cost);

  @override
  Widget build(BuildContext context) {
    return AppFormScreen(
      title: 'فاتورة شراء',
      saving: saving,
      error: error,
      onSave: () => save(
        () => di.sl<OperationsService>().addPurchase(
          supplierId: requireValue(_supplierId, 'اختر المورد'),
          productId: requireValue(_productId, 'اختر الصنف'),
          quantity: numberOf(_qty),
          unitCost: numberOf(_cost),
          paid: numberOf(_paid),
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
        AppDropdownField<int>(
          label: 'الصنف',
          value: _productId,
          items: {for (final p in widget.products) p.id: p.name},
          onChanged: (v) => setState(() => _productId = v),
        ),
        Row(
          children: [
            Expanded(
              child: AppTextField(
                label: 'الكمية',
                controller: _qty,
                isNumber: true,
                onChanged: (_) => setState(() {}),
              ),
            ),
            const SizedBox(width: AppTokens.s2),
            Expanded(
              child: AppTextField(
                label: 'سعر الوحدة',
                controller: _cost,
                isNumber: true,
                onChanged: (_) => setState(() {}),
              ),
            ),
          ],
        ),
        FieldPair(
          AppTextField(
            label: 'المدفوع الآن (الإجمالي ${Fmt.money(_total)})',
            controller: _paid,
            isNumber: true,
          ),
          AccountField(value: _accountId, onChanged: (v) => setState(() => _accountId = v)),
        ),
        AppDateField(value: date, onChanged: (d) => setState(() => date = d)),
        AppTextField(label: 'ملاحظات', controller: _notes),
      ],
    );
  }
}
