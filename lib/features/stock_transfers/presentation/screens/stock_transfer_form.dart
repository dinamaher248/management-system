import 'package:flutter/material.dart';

import '../../../../core/design/design.dart';
import '../../../../core/di/injection.dart' as di;
import '../../../../core/presentation/account_field.dart';
import '../../../../core/presentation/form_helpers.dart';
import '../../../../core/services/operations_models.dart';
import '../../../../core/services/operations_service.dart';

/// تحويل مخزون بين مخزنين: the product leaves one hub and enters the other,
/// so the company total does not change.
class StockTransferForm extends StatefulWidget {
  const StockTransferForm({super.key, this.sourceHubId});

  final int? sourceHubId;

  @override
  State<StockTransferForm> createState() => _StockTransferFormState();
}

class _StockTransferFormState extends State<StockTransferForm> with FormSaver {
  List<OptionItem> _hubs = const [];
  List<StockRow> _products = const [];
  int? _sourceId;
  int? _destId;
  int? _productId;
  final _qty = TextEditingController();
  final _notes = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadHubs();
  }

  @override
  void dispose() {
    _qty.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _loadHubs() async {
    final ops = di.sl<OperationsService>();
    final hubs = await ops.hubs();
    if (!mounted) return;
    final source = widget.sourceHubId ?? (hubs.isEmpty ? 1 : hubs.first.id);
    setState(() {
      _hubs = hubs;
      _sourceId = source;
      _destId = hubs.length > 1 && hubs.first.id == source ? hubs[1].id : null;
    });
    await _loadProducts(source);
  }

  Future<void> _loadProducts(int hubId) async {
    final list = await di.sl<OperationsService>().stock(hubId: hubId);
    if (!mounted) return;
    setState(() {
      _products = list;
      if (_productId != null && !list.any((p) => p.productId == _productId)) {
        _productId = null;
      }
    });
  }

  void _setSource(int? id) {
    if (id == null) return;
    setState(() {
      _sourceId = id;
      _productId = null;
      if (_destId == id) _destId = null;
      _products = const [];
    });
    _loadProducts(id);
  }

  double get _available {
    for (final p in _products) {
      if (p.productId == _productId) return p.quantity;
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    return AppFormScreen(
      title: 'تحويل بين المخازن',
      saving: saving,
      error: error,
      onSave: () => save(
        () => di.sl<OperationsService>().transferStock(
          sourceHubId: requireValue(_sourceId, 'اختر المخزن المصدر'),
          destHubId: requireValue(_destId, 'اختر المخزن المستلم'),
          productId: requireValue(_productId, 'اختر الصنف'),
          quantity: numberOf(_qty),
          date: isoDate,
          notes: textOf(_notes),
        ),
      ),
      fields: [
        FieldPair(
          AppDropdownField<int>(
            label: 'من مخزن',
            value: _sourceId,
            items: {for (final h in _hubs) h.id: h.name},
            onChanged: _setSource,
          ),
          AppDropdownField<int>(
            label: 'إلى مخزن',
            value: _destId,
            items: {
              for (final h in _hubs)
                if (h.id != _sourceId) h.id: h.name,
            },
            onChanged: (v) => setState(() => _destId = v),
          ),
        ),
        AppDropdownField<int>(
          label: 'الصنف',
          value: _productId,
          items: {
            for (final p in _products) p.productId: '${p.label} (المتاح ${Fmt.qty(p.quantity)})',
          },
          onChanged: (v) => setState(() => _productId = v),
        ),
        FieldPair(
          AppTextField(
            label: 'الكمية (المتاح ${Fmt.qty(_available)})',
            controller: _qty,
            isNumber: true,
          ),
          AppDateField(value: date, onChanged: (d) => setState(() => date = d)),
        ),
        AppTextField(label: 'ملاحظات', controller: _notes),
      ],
    );
  }
}
