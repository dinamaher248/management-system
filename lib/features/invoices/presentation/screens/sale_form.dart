import 'package:flutter/material.dart';

import '../../../../core/design/design.dart';
import '../../../../core/di/injection.dart' as di;
import '../../../../core/presentation/account_field.dart';
import '../../../../core/presentation/form_helpers.dart';
import '../../../../core/services/operations_models.dart';
import '../../../../core/services/operations_service.dart';

/// فاتورة بيع: customer + product from the main warehouse, and the rep
/// (المندوب) the sale belongs to.
class SaleForm extends StatefulWidget {
  const SaleForm({
    super.key,
    required this.customers,
    required this.products,
    this.reps = const [],
  });

  final List<CustomerRow> customers;
  final List<StockRow> products;

  /// تيم: the reps to choose from; empty hides the field.
  final List<OptionItem> reps;

  @override
  State<SaleForm> createState() => _SaleFormState();
}

class _SaleFormState extends State<SaleForm> with FormSaver {
  int? _customerId;
  int? _productId;
  int _accountId = 1;

  /// 0 = بدون مندوب.
  int _repId = 0;
  final _qty = TextEditingController();
  final _price = TextEditingController();
  final _paid = TextEditingController();
  final _notes = TextEditingController();

  @override
  void dispose() {
    for (final c in [_qty, _price, _paid, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  double get _total => numberOf(_qty) * numberOf(_price);

  @override
  Widget build(BuildContext context) {
    return AppFormScreen(
      title: 'فاتورة بيع',
      saving: saving,
      error: error,
      onSave: () => save(
        () => di.sl<OperationsService>().addSale(
          customerId: requireValue(_customerId, 'اختر العميل'),
          productId: requireValue(_productId, 'اختر الصنف'),
          quantity: numberOf(_qty),
          unitPrice: numberOf(_price),
          paid: numberOf(_paid),
          date: isoDate,
          notes: textOf(_notes),
          accountId: _accountId,
          repId: _repId == 0 ? null : _repId,
        ),
      ),
      fields: [
        AppDropdownField<int>(
          label: 'العميل',
          value: _customerId,
          items: {
            for (final c in widget.customers)
              c.id: c.balance > 0 ? '${c.name} (آجل ${Fmt.money(c.balance)})' : c.name,
          },
          onChanged: (v) => setState(() => _customerId = v),
        ),
        AppDropdownField<int>(
          label: 'الصنف',
          value: _productId,
          items: {
            for (final p in widget.products)
              p.productId: '${p.label} (المتاح ${Fmt.qty(p.quantity)})',
          },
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
                label: 'سعر البيع',
                controller: _price,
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
        FieldPair(
          AppDateField(value: date, onChanged: (d) => setState(() => date = d)),
          widget.reps.isEmpty
              ? const SizedBox.shrink()
              : AppDropdownField<int>(
                  label: 'المندوب',
                  value: _repId,
                  items: {
                    0: 'بدون مندوب',
                    for (final r in widget.reps) r.id: r.name,
                  },
                  onChanged: (v) => setState(() => _repId = v ?? 0),
                ),
        ),
        AppTextField(label: 'ملاحظات', controller: _notes),
      ],
    );
  }
}
