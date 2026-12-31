import 'package:flutter/material.dart';

import '../../../../../core/design/design.dart';
import '../../../../../core/di/injection.dart' as di;
import '../../../../../core/presentation/account_field.dart';
import '../../../../../core/presentation/form_helpers.dart';
import '../../../../../core/services/operations_models.dart';
import '../../../../../core/services/operations_service.dart';

/// تسوية رصيد مورد — one screen for both directions.
///
/// When we owe him the settlement is a payment out of the treasury. When he
/// owes us it is recorded as a purchase: the goods that came against the credit,
/// or the balance alone when no goods moved.
class SupplierSettleForm extends StatefulWidget {
  const SupplierSettleForm({
    super.key,
    required this.suppliers,
    this.initial,
    this.products = const [],
    this.hubs = const [],
  });

  final List<SupplierRow> suppliers;
  final SupplierRow? initial;
  final List<OptionItem> products;
  final List<OptionItem> hubs;

  @override
  State<SupplierSettleForm> createState() => _SupplierSettleFormState();
}

class _SupplierSettleFormState extends State<SupplierSettleForm> with FormSaver {
  int? _supplierId;
  int _accountId = 1;
  int? _productId;
  int? _hubId;
  final _amount = TextEditingController();
  final _quantity = TextEditingController();
  final _notes = TextEditingController();

  @override
  void initState() {
    super.initState();
    _supplierId = widget.initial?.id;
    _hubId = widget.hubs.isEmpty ? null : widget.hubs.first.id;
  }

  @override
  void dispose() {
    _amount.dispose();
    _quantity.dispose();
    _notes.dispose();
    super.dispose();
  }

  SupplierRow? get _selected {
    for (final s in widget.suppliers) {
      if (s.id == _supplierId) return s;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final selected = _selected;
    final weOwe = selected == null || selected.balance >= 0;
    return AppFormScreen(
      title: 'تسوية رصيد مورد',
      saving: saving,
      error: error,
      onSave: () => save(
        () => di.sl<OperationsService>().settleSupplier(
          supplierId: requireValue(_supplierId, 'اختر المورد'),
          amount: numberOf(_amount),
          date: isoDate,
          notes: textOf(_notes),
          accountId: _accountId,
          productId: _productId,
          quantity: numberOf(_quantity),
          hubId: _hubId ?? 1,
        ),
        done: weOwe ? 'تم تسجيل السداد' : 'تم تسجيل التسوية كمشتريات',
      ),
      fields: [
        AppDropdownField<int>(
          label: 'المورد',
          value: _supplierId,
          items: {for (final s in widget.suppliers) s.id: s.name},
          onChanged: (v) => setState(() => _supplierId = v),
        ),
        if (selected != null)
          Text(
            selected.balance >= 0
                ? 'علينا للمورد: ${Fmt.money(selected.balance)} — التسوية تتسجل سداد'
                : 'المورد مدين لنا: ${Fmt.money(-selected.balance)} — التسوية تتسجل مشتريات',
            style: AppType.bodyBold.copyWith(
              color: selected.balance >= 0 ? AppTokens.danger : AppTokens.success,
            ),
          ),
        AppTextField(label: 'المبلغ', controller: _amount, isNumber: true),
        if (weOwe)
          AccountField(
            label: 'من حساب',
            value: _accountId,
            onChanged: (v) => setState(() => _accountId = v),
          ),
        if (!weOwe) ...[
          Text(
            'لو البضاعة وصلت فعلاً، اختار الصنف والكمية والنظام يدخلها المخزن '
            'ويحسب تكلفتها من المبلغ. لو التسوية على الرصيد بس، سيبهم فاضيين.',
            style: AppType.secondary,
          ),
          AppDropdownField<int>(
            label: 'الصنف (اختياري)',
            value: _productId,
            items: {for (final p in widget.products) p.id: p.name},
            onChanged: (v) => setState(() => _productId = v),
          ),
          if (_productId != null) ...[
            AppTextField(label: 'الكمية', controller: _quantity, isNumber: true),
            if (widget.hubs.isNotEmpty)
              AppDropdownField<int>(
                label: 'المخزن',
                value: _hubId,
                items: {for (final h in widget.hubs) h.id: h.name},
                onChanged: (v) => setState(() => _hubId = v),
              ),
          ],
        ],
        AppDateField(value: date, onChanged: (d) => setState(() => date = d)),
        AppTextField(label: 'ملاحظات', controller: _notes),
      ],
    );
  }
}
