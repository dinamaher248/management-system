import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../hubs/domain/entities/hub.dart';
import '../../../hubs/presentation/cubit/hubs_cubit.dart';
import '../../../hubs/presentation/cubit/hubs_state.dart';
import '../../../products/domain/entities/product.dart';
import '../../../products/presentation/cubit/products_cubit.dart';
import '../../../products/presentation/cubit/products_state.dart';
import '../../../suppliers/domain/entities/supplier.dart';
import '../../../suppliers/presentation/cubit/suppliers_cubit.dart';
import '../../../suppliers/presentation/cubit/suppliers_state.dart';
import '../../domain/entities/purchase_document.dart';
import '../../domain/entities/purchase_line.dart';
import '../cubit/purchases_cubit.dart';
import '../cubit/purchases_state.dart';

class PurchasesScreen extends StatelessWidget {
  const PurchasesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xffF8FAFC),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Action bar ───────────────────────────────────────────────
            Container(
              color: Colors.white,
              padding:
                  const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Row(
                children: [
                  const Icon(Icons.shopping_cart_rounded,
                      color: Color(0xff1565C0), size: 24),
                  const SizedBox(width: 10),
                  const Text('المشتريات',
                      style: TextStyle(
                          fontSize: 20, fontWeight: FontWeight.bold)),
                  const Spacer(),
                  ElevatedButton.icon(
                    onPressed: () => _showAddPurchaseDialog(context),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('تسجيل مشتريات'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xff1565C0),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 12),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),

            // ── Main content: two panels ─────────────────────────────────
            Expanded(
              child: BlocBuilder<PurchasesCubit, PurchasesState>(
                builder: (context, state) {
                  if (state is PurchasesLoading) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (state is PurchasesError) {
                    return Center(child: Text('خطأ: ${state.message}'));
                  }
                  if (state is PurchasesLoaded) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Left panel: list of purchase documents
                        SizedBox(
                          width: 320,
                          child: _PurchaseListPanel(
                            purchases: state.purchases,
                            selectedId: state.selectedPurchaseId,
                          ),
                        ),
                        const VerticalDivider(width: 1),

                        // Right panel: lines for selected purchase
                        Expanded(
                          child: _PurchaseLinesPanel(
                            lines: state.selectedLines,
                            hasSelection:
                                state.selectedPurchaseId != null,
                          ),
                        ),
                      ],
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddPurchaseDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => MultiBlocProvider(
        providers: [
          BlocProvider.value(value: context.read<PurchasesCubit>()),
          BlocProvider.value(value: context.read<SuppliersCubit>()),
          BlocProvider.value(value: context.read<HubsCubit>()),
          BlocProvider.value(value: context.read<ProductsCubit>()),
        ],
        child: const _AddPurchaseDialog(),
      ),
    );
  }
}

// ─── Left panel: purchase list ───────────────────────────────────────────────

class _PurchaseListPanel extends StatelessWidget {
  final List<PurchaseDocument> purchases;
  final int? selectedId;

  const _PurchaseListPanel(
      {required this.purchases, required this.selectedId});

  @override
  Widget build(BuildContext context) {
    if (purchases.isEmpty) {
      return const Center(child: Text('لا توجد مشتريات مسجّلة'));
    }
    return ListView.separated(
      padding: const EdgeInsets.all(12),
      itemCount: purchases.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final p = purchases[index];
        final isSelected = p.id == selectedId;
        return ListTile(
          selected: isSelected,
          selectedTileColor: const Color(0xffE3F2FD),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          title: Text(p.documentNumber,
              style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('المورد: ${p.supplierName ?? "—"}'),
              Text('التاريخ: ${p.purchaseDate.substring(0, 10)}'),
              Text(
                  'الإجمالي: ${p.totalAmount.toStringAsFixed(2)} | المتبقي: ${p.remainingAmount.toStringAsFixed(2)}'),
            ],
          ),
          trailing: _statusChip(p.status),
          onTap: () =>
              context.read<PurchasesCubit>().loadLines(p.id),
        );
      },
    );
  }

  Widget _statusChip(String status) {
    final Map<String, (String, Color)> map = {
      'draft': ('مسودة', Colors.grey),
      'posted': ('مرحّل', Colors.blue),
      'paid': ('مدفوع', Colors.green),
      'partial': ('جزئي', Colors.orange),
    };
    final (label, color) = map[status] ?? (status, Colors.grey);
    return Chip(
      label: Text(label,
          style: TextStyle(color: color, fontSize: 11)),
      backgroundColor: color.withValues(alpha: 0.1),
      visualDensity: VisualDensity.compact,
    );
  }
}

// ─── Right panel: purchase lines ─────────────────────────────────────────────

class _PurchaseLinesPanel extends StatelessWidget {
  final List<PurchaseLine> lines;
  final bool hasSelection;

  const _PurchaseLinesPanel(
      {required this.lines, required this.hasSelection});

  @override
  Widget build(BuildContext context) {
    if (!hasSelection) {
      return const Center(
          child: Text('اختر فاتورة شراء لعرض بنودها',
              style: TextStyle(color: Color(0xff64748B))));
    }
    if (lines.isEmpty) {
      return const Center(child: Text('لا توجد بنود'));
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Card(
        elevation: 2,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            columns: const [
              DataColumn(label: Text('المنتج')),
              DataColumn(label: Text('الوحدة')),
              DataColumn(label: Text('الكمية')),
              DataColumn(label: Text('سعر الوحدة')),
              DataColumn(label: Text('تكلفة نقل مخصصة')),
              DataColumn(label: Text('التكلفة الفعلية')),
              DataColumn(label: Text('متوسط قبل')),
              DataColumn(label: Text('متوسط بعد')),
              DataColumn(label: Text('إجمالي البند')),
            ],
            rows: lines.map((l) {
              return DataRow(cells: [
                DataCell(Text(l.productName ?? '—')),
                DataCell(Text(l.productUnit ?? '—')),
                DataCell(Text(l.quantity.toStringAsFixed(2))),
                DataCell(Text(l.unitCost.toStringAsFixed(2))),
                DataCell(
                    Text(l.transportCostAllocated.toStringAsFixed(4))),
                DataCell(
                    Text(l.effectiveUnitCost.toStringAsFixed(4))),
                DataCell(Text(l.wacBefore.toStringAsFixed(4))),
                DataCell(Text(l.wacAfter.toStringAsFixed(4))),
                DataCell(Text(l.lineTotal.toStringAsFixed(2))),
              ]);
            }).toList(),
          ),
        ),
      ),
    );
  }
}

// ─── Add purchase dialog ─────────────────────────────────────────────────────

class _AddPurchaseDialog extends StatefulWidget {
  const _AddPurchaseDialog();

  @override
  State<_AddPurchaseDialog> createState() => _AddPurchaseDialogState();
}

class _LineEntry {
  int? productId;
  String productName = '';
  final TextEditingController qty = TextEditingController();
  final TextEditingController unitCost = TextEditingController();

  void dispose() {
    qty.dispose();
    unitCost.dispose();
  }
}

class _AddPurchaseDialogState extends State<_AddPurchaseDialog> {
  final _docNumber =
      TextEditingController(text: 'PO${DateTime.now().millisecondsSinceEpoch}');
  final _purchaseDate = TextEditingController(
      text: DateTime.now().toIso8601String().substring(0, 10));
  final _transportCost = TextEditingController(text: '0');
  final _notes = TextEditingController();

  int? _supplierId;
  int? _hubId;
  bool _saving = false;
  String? _error;

  final List<_LineEntry> _lines = [_LineEntry()];

  @override
  void dispose() {
    _docNumber.dispose();
    _purchaseDate.dispose();
    _transportCost.dispose();
    _notes.dispose();
    for (final l in _lines) {
      l.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final suppliersState = context.watch<SuppliersCubit>().state;
    final hubsState = context.watch<HubsCubit>().state;
    final productsState = context.watch<ProductsCubit>().state;

    final suppliers = suppliersState is SuppliersLoaded
        ? suppliersState.suppliers
        : <Supplier>[];
    final hubs = hubsState is HubsLoaded
        ? hubsState.hubs
            .where((h) => h.isActive && h.hubType == 'warehouse')
            .toList()
        : <Hub>[];
    final products = productsState is ProductsLoaded
        ? productsState.products.where((p) => p.isActive).toList()
        : <Product>[];

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Dialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 760,
            maxHeight: MediaQuery.sizeOf(context).height * 0.9,
          ),
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                // Title
                Row(
                  children: [
                    const Icon(Icons.shopping_cart_rounded,
                        color: Color(0xff1565C0), size: 22),
                    const SizedBox(width: 8),
                    const Text('تسجيل مشتريات',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold)),
                    const Spacer(),
                    IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close)),
                  ],
                ),
                const Divider(),
                const SizedBox(height: 8),

                // Header fields
                _buildHeaderSection(suppliers, hubs),
                const SizedBox(height: 20),

                // Lines header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('بنود الشراء',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 15)),
                    TextButton.icon(
                      onPressed: () =>
                          setState(() => _lines.add(_LineEntry())),
                      icon: const Icon(Icons.add_circle_outline, size: 18),
                      label: const Text('إضافة بند'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Lines
                ...List.generate(_lines.length, (i) {
                  return _buildLineRow(i, products);
                }),

                const SizedBox(height: 16),
                if (_error != null)
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(_error!,
                        style: TextStyle(color: Colors.red.shade800)),
                  ),
                const SizedBox(height: 20),

                // Buttons
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton(
                        onPressed:
                            _saving ? null : () => Navigator.pop(context),
                        child: const Text('إلغاء')),
                    const SizedBox(width: 12),
                    ElevatedButton(
                      onPressed: _saving ? null : _submit,
                      style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xff1565C0),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 24, vertical: 14)),
                      child: _saving
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white))
                          : const Text('حفظ وترحيل'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

  Widget _buildHeaderSection(
      List<Supplier> suppliers, List<Hub> hubs) {
    return Wrap(
      spacing: 16,
      runSpacing: 16,
      children: [
        SizedBox(
          width: 220,
          child: TextField(
            controller: _docNumber,
            decoration: const InputDecoration(
                labelText: 'رقم الوثيقة',
                border: OutlineInputBorder()),
          ),
        ),
        SizedBox(
          width: 160,
          child: TextField(
            controller: _purchaseDate,
            decoration: const InputDecoration(
                labelText: 'تاريخ الشراء',
                border: OutlineInputBorder(),
                hintText: 'YYYY-MM-DD'),
          ),
        ),
        SizedBox(
          width: 200,
          child: DropdownButtonFormField<int>(
            value: _supplierId,
            decoration: const InputDecoration(
                labelText: 'المورد (اختياري)',
                border: OutlineInputBorder()),
            items: [
              const DropdownMenuItem(value: null, child: Text('—')),
              ...suppliers.map((s) => DropdownMenuItem(
                  value: s.id, child: Text(s.name))),
            ],
            onChanged: (v) => setState(() => _supplierId = v),
          ),
        ),
        SizedBox(
          width: 200,
          child: DropdownButtonFormField<int>(
            value: _hubId,
            decoration: const InputDecoration(
                labelText: 'المخزن / الثلاجة *',
                border: OutlineInputBorder()),
            items: hubs
                .map((h) =>
                    DropdownMenuItem(value: h.id, child: Text(h.name)))
                .toList(),
            onChanged: (v) => setState(() => _hubId = v),
          ),
        ),
        SizedBox(
          width: 160,
          child: TextField(
            controller: _transportCost,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
                labelText: 'تكلفة النقل',
                border: OutlineInputBorder()),
          ),
        ),
        SizedBox(
          width: 240,
          child: TextField(
            controller: _notes,
            decoration: const InputDecoration(
                labelText: 'ملاحظات',
                border: OutlineInputBorder()),
          ),
        ),
      ],
    );
  }

  Widget _buildLineRow(int i, List<Product> products) {
    final line = _lines[i];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          // Product dropdown
          Expanded(
            flex: 3,
            child: DropdownButtonFormField<int>(
              value: line.productId,
              decoration: const InputDecoration(
                  labelText: 'المنتج', border: OutlineInputBorder()),
              items: products
                  .map((p) => DropdownMenuItem(
                      value: p.id, child: Text(p.name)))
                  .toList(),
              onChanged: (v) {
                setState(() {
                  line.productId = v;
                  line.productName =
                      products.firstWhere((p) => p.id == v).name;
                });
              },
            ),
          ),
          const SizedBox(width: 10),

          // Qty
          Expanded(
            flex: 2,
            child: TextField(
              controller: line.qty,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                  labelText: 'الكمية', border: OutlineInputBorder()),
            ),
          ),
          const SizedBox(width: 10),

          // Unit cost
          Expanded(
            flex: 2,
            child: TextField(
              controller: line.unitCost,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                  labelText: 'سعر الوحدة', border: OutlineInputBorder()),
            ),
          ),
          const SizedBox(width: 6),

          // Remove
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.red),
            tooltip: 'حذف البند',
            onPressed: _lines.length > 1
                ? () {
                    _lines[i].dispose();
                    setState(() => _lines.removeAt(i));
                  }
                : null,
          ),
        ],
      ),
    );
  }

  Future<void> _submit() async {
    setState(() => _error = null);

    if (_hubId == null) {
      setState(() => _error = 'يرجى اختيار المخزن');
      return;
    }
    if (_lines.any((l) => l.productId == null)) {
      setState(() => _error = 'يرجى اختيار المنتج لكل بند');
      return;
    }
    if (_lines.any((l) => (double.tryParse(l.qty.text) ?? 0) <= 0)) {
      setState(() => _error = 'يرجى إدخال كمية صحيحة لكل بند');
      return;
    }
    if (_lines.any((l) => (double.tryParse(l.unitCost.text) ?? 0) <= 0)) {
      setState(() => _error = 'يرجى إدخال سعر وحدة صحيح لكل بند');
      return;
    }

    setState(() => _saving = true);

    final header = {
      'document_number': _docNumber.text.trim(),
      'supplier_id': _supplierId,
      'hub_id': _hubId!,
      'purchase_date': _purchaseDate.text.trim(),
      'transport_cost': double.tryParse(_transportCost.text) ?? 0.0,
      'notes': _notes.text.trim().isEmpty ? null : _notes.text.trim(),
    };

    final lines = _lines
        .map((l) => {
              'product_id': l.productId!,
              'quantity': double.parse(l.qty.text),
              'unit_cost': double.parse(l.unitCost.text),
            })
        .toList();

    try {
      await context.read<PurchasesCubit>().createPurchase(header, lines);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      setState(() {
        _error = e.toString();
        _saving = false;
      });
    }
  }
}

