import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../hubs/domain/entities/hub.dart';
import '../../../hubs/presentation/cubit/hubs_cubit.dart';
import '../../../hubs/presentation/cubit/hubs_state.dart';
import '../../../products/domain/entities/product.dart';
import '../../../products/presentation/cubit/products_cubit.dart';
import '../../../products/presentation/cubit/products_state.dart';
import '../../domain/entities/stock_transfer.dart';
import '../cubit/transfers_cubit.dart';
import '../cubit/transfers_state.dart';

class TransfersScreen extends StatefulWidget {
  const TransfersScreen({super.key});

  @override
  State<TransfersScreen> createState() => _TransfersScreenState();
}

class _TransfersScreenState extends State<TransfersScreen> {
  // Form controllers
  int? _sourceHubId;
  int? _destHubId;
  int? _productId;
  final _qty = TextEditingController();
  final _transferDate = TextEditingController(
      text: DateTime.now().toIso8601String().substring(0, 10));
  final _notes = TextEditingController();

  double? _availableStock;
  bool _loadingStock = false;

  @override
  void dispose() {
    _qty.dispose();
    _transferDate.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _loadAvailableStock() async {
    if (_sourceHubId == null || _productId == null) {
      setState(() => _availableStock = null);
      return;
    }
    setState(() => _loadingStock = true);
    final stock = await context
        .read<TransfersCubit>()
        .getAvailableStock(_sourceHubId!, _productId!);
    setState(() {
      _availableStock = stock;
      _loadingStock = false;
    });
  }

  void _resetForm() {
    setState(() {
      _sourceHubId = null;
      _destHubId = null;
      _productId = null;
      _availableStock = null;
      _qty.clear();
      _transferDate.text = DateTime.now().toIso8601String().substring(0, 10);
      _notes.clear();
    });
  }

  Future<void> _submitTransfer() async {
    // Validate
    final qty = double.tryParse(_qty.text.trim()) ?? 0;
    if (_sourceHubId == null) {
      _snack('يرجى اختيار موقع المصدر');
      return;
    }
    if (_destHubId == null) {
      _snack('يرجى اختيار موقع الوجهة');
      return;
    }
    if (_sourceHubId == _destHubId) {
      _snack('لا يمكن التحويل إلى نفس الموقع');
      return;
    }
    if (_productId == null) {
      _snack('يرجى اختيار المنتج');
      return;
    }
    if (qty <= 0) {
      _snack('يرجى إدخال كمية صحيحة');
      return;
    }
    if (_availableStock != null && qty > _availableStock!) {
      _snack(
          'الكمية المطلوبة (${qty.toStringAsFixed(2)}) أكبر من المتاح (${_availableStock!.toStringAsFixed(2)})');
      return;
    }
    if (_transferDate.text.trim().isEmpty) {
      _snack('يرجى إدخال تاريخ التحويل');
      return;
    }

    await context.read<TransfersCubit>().postTransfer(
          sourceHubId: _sourceHubId!,
          destHubId: _destHubId!,
          productId: _productId!,
          quantity: qty,
          transferDate: _transferDate.text.trim(),
          createdBy: null,
          notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
        );
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: BlocListener<TransfersCubit, TransfersState>(
        listener: (context, state) {
          if (state is TransferSuccess) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                  content: Text(
                      'تم التحويل بنجاح  —  رقم المرجع: ${state.transferRef}'),
                  backgroundColor: Colors.green),
            );
            _resetForm();
          } else if (state is TransfersError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                  content: Text('خطأ: ${state.message}'),
                  backgroundColor: Colors.red),
            );
          }
        },
        child: Scaffold(
          backgroundColor: const Color(0xffF8FAFC),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Action bar ───────────────────────────────────────────
              Container(
                color: Colors.white,
                padding: const EdgeInsets.symmetric(
                    horizontal: 24, vertical: 16),
                child: const Row(
                  children: [
                    Icon(Icons.swap_horiz_rounded,
                        color: Color(0xff1565C0), size: 24),
                    SizedBox(width: 10),
                    Text('تحويل المخزون',
                        style: TextStyle(
                            fontSize: 20, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
              const Divider(height: 1),

              // ── Two panels ──────────────────────────────────────────
              Expanded(
                child: BlocBuilder<TransfersCubit, TransfersState>(
                  builder: (context, state) {
                    final transfers = state is TransfersLoaded
                        ? state.transfers
                        : state is TransferSuccess
                            ? state.transfers
                            : <StockTransfer>[];

                    final isSubmitting = state is TransfersLoading;

                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Left: form
                        SizedBox(
                          width: 360,
                          child: _TransferForm(
                            sourceHubId: _sourceHubId,
                            destHubId: _destHubId,
                            productId: _productId,
                            qtyController: _qty,
                            dateController: _transferDate,
                            notesController: _notes,
                            availableStock: _availableStock,
                            loadingStock: _loadingStock,
                            isSubmitting: isSubmitting,
                            onSourceChanged: (v) {
                              setState(() {
                                _sourceHubId = v;
                                _availableStock = null;
                              });
                              _loadAvailableStock();
                            },
                            onDestChanged: (v) =>
                                setState(() => _destHubId = v),
                            onProductChanged: (v) {
                              setState(() {
                                _productId = v;
                                _availableStock = null;
                              });
                              _loadAvailableStock();
                            },
                            onSubmit: _submitTransfer,
                            onReset: _resetForm,
                          ),
                        ),
                        const VerticalDivider(width: 1),

                        // Right: history
                        Expanded(
                          child: _TransferHistory(transfers: transfers),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Transfer form ────────────────────────────────────────────────────────────

class _TransferForm extends StatelessWidget {
  final int? sourceHubId;
  final int? destHubId;
  final int? productId;
  final TextEditingController qtyController;
  final TextEditingController dateController;
  final TextEditingController notesController;
  final double? availableStock;
  final bool loadingStock;
  final bool isSubmitting;

  final ValueChanged<int?> onSourceChanged;
  final ValueChanged<int?> onDestChanged;
  final ValueChanged<int?> onProductChanged;
  final VoidCallback onSubmit;
  final VoidCallback onReset;

  const _TransferForm({
    required this.sourceHubId,
    required this.destHubId,
    required this.productId,
    required this.qtyController,
    required this.dateController,
    required this.notesController,
    required this.availableStock,
    required this.loadingStock,
    required this.isSubmitting,
    required this.onSourceChanged,
    required this.onDestChanged,
    required this.onProductChanged,
    required this.onSubmit,
    required this.onReset,
  });

  @override
  Widget build(BuildContext context) {
    final hubsState = context.watch<HubsCubit>().state;
    final productsState = context.watch<ProductsCubit>().state;

    final hubs = hubsState is HubsLoaded
        ? hubsState.hubs.where((h) => h.isActive).toList()
        : <Hub>[];
    final products = productsState is ProductsLoaded
        ? productsState.products.where((p) => p.isActive).toList()
        : <Product>[];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('بيانات التحويل',
              style:
                  TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 20),

          // Source hub
          DropdownButtonFormField<int>(
            value: sourceHubId,
            decoration: const InputDecoration(
                labelText: 'موقع المصدر *',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.arrow_upward)),
            items: hubs
                .map((h) => DropdownMenuItem(
                    value: h.id, child: Text('${h.name} (${h.hubTypeLabel})')))
                .toList(),
            onChanged: onSourceChanged,
          ),
          const SizedBox(height: 14),

          // Dest hub
          DropdownButtonFormField<int>(
            value: destHubId,
            decoration: const InputDecoration(
                labelText: 'موقع الوجهة *',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.arrow_downward)),
            items: hubs
                .where((h) => h.id != sourceHubId)
                .map((h) => DropdownMenuItem(
                    value: h.id, child: Text('${h.name} (${h.hubTypeLabel})')))
                .toList(),
            onChanged: onDestChanged,
          ),
          const SizedBox(height: 14),

          // Product
          DropdownButtonFormField<int>(
            value: productId,
            decoration: const InputDecoration(
                labelText: 'المنتج *',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.inventory_2_outlined)),
            items: products
                .map((p) =>
                    DropdownMenuItem(value: p.id, child: Text(p.name)))
                .toList(),
            onChanged: onProductChanged,
          ),
          const SizedBox(height: 14),

          // Available stock display
          if (sourceHubId != null && productId != null)
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xffE3F2FD),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline,
                      size: 16, color: Color(0xff1565C0)),
                  const SizedBox(width: 8),
                  loadingStock
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : Text(
                          availableStock != null
                              ? 'المتاح في المصدر: ${availableStock!.toStringAsFixed(2)}'
                              : 'المتاح: —',
                          style: const TextStyle(
                              color: Color(0xff1565C0),
                              fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          const SizedBox(height: 14),

          // Qty
          TextField(
            controller: qtyController,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: 'الكمية *',
              border: const OutlineInputBorder(),
              suffixText: availableStock != null
                  ? '/ ${availableStock!.toStringAsFixed(2)}'
                  : null,
            ),
          ),
          const SizedBox(height: 14),

          // Date
          TextField(
            controller: dateController,
            decoration: const InputDecoration(
                labelText: 'تاريخ التحويل *',
                border: OutlineInputBorder(),
                hintText: 'YYYY-MM-DD',
                prefixIcon: Icon(Icons.calendar_today)),
          ),
          const SizedBox(height: 14),

          // Notes
          TextField(
            controller: notesController,
            decoration: const InputDecoration(
                labelText: 'ملاحظات (اختياري)',
                border: OutlineInputBorder()),
            maxLines: 2,
          ),
          const SizedBox(height: 24),

          // Buttons
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: isSubmitting ? null : onSubmit,
                  icon: isSubmitting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.swap_horiz_rounded, size: 18),
                  label: const Text('تنفيذ التحويل'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xff1565C0),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton(
                onPressed: isSubmitting ? null : onReset,
                child: const Text('مسح'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── Transfer history ─────────────────────────────────────────────────────────

class _TransferHistory extends StatelessWidget {
  final List<StockTransfer> transfers;

  const _TransferHistory({required this.transfers});

  @override
  Widget build(BuildContext context) {
    if (transfers.isEmpty) {
      return const Center(
          child: Text('لا توجد تحويلات مسجّلة',
              style: TextStyle(color: Color(0xff64748B))));
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Card(
        elevation: 2,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            columns: const [
              DataColumn(label: Text('المرجع')),
              DataColumn(label: Text('المصدر')),
              DataColumn(label: Text('الوجهة')),
              DataColumn(label: Text('المنتج')),
              DataColumn(label: Text('الكمية')),
              DataColumn(label: Text('متوسط التكلفة')),
              DataColumn(label: Text('القيمة')),
              DataColumn(label: Text('التاريخ')),
            ],
            rows: transfers.map((t) {
              return DataRow(cells: [
                DataCell(Text(t.transferRef,
                    style: const TextStyle(
                        fontFamily: 'monospace', fontSize: 11))),
                DataCell(Text(t.sourceHubName)),
                DataCell(Text(t.destHubName)),
                DataCell(Text('${t.productName} (${t.productUnit})')),
                DataCell(Text(t.quantity.toStringAsFixed(2))),
                DataCell(Text(t.wacAtTransfer.toStringAsFixed(4))),
                DataCell(Text(t.valueTransferred.toStringAsFixed(2))),
                DataCell(Text(t.transferDate.substring(0, 10))),
              ]);
            }).toList(),
          ),
        ),
      ),
    );
  }
}

