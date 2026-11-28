import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../../../../core/database/database_service.dart';
import '../../../../../core/di/injection.dart' as di;
import '../../../../../core/services/inventory_service.dart';
import '../../../../../core/utils/app_colors.dart';
import '../../../../customers/domain/entities/customer.dart';
import '../../../../customers/presentation/cubit/customers_cubit.dart';
import '../../../../customers/presentation/cubit/customers_state.dart';
import '../../../../products/domain/entities/product.dart';
import '../../../../products/presentation/cubit/products_cubit.dart';
import '../../../../products/presentation/cubit/products_state.dart';
import '../../../../suppliers/domain/entities/supplier.dart';
import '../../../../suppliers/presentation/cubit/suppliers_cubit.dart';
import '../../../../suppliers/presentation/cubit/suppliers_state.dart';
import '../../../domain/entities/hub.dart';
import '../../cubit/hubs_cubit.dart';
import '../../cubit/hubs_state.dart';

bool _hasBloc<T extends BlocBase<dynamic>>(BuildContext context) {
  try {
    context.read<T>();
    return true;
  } catch (_) {
    return false;
  }
}

// ── 1. Stock Reconciliation Dialog (تسوية جرد) ────────────────────────────────

class StockReconciliationDialog extends StatelessWidget {
  final Hub? initialHub;
  final Product? initialProduct;

  const StockReconciliationDialog({super.key, this.initialHub, this.initialProduct});

  @override
  Widget build(BuildContext context) {
    final needsProducts = !_hasBloc<ProductsCubit>(context);
    final needsHubs = !_hasBloc<HubsCubit>(context);

    if (needsProducts || needsHubs) {
      return MultiBlocProvider(
        providers: [
          if (needsProducts)
            BlocProvider<ProductsCubit>(create: (_) => di.sl<ProductsCubit>()..load()),
          if (needsHubs)
            BlocProvider<HubsCubit>(create: (_) => di.sl<HubsCubit>()..load()),
        ],
        child: _StockReconciliationDialogForm(initialHub: initialHub, initialProduct: initialProduct),
      );
    }
    return _StockReconciliationDialogForm(initialHub: initialHub, initialProduct: initialProduct);
  }
}

class _StockReconciliationDialogForm extends StatefulWidget {
  final Hub? initialHub;
  final Product? initialProduct;

  const _StockReconciliationDialogForm({this.initialHub, this.initialProduct});

  @override
  State<_StockReconciliationDialogForm> createState() => _StockReconciliationDialogFormState();
}

class _StockReconciliationDialogFormState extends State<_StockReconciliationDialogForm> {
  final _formKey = GlobalKey<FormState>();
  Hub? _selectedHub;
  Product? _selectedProduct;
  final _physicalQtyController = TextEditingController();
  final _notesController = TextEditingController();
  String _reason = 'shortage_loss';
  DateTime _selectedDate = DateTime.now();
  double _currentSystemQty = 0.0;
  bool _isLoadingQty = false;
  bool _isSubmitting = false;

  final Map<String, String> _reasons = {
    'shortage_loss': 'عجز / فقدان بضاعة',
    'damaged': 'تالف / غير صالح',
    'surplus_gain': 'زيادة بالجرد الفعلي',
    'count_correction': 'تصحيح خطأ إدخال سابق',
  };

  @override
  void initState() {
    super.initState();
    _selectedHub = widget.initialHub;
    _selectedProduct = widget.initialProduct;
    context.read<ProductsCubit>().load();
    if (_selectedHub != null && _selectedProduct != null) {
      _loadSystemQty();
    }
  }

  @override
  void dispose() {
    _physicalQtyController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _loadSystemQty() async {
    if (_selectedHub == null || _selectedProduct == null) return;
    setState(() => _isLoadingQty = true);
    try {
      final db = di.sl<DatabaseService>();
      final qty = await db.getHubStock(_selectedHub!.id, _selectedProduct!.id);
      if (mounted) {
        setState(() {
          _currentSystemQty = qty;
          _isLoadingQty = false;
          if (_physicalQtyController.text.isEmpty) {
            _physicalQtyController.text = qty.toStringAsFixed(0);
          }
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoadingQty = false);
    }
  }

  double get _physicalQty => double.tryParse(_physicalQtyController.text) ?? 0.0;
  double get _diff => _physicalQty - _currentSystemQty;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedHub == null || _selectedProduct == null) return;

    setState(() => _isSubmitting = true);
    try {
      final inventoryService = di.sl<InventoryService>();
      final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);

      await inventoryService.postStockReconciliation(
        hubId: _selectedHub!.id,
        productId: _selectedProduct!.id,
        physicalQuantity: _physicalQty,
        reason: _reason,
        reconciliationDate: dateStr,
        notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
        createdBy: null,
      );

      if (mounted) {
        context.read<HubsCubit>().load();
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم تسجيل تسوية الجرد وتحديث الرصيد بنجاح'), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ أثناء تسوية الجرد: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 580,
          maxHeight: MediaQuery.sizeOf(context).height * 0.88,
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: SingleChildScrollView(
              child: Form(
                key: _formKey,
                child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.fact_check_outlined, color: AppColors.primary, size: 26),
                          const SizedBox(width: 8),
                          const Text('تسوية جرد فعلي لموقع', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        ],
                      ),
                      IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
                    ],
                  ),
                  const Divider(height: 20),

                  // Hub selector
                  BlocBuilder<HubsCubit, HubsState>(
                    builder: (context, state) {
                      final hubs = state is HubsLoaded ? state.hubs : <Hub>[];
                      final uniqueHubs = {for (final h in hubs) h.id: h}.values.toList();
                      final currentHub = uniqueHubs.where((h) => h.id == _selectedHub?.id).firstOrNull;
                      return DropdownButtonFormField<int>(
                        value: currentHub?.id,
                        decoration: const InputDecoration(labelText: 'الموقع (مخزن / سيارة) *', border: OutlineInputBorder()),
                        items: uniqueHubs.map((h) => DropdownMenuItem<int>(
                          value: h.id,
                          child: Text('${h.name} (${h.hubTypeLabel})'),
                        )).toList(),
                        onChanged: (id) {
                          setState(() => _selectedHub = uniqueHubs.where((h) => h.id == id).firstOrNull);
                          _loadSystemQty();
                        },
                        validator: (v) => v == null ? 'مطلوب' : null,
                      );
                    },
                  ),
                  const SizedBox(height: 14),

                  // Product selector
                  BlocBuilder<ProductsCubit, ProductsState>(
                    builder: (context, state) {
                      final prods = state is ProductsLoaded ? state.products.where((p) => p.isActive).toList() : <Product>[];
                      final uniqueProds = {for (final p in prods) p.id: p}.values.toList();
                      final currentProd = uniqueProds.where((p) => p.id == _selectedProduct?.id).firstOrNull;
                      return DropdownButtonFormField<int>(
                        value: currentProd?.id,
                        decoration: const InputDecoration(labelText: 'المنتج *', border: OutlineInputBorder()),
                        items: uniqueProds.map((p) => DropdownMenuItem<int>(
                          value: p.id,
                          child: Text('${p.name} (${p.unit})'),
                        )).toList(),
                        onChanged: (id) {
                          setState(() => _selectedProduct = uniqueProds.where((p) => p.id == id).firstOrNull);
                          _loadSystemQty();
                        },
                        validator: (v) => v == null ? 'مطلوب' : null,
                      );
                    },
                  ),
                  const SizedBox(height: 14),

                  // Current system balance badge
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blueGrey.shade50,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.blueGrey.shade200),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('الرصيد الدفتري الحالي بالنظام:', style: TextStyle(fontSize: 13)),
                        _isLoadingQty
                            ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                            : Text(
                                '$_currentSystemQty ${_selectedProduct?.unit ?? 'وحدة'}',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                              ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Physical count input
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _physicalQtyController,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(
                            labelText: 'الكمية الفعلية بالجرد *',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.numbers),
                          ),
                          onChanged: (_) => setState(() {}),
                          validator: (v) {
                            final val = double.tryParse(v ?? '');
                            if (val == null || val < 0) return 'قيمة غير صالحة';
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                          decoration: BoxDecoration(
                            color: _diff == 0
                                ? Colors.grey.shade100
                                : (_diff > 0 ? Colors.green.shade50 : Colors.red.shade50),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: _diff == 0
                                  ? Colors.grey.shade300
                                  : (_diff > 0 ? Colors.green.shade300 : Colors.red.shade300),
                            ),
                          ),
                          child: Text(
                            'الفرق: ${_diff >= 0 ? '+' : ''}${_diff.toStringAsFixed(2)}',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: _diff == 0
                                  ? Colors.grey.shade700
                                  : (_diff > 0 ? Colors.green.shade800 : Colors.red.shade800),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Reason and Date
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _reason,
                          decoration: const InputDecoration(labelText: 'سبب التسوية *', border: OutlineInputBorder()),
                          items: _reasons.entries.map((e) {
                            return DropdownMenuItem<String>(value: e.key, child: Text(e.value));
                          }).toList(),
                          onChanged: (v) => setState(() => _reason = v!),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: _selectedDate,
                              firstDate: DateTime(2020),
                              lastDate: DateTime(2035),
                            );
                            if (picked != null) setState(() => _selectedDate = picked);
                          },
                          icon: const Icon(Icons.calendar_today, size: 16),
                          label: Text(DateFormat('yyyy-MM-dd').format(_selectedDate)),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Notes
                  TextFormField(
                    controller: _notesController,
                    decoration: const InputDecoration(labelText: 'ملاحظات التسوية', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 20),

                  // Submit
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
                      const SizedBox(width: 12),
                      ElevatedButton.icon(
                        onPressed: _isSubmitting ? null : _submit,
                        icon: _isSubmitting
                            ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : const Icon(Icons.check),
                        label: Text(_isSubmitting ? 'جارٍ الحفظ...' : 'تأكيد وترحيل التسوية'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
}

// ── 2. Sale Return Dialog (مرتجع مبيعات من عميل) ──────────────────────────────

class SaleReturnDialog extends StatelessWidget {
  const SaleReturnDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final needsCustomers = !_hasBloc<CustomersCubit>(context);
    final needsHubs = !_hasBloc<HubsCubit>(context);
    final needsProducts = !_hasBloc<ProductsCubit>(context);

    if (needsCustomers || needsHubs || needsProducts) {
      return MultiBlocProvider(
        providers: [
          if (needsCustomers)
            BlocProvider<CustomersCubit>(create: (_) => di.sl<CustomersCubit>()..load()),
          if (needsHubs)
            BlocProvider<HubsCubit>(create: (_) => di.sl<HubsCubit>()..load()),
          if (needsProducts)
            BlocProvider<ProductsCubit>(create: (_) => di.sl<ProductsCubit>()..load()),
        ],
        child: const _SaleReturnDialogForm(),
      );
    }
    return const _SaleReturnDialogForm();
  }
}

class _SaleReturnDialogForm extends StatefulWidget {
  const _SaleReturnDialogForm();

  @override
  State<_SaleReturnDialogForm> createState() => _SaleReturnDialogFormState();
}

class _SaleReturnDialogFormState extends State<_SaleReturnDialogForm> {
  final _formKey = GlobalKey<FormState>();
  Customer? _selectedCustomer;
  Hub? _selectedHub;
  Product? _selectedProduct;
  final _qtyController = TextEditingController();
  final _priceController = TextEditingController();
  final _notesController = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  bool _refundCash = false;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    context.read<CustomersCubit>().load();
    context.read<HubsCubit>().load();
    context.read<ProductsCubit>().load();
  }

  @override
  void dispose() {
    _qtyController.dispose();
    _priceController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCustomer == null || _selectedHub == null || _selectedProduct == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى اختيار العميل والموقع والمنتج'), backgroundColor: Colors.red),
      );
      return;
    }

    final qty = double.tryParse(_qtyController.text) ?? 0.0;
    final price = double.tryParse(_priceController.text) ?? 0.0;

    setState(() => _isSubmitting = true);
    try {
      final inventoryService = di.sl<InventoryService>();
      final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);

      await inventoryService.postSaleReturn(
        hubId: _selectedHub!.id,
        productId: _selectedProduct!.id,
        quantity: qty,
        returnPrice: price,
        returnDate: dateStr,
        customerId: _selectedCustomer!.id,
        invoiceId: null,
        createdBy: null,
        notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
        refundCash: _refundCash,
      );

      if (mounted) {
        context.read<HubsCubit>().load();
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم تسجيل مرتجع المبيعات وإعادة البضاعة للمخزن بنجاح'), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ أثناء تسجيل المرتجع: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 580,
          maxHeight: MediaQuery.sizeOf(context).height * 0.88,
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: SingleChildScrollView(
              child: Form(
                key: _formKey,
                child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.keyboard_return, color: Colors.orange.shade800, size: 26),
                          const SizedBox(width: 8),
                          const Text('تسجيل مرتجع مبيعات من عميل', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        ],
                      ),
                      IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
                    ],
                  ),
                  const Divider(height: 20),

                  // Customer
                  BlocBuilder<CustomersCubit, CustomersState>(
                    builder: (context, state) {
                      final customers = state is CustomersLoaded ? state.customers : <Customer>[];
                      final uniqueCustomers = {for (final c in customers) c.id: c}.values.toList();
                      final currentCustomer = uniqueCustomers.where((c) => c.id == _selectedCustomer?.id).firstOrNull;
                      return DropdownButtonFormField<int>(
                        value: currentCustomer?.id,
                        decoration: const InputDecoration(labelText: 'العميل *', border: OutlineInputBorder()),
                        items: uniqueCustomers.map((c) => DropdownMenuItem<int>(value: c.id, child: Text(c.name))).toList(),
                        onChanged: (id) => setState(() => _selectedCustomer = uniqueCustomers.where((c) => c.id == id).firstOrNull),
                        validator: (v) => v == null ? 'مطلوب' : null,
                      );
                    },
                  ),
                  const SizedBox(height: 14),

                  // Hub (where stock goes) & Product
                  Row(
                    children: [
                      Expanded(
                        child: BlocBuilder<HubsCubit, HubsState>(
                          builder: (context, state) {
                            final hubs = state is HubsLoaded ? state.hubs : <Hub>[];
                            final uniqueHubs = {for (final h in hubs) h.id: h}.values.toList();
                            final currentHub = uniqueHubs.where((h) => h.id == _selectedHub?.id).firstOrNull;
                            return DropdownButtonFormField<int>(
                              value: currentHub?.id,
                              decoration: const InputDecoration(labelText: 'الموقع المستلم *', border: OutlineInputBorder()),
                              items: uniqueHubs.map((h) => DropdownMenuItem<int>(value: h.id, child: Text(h.name))).toList(),
                              onChanged: (id) => setState(() => _selectedHub = uniqueHubs.where((h) => h.id == id).firstOrNull),
                              validator: (v) => v == null ? 'مطلوب' : null,
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: BlocBuilder<ProductsCubit, ProductsState>(
                          builder: (context, state) {
                            final prods = state is ProductsLoaded ? state.products : <Product>[];
                            final uniqueProds = {for (final p in prods) p.id: p}.values.toList();
                            final currentProd = uniqueProds.where((p) => p.id == _selectedProduct?.id).firstOrNull;
                            return DropdownButtonFormField<int>(
                              value: currentProd?.id,
                              decoration: const InputDecoration(labelText: 'المنتج المرتجع *', border: OutlineInputBorder()),
                              items: uniqueProds.map((p) => DropdownMenuItem<int>(value: p.id, child: Text(p.name))).toList(),
                              onChanged: (id) => setState(() => _selectedProduct = uniqueProds.where((p) => p.id == id).firstOrNull),
                              validator: (v) => v == null ? 'مطلوب' : null,
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Qty & Price
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _qtyController,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(labelText: 'الكمية المرتجعة *', border: OutlineInputBorder()),
                          validator: (v) {
                            final val = double.tryParse(v ?? '');
                            if (val == null || val <= 0) return 'كمية غير صالحة';
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _priceController,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(labelText: 'سعر الوحدة عند الارتجاع (ج) *', border: OutlineInputBorder()),
                          validator: (v) {
                            final val = double.tryParse(v ?? '');
                            if (val == null || val < 0) return 'سعر غير صالح';
                            return null;
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Cash Refund Checkbox & Date
                  Row(
                    children: [
                      Expanded(
                        child: CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('رد نقدي فوراً من الخزينة', style: TextStyle(fontSize: 13)),
                          subtitle: const Text('غير محدد = يخصم من دين العميل', style: TextStyle(fontSize: 11)),
                          value: _refundCash,
                          onChanged: (v) => setState(() => _refundCash = v ?? false),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: _selectedDate,
                              firstDate: DateTime(2020),
                              lastDate: DateTime(2035),
                            );
                            if (picked != null) setState(() => _selectedDate = picked);
                          },
                          icon: const Icon(Icons.calendar_today, size: 16),
                          label: Text(DateFormat('yyyy-MM-dd').format(_selectedDate)),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  TextFormField(
                    controller: _notesController,
                    decoration: const InputDecoration(labelText: 'ملاحظات إضافية', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 20),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
                      const SizedBox(width: 12),
                      ElevatedButton.icon(
                        onPressed: _isSubmitting ? null : _submit,
                        icon: const Icon(Icons.check),
                        label: Text(_isSubmitting ? 'جارٍ الحفظ...' : 'تسجيل المرتجع'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.orange.shade800,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
}

// ── 3. Purchase Return Dialog (مرتجع مشتريات إلى مورد) ────────────────────────

class PurchaseReturnDialog extends StatelessWidget {
  const PurchaseReturnDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final needsSuppliers = !_hasBloc<SuppliersCubit>(context);
    final needsHubs = !_hasBloc<HubsCubit>(context);
    final needsProducts = !_hasBloc<ProductsCubit>(context);

    if (needsSuppliers || needsHubs || needsProducts) {
      return MultiBlocProvider(
        providers: [
          if (needsSuppliers)
            BlocProvider<SuppliersCubit>(create: (_) => di.sl<SuppliersCubit>()..load()),
          if (needsHubs)
            BlocProvider<HubsCubit>(create: (_) => di.sl<HubsCubit>()..load()),
          if (needsProducts)
            BlocProvider<ProductsCubit>(create: (_) => di.sl<ProductsCubit>()..load()),
        ],
        child: const _PurchaseReturnDialogForm(),
      );
    }
    return const _PurchaseReturnDialogForm();
  }
}

class _PurchaseReturnDialogForm extends StatefulWidget {
  const _PurchaseReturnDialogForm();

  @override
  State<_PurchaseReturnDialogForm> createState() => _PurchaseReturnDialogFormState();
}

class _PurchaseReturnDialogFormState extends State<_PurchaseReturnDialogForm> {
  final _formKey = GlobalKey<FormState>();
  Supplier? _selectedSupplier;
  Hub? _selectedHub;
  Product? _selectedProduct;
  final _qtyController = TextEditingController();
  final _priceController = TextEditingController();
  final _notesController = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  bool _receiveCash = false;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    context.read<SuppliersCubit>().load();
    context.read<HubsCubit>().load();
    context.read<ProductsCubit>().load();
  }

  @override
  void dispose() {
    _qtyController.dispose();
    _priceController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedSupplier == null || _selectedHub == null || _selectedProduct == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى اختيار المورد والموقع والمنتج'), backgroundColor: Colors.red),
      );
      return;
    }

    final qty = double.tryParse(_qtyController.text) ?? 0.0;
    final price = double.tryParse(_priceController.text) ?? 0.0;

    setState(() => _isSubmitting = true);
    try {
      final inventoryService = di.sl<InventoryService>();
      final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);

      await inventoryService.postPurchaseReturn(
        hubId: _selectedHub!.id,
        productId: _selectedProduct!.id,
        quantity: qty,
        returnPrice: price,
        returnDate: dateStr,
        supplierId: _selectedSupplier!.id,
        purchaseId: null,
        createdBy: null,
        notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
        receiveCash: _receiveCash,
      );

      if (mounted) {
        context.read<HubsCubit>().load();
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم تسجيل مرتجع المشتريات وخصم البضاعة من المخزن بنجاح'), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ أثناء تسجيل المرتجع: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 580,
          maxHeight: MediaQuery.sizeOf(context).height * 0.88,
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: SingleChildScrollView(
              child: Form(
                key: _formKey,
                child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.assignment_return, color: Colors.deepPurple.shade700, size: 26),
                          const SizedBox(width: 8),
                          const Text('تسجيل مرتجع مشتريات إلى مورد', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        ],
                      ),
                      IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
                    ],
                  ),
                  const Divider(height: 20),

                  // Supplier
                  BlocBuilder<SuppliersCubit, SuppliersState>(
                    builder: (context, state) {
                      final suppliers = state is SuppliersLoaded ? state.suppliers : <Supplier>[];
                      final uniqueSuppliers = {for (final s in suppliers) s.id: s}.values.toList();
                      final currentSupplier = uniqueSuppliers.where((s) => s.id == _selectedSupplier?.id).firstOrNull;
                      return DropdownButtonFormField<int>(
                        value: currentSupplier?.id,
                        decoration: const InputDecoration(labelText: 'المورد *', border: OutlineInputBorder()),
                        items: uniqueSuppliers.map((s) => DropdownMenuItem<int>(value: s.id, child: Text(s.name))).toList(),
                        onChanged: (id) => setState(() => _selectedSupplier = uniqueSuppliers.where((s) => s.id == id).firstOrNull),
                        validator: (v) => v == null ? 'مطلوب' : null,
                      );
                    },
                  ),
                  const SizedBox(height: 14),

                  // Hub (where stock leaves) & Product
                  Row(
                    children: [
                      Expanded(
                        child: BlocBuilder<HubsCubit, HubsState>(
                          builder: (context, state) {
                            final hubs = state is HubsLoaded ? state.hubs : <Hub>[];
                            final uniqueHubs = {for (final h in hubs) h.id: h}.values.toList();
                            final currentHub = uniqueHubs.where((h) => h.id == _selectedHub?.id).firstOrNull;
                            return DropdownButtonFormField<int>(
                              value: currentHub?.id,
                              decoration: const InputDecoration(labelText: 'الموقع المنصرف منه *', border: OutlineInputBorder()),
                              items: uniqueHubs.map((h) => DropdownMenuItem<int>(value: h.id, child: Text(h.name))).toList(),
                              onChanged: (id) => setState(() => _selectedHub = uniqueHubs.where((h) => h.id == id).firstOrNull),
                              validator: (v) => v == null ? 'مطلوب' : null,
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: BlocBuilder<ProductsCubit, ProductsState>(
                          builder: (context, state) {
                            final prods = state is ProductsLoaded ? state.products : <Product>[];
                            final uniqueProds = {for (final p in prods) p.id: p}.values.toList();
                            final currentProd = uniqueProds.where((p) => p.id == _selectedProduct?.id).firstOrNull;
                            return DropdownButtonFormField<int>(
                              value: currentProd?.id,
                              decoration: const InputDecoration(labelText: 'المنتج *', border: OutlineInputBorder()),
                              items: uniqueProds.map((p) => DropdownMenuItem<int>(value: p.id, child: Text(p.name))).toList(),
                              onChanged: (id) => setState(() => _selectedProduct = uniqueProds.where((p) => p.id == id).firstOrNull),
                              validator: (v) => v == null ? 'مطلوب' : null,
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Qty & Price
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _qtyController,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(labelText: 'الكمية المرتجعة *', border: OutlineInputBorder()),
                          validator: (v) {
                            final val = double.tryParse(v ?? '');
                            if (val == null || val <= 0) return 'كمية غير صالحة';
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _priceController,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(labelText: 'سعر الوحدة المرتجعة (ج) *', border: OutlineInputBorder()),
                          validator: (v) {
                            final val = double.tryParse(v ?? '');
                            if (val == null || val < 0) return 'سعر غير صالح';
                            return null;
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Receive Cash & Date
                  Row(
                    children: [
                      Expanded(
                        child: CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('استلام نقدي بالخزينة', style: TextStyle(fontSize: 13)),
                          subtitle: const Text('غير محدد = يخصم من مستحقات المورد', style: TextStyle(fontSize: 11)),
                          value: _receiveCash,
                          onChanged: (v) => setState(() => _receiveCash = v ?? false),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: _selectedDate,
                              firstDate: DateTime(2020),
                              lastDate: DateTime(2035),
                            );
                            if (picked != null) setState(() => _selectedDate = picked);
                          },
                          icon: const Icon(Icons.calendar_today, size: 16),
                          label: Text(DateFormat('yyyy-MM-dd').format(_selectedDate)),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  TextFormField(
                    controller: _notesController,
                    decoration: const InputDecoration(labelText: 'ملاحظات إضافية', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 20),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
                      const SizedBox(width: 12),
                      ElevatedButton.icon(
                        onPressed: _isSubmitting ? null : _submit,
                        icon: const Icon(Icons.check),
                        label: Text(_isSubmitting ? 'جارٍ الحفظ...' : 'تسجيل المرتجع'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.deepPurple.shade700,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
}
