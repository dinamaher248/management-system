import 'package:flutter/material.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/design/design.dart';
import '../../../../core/di/injection.dart' as di;
import '../../../../core/presentation/account_field.dart';
import '../../../../core/presentation/form_helpers.dart';
import '../../../../core/services/operations_models.dart';
import '../../../../core/services/operations_service.dart';

/// مرتجع من عميل: the customer, the original sale invoice, how much came
/// back and how it is settled (a credit on the account or cash back).
/// Stock goes back into the hub the sale came from.
class SaleReturnForm extends StatefulWidget {
  const SaleReturnForm({
    super.key,
    required this.customers,
    required this.sales,
    required this.hubs,
    this.initialCustomerId,
  });

  final List<CustomerRow> customers;

  /// Every sale, so the invoice picker can show what is still out.
  final List<SaleRow> sales;
  final List<OptionItem> hubs;
  final int? initialCustomerId;

  @override
  State<SaleReturnForm> createState() => _SaleReturnFormState();
}

class _SaleReturnFormState extends State<SaleReturnForm> with FormSaver {
  int? _customerId;
  int? _invoiceId;
  int _accountId = 1;
  late int _hubId;

  /// true = cash back, false = a credit on the customer's account.
  bool _refundCash = false;

  final _qty = TextEditingController();
  final _price = TextEditingController();
  final _notes = TextEditingController();

  @override
  void initState() {
    super.initState();
    _customerId = widget.initialCustomerId;
    _hubId = widget.hubs.isEmpty ? 1 : widget.hubs.first.id;
  }

  @override
  void dispose() {
    for (final c in [_qty, _price, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  List<SaleRow> get _customerSales =>
      widget.sales.where((s) => s.customerId == _customerId).toList();

  SaleRow? get _invoice {
    if (_invoiceId == null) return null;
    for (final s in _customerSales) {
      if (s.id == _invoiceId) return s;
    }
    return null;
  }

  /// What is still out on the picked invoice.
  double get _available {
    final inv = _invoice;
    if (inv == null) return 0;
    final left = inv.quantity - inv.returnedQuantity;
    return left < 0 ? 0 : left;
  }

  void _setCustomer(int? id) {
    setState(() {
      _customerId = id;
      _invoiceId = null;
      _qty.clear();
      _price.clear();
    });
  }

  void _setInvoice(int? id) {
    SaleRow? sale;
    for (final s in widget.sales) {
      if (s.id == id) sale = s;
    }
    setState(() {
      _invoiceId = id;
      if (sale == null) {
        _qty.clear();
        _price.clear();
        return;
      }
      _hubId = sale.hubId;
      _price.text = Fmt.money(sale.unitPrice);
      final left = sale.quantity - sale.returnedQuantity;
      _qty.text = Fmt.qty(left < 0 ? 0 : left);
    });
  }

  double get _total => numberOf(_qty) * numberOf(_price);

  @override
  Widget build(BuildContext context) {
    final sale = _invoice;
    return AppFormScreen(
      title: 'مرتجع من عميل',
      saving: saving,
      error: error,
      onSave: () => save(
        () {
          final inv = requireValue(sale, 'اختر الفاتورة الأصلية');
          final productId = inv.productId;
          if (productId == null) {
            throw const OperationException('الفاتورة لا تحتوي صنفاً');
          }
          return di.sl<OperationsService>().addSaleReturn(
                customerId: requireValue(_customerId, 'اختر العميل'),
                productId: productId,
                quantity: numberOf(_qty),
                unitPrice: numberOf(_price),
                refundCash: _refundCash,
                date: isoDate,
                hubId: _hubId,
                accountId: _accountId,
                notes: textOf(_notes),
                invoiceId: inv.id,
              );
        },
      ),
      fields: [
        AppDropdownField<int>(
          label: 'العميل',
          value: _customerId,
          items: {for (final c in widget.customers) c.id: c.name},
          onChanged: _setCustomer,
        ),
        AppDropdownField<int>(
          label: 'الفاتورة الأصلية',
          value: _invoiceId,
          items: {
            for (final s in _customerSales)
              s.id: '${s.number} — ${AppConfig.displayDate(s.date)} — '
                  '${s.productName} × ${Fmt.qty(s.quantity)}',
          },
          onChanged: _setInvoice,
        ),
        Row(
          children: [
            Expanded(
              child: AppTextField(
                label: 'الكمية المرتجعة (المتاح ${Fmt.qty(_available)})',
                controller: _qty,
                isNumber: true,
                onChanged: (_) => setState(() {}),
              ),
            ),
            const SizedBox(width: AppTokens.s2),
            Expanded(
              child: AppTextField(
                label: 'سعر الوحدة',
                controller: _price,
                isNumber: true,
                onChanged: (_) => setState(() {}),
              ),
            ),
          ],
        ),
        FieldPair(
          AppDropdownField<int>(
            label: 'يرجع إلى مخزن',
            value: _hubId,
            items: {for (final h in widget.hubs) h.id: h.name},
            onChanged: (v) => setState(() => _hubId = v ?? _hubId),
          ),
          AppDateField(value: date, onChanged: (d) => setState(() => date = d)),
        ),
        FieldPair(
          AppDropdownField<bool>(
            label: 'التسوية (الإجمالي ${Fmt.money(_total)})',
            value: _refundCash,
            items: const {false: 'خصم من حساب العميل', true: 'استرداد نقدي'},
            onChanged: (v) => setState(() => _refundCash = v ?? false),
          ),
          AccountField(value: _accountId, onChanged: (v) => setState(() => _accountId = v)),
        ),
        AppTextField(label: 'ملاحظات', controller: _notes),
      ],
    );
  }
}
