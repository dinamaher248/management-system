import 'package:flutter/material.dart';

import '../../../../core/design/design.dart';
import '../../../../core/di/injection.dart' as di;
import '../../../../core/presentation/account_field.dart';
import '../../../../core/presentation/form_helpers.dart';
import '../../../../core/services/operations_models.dart';
import '../../../../core/services/operations_service.dart';

/// فاتورة بيع: العميل، المخزن، الصنف من هذا المخزن، طريقة الدفع
/// (كاش / تحويل / آجل) والمندوب.
class SaleForm extends StatefulWidget {
  const SaleForm({
    super.key,
    required this.customers,
    required this.hubs,
    this.reps = const [],
    this.initialHubId,
  });

  final List<CustomerRow> customers;
  final List<OptionItem> hubs;

  /// تيم: the reps to choose from; empty hides the field.
  final List<OptionItem> reps;

  /// The hub the sale starts on.
  final int? initialHubId;

  @override
  State<SaleForm> createState() => _SaleFormState();
}

class _SaleFormState extends State<SaleForm> with FormSaver {
  int? _customerId;
  int? _productId;
  int _accountId = 1;

  /// 0 = بدون مندوب.
  int _repId = 0;
  late int _hubId;

  /// كاش / تحويل / آجل — آجل keeps the old behaviour (nothing paid now).
  String _method = 'آجل';

  List<StockRow> _products = const [];

  final _qty = TextEditingController();
  final _price = TextEditingController();
  final _paid = TextEditingController();
  final _notes = TextEditingController();

  @override
  void initState() {
    super.initState();
    _hubId = widget.initialHubId ?? (widget.hubs.isEmpty ? 1 : widget.hubs.first.id);
    _loadProducts();
  }

  @override
  void dispose() {
    for (final c in [_qty, _price, _paid, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _loadProducts() async {
    final list = await di.sl<OperationsService>().stock(hubId: _hubId);
    if (!mounted) return;
    setState(() {
      _products = list;
      if (_productId != null && !list.any((p) => p.productId == _productId)) {
        _productId = null;
      }
    });
  }

  void _setHub(int? id) {
    if (id == null || id == _hubId) return;
    setState(() {
      _hubId = id;
      _productId = null;
      _products = const [];
    });
    _loadProducts();
  }

  void _setMethod(String? method) {
    if (method == null) return;
    setState(() {
      _method = method;
      if (method != 'آجل' && _total > 0) _paid.text = Fmt.money(_total);
    });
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
          hubId: _hubId,
          paymentMethod: _method,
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
        FieldPair(
          AppDropdownField<int>(
            label: 'المخزن',
            value: _hubId,
            items: {for (final h in widget.hubs) h.id: h.name},
            onChanged: _setHub,
          ),
          AppDropdownField<int>(
            label: 'الصنف',
            value: _productId,
            items: {
              for (final p in _products)
                p.productId: '${p.label} (المتاح ${Fmt.qty(p.quantity)})',
            },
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
                label: 'سعر البيع',
                controller: _price,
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
            items: {
              for (final m in OperationsService.paymentMethods) m: m,
            },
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
        FieldPair(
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
          AppTextField(label: 'ملاحظات', controller: _notes),
        ),
      ],
    );
  }
}
