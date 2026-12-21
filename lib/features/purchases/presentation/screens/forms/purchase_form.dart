import 'package:flutter/material.dart';

import '../../../../../core/design/design.dart';
import '../../../../../core/di/injection.dart' as di;
import '../../../../../core/presentation/account_field.dart';
import '../../../../../core/presentation/form_helpers.dart';
import '../../../../../core/services/operations_models.dart';
import '../../../../../core/services/operations_service.dart';

/// فاتورة شراء: one product into the picked hub, with the payment method.
class PurchaseForm extends StatefulWidget {
  const PurchaseForm({
    super.key,
    required this.suppliers,
    required this.products,
    this.hubs = const [],
  });

  final List<SupplierRow> suppliers;
  final List<OptionItem> products;
  final List<OptionItem> hubs;

  @override
  State<PurchaseForm> createState() => _PurchaseFormState();
}

class _PurchaseFormState extends State<PurchaseForm> with FormSaver {
  int? _supplierId;
  int? _productId;
  int _accountId = 1;
  late int _hubId;
  String _method = 'آجل';
  final _qty = TextEditingController();
  final _cost = TextEditingController();
  final _paid = TextEditingController();
  final _notes = TextEditingController();

  @override
  void initState() {
    super.initState();
    _hubId = widget.hubs.isEmpty ? 1 : widget.hubs.first.id;
  }

  @override
  void dispose() {
    for (final c in [_qty, _cost, _paid, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  void _setMethod(String? method) {
    if (method == null) return;
    setState(() {
      _method = method;
      if (method != 'آجل' && _total > 0) _paid.text = Fmt.money(_total);
    });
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
          hubId: _hubId,
          paymentMethod: _method,
        ),
      ),
      fields: [
        AppDropdownField<int>(
          label: 'المورد',
          value: _supplierId,
          items: {for (final s in widget.suppliers) s.id: s.name},
          onChanged: (v) => setState(() => _supplierId = v),
        ),
        FieldPair(
          widget.hubs.isEmpty
              ? const SizedBox.shrink()
              : AppDropdownField<int>(
                  label: 'المخزن',
                  value: _hubId,
                  items: {for (final h in widget.hubs) h.id: h.name},
                  onChanged: (v) => setState(() => _hubId = v ?? _hubId),
                ),
          AppDropdownField<int>(
            label: 'الصنف',
            value: _productId,
            items: {for (final p in widget.products) p.id: p.name},
            onChanged: (v) => setState(() => _productId = v),
          ),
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
          AppDropdownField<String>(
            label: 'طريقة الدفع',
            value: _method,
            items: {for (final m in OperationsService.paymentMethods) m: m},
            onChanged: _setMethod,
          ),
          AppTextField(
            label: 'المدفوع الآن (الإجمالي ${Fmt.money(_total)})',
            controller: _paid,
            isNumber: true,
          ),
        ),
        FieldPair(
          AccountField(value: _accountId, onChanged: (v) => setState(() => _accountId = v)),
          AppDateField(value: date, onChanged: (d) => setState(() => date = d)),
        ),
        AppTextField(label: 'ملاحظات', controller: _notes),
      ],
    );
  }
}
