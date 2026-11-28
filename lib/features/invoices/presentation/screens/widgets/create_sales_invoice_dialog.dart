import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../../../../core/database/database_service.dart';
import '../../../../../core/di/injection.dart' as di;
import '../../../../../core/utils/app_colors.dart';
import '../../../../customers/domain/entities/customer.dart';
import '../../../../customers/presentation/cubit/customers_cubit.dart';
import '../../../../customers/presentation/cubit/customers_state.dart';
import '../../../../hubs/domain/entities/hub.dart';
import '../../../../hubs/presentation/cubit/hubs_cubit.dart';
import '../../../../hubs/presentation/cubit/hubs_state.dart';
import '../../../../products/domain/entities/product.dart';
import '../../../../products/presentation/cubit/products_cubit.dart';
import '../../../../products/presentation/cubit/products_state.dart';
import '../../cubit/invoices_cubit.dart';

bool _hasBloc<T extends BlocBase<dynamic>>(BuildContext context) {
  try {
    context.read<T>();
    return true;
  } catch (_) {
    return false;
  }
}

class CreateSalesInvoiceDialog extends StatelessWidget {
  const CreateSalesInvoiceDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final needsInvoices = !_hasBloc<InvoicesCubit>(context);
    final needsCustomers = !_hasBloc<CustomersCubit>(context);
    final needsHubs = !_hasBloc<HubsCubit>(context);
    final needsProducts = !_hasBloc<ProductsCubit>(context);

    if (needsInvoices || needsCustomers || needsHubs || needsProducts) {
      return MultiBlocProvider(
        providers: [
          if (needsInvoices)
            BlocProvider<InvoicesCubit>(create: (_) => di.sl<InvoicesCubit>()..load()),
          if (needsCustomers)
            BlocProvider<CustomersCubit>(create: (_) => di.sl<CustomersCubit>()..load()),
          if (needsHubs)
            BlocProvider<HubsCubit>(create: (_) => di.sl<HubsCubit>()..load()),
          if (needsProducts)
            BlocProvider<ProductsCubit>(create: (_) => di.sl<ProductsCubit>()..load()),
        ],
        child: const _CreateSalesInvoiceDialogForm(),
      );
    }
    return const _CreateSalesInvoiceDialogForm();
  }
}

class _CreateSalesInvoiceDialogForm extends StatefulWidget {
  const _CreateSalesInvoiceDialogForm();

  @override
  State<_CreateSalesInvoiceDialogForm> createState() => _CreateSalesInvoiceDialogFormState();
}

class _CreateSalesInvoiceDialogFormState extends State<_CreateSalesInvoiceDialogForm> {
  final _formKey = GlobalKey<FormState>();

  Customer? _selectedCustomer;
  Hub? _selectedHub;
  Product? _selectedProduct;

  final _qtyController = TextEditingController(text: '1');
  final _priceController = TextEditingController(text: '0');
  final _discountController = TextEditingController(text: '0');
  final _paidController = TextEditingController(text: '0');
  final _cratesDeliveredController = TextEditingController(text: '0');
  final _cratesReturnedController = TextEditingController(text: '0');
  final _notesController = TextEditingController();

  DateTime _selectedDate = DateTime.now();
  double _availableStock = 0.0;
  bool _isLoadingStock = false;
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
    _discountController.dispose();
    _paidController.dispose();
    _cratesDeliveredController.dispose();
    _cratesReturnedController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _checkStock() async {
    if (_selectedHub == null || _selectedProduct == null) {
      if (mounted) setState(() => _availableStock = 0.0);
      return;
    }
    setState(() => _isLoadingStock = true);
    try {
      final db = di.sl<DatabaseService>();
      final stock = await db.getHubStock(_selectedHub!.id, _selectedProduct!.id);
      if (mounted) {
        setState(() {
          _availableStock = stock;
          _isLoadingStock = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoadingStock = false);
      }
    }
  }

  double get _quantity => double.tryParse(_qtyController.text) ?? 0.0;
  double get _unitPrice => double.tryParse(_priceController.text) ?? 0.0;
  double get _discount => double.tryParse(_discountController.text) ?? 0.0;
  double get _subtotal => (_quantity * _unitPrice) - _discount;
  double get _totalAmount => _subtotal > 0 ? _subtotal : 0.0;
  double get _paidAmount => double.tryParse(_paidController.text) ?? 0.0;
  double get _remainingAmount => (_totalAmount - _paidAmount) > 0 ? (_totalAmount - _paidAmount) : 0.0;

  void _onProductChanged(Product? prod) {
    setState(() {
      _selectedProduct = prod;
      if (prod != null) {
        _cratesDeliveredController.text = _qtyController.text;
      }
    });
    _checkStock();
  }

  void _onHubChanged(Hub? hub) {
    setState(() => _selectedHub = hub);
    _checkStock();
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCustomer == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى اختيار العميل'), backgroundColor: Colors.red),
      );
      return;
    }
    if (_selectedHub == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى اختيار الموقع (المخزن أو السيارة)'), backgroundColor: Colors.red),
      );
      return;
    }
    if (_selectedProduct == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى اختيار المنتج'), backgroundColor: Colors.red),
      );
      return;
    }

    if (_quantity > _availableStock) {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('تحذير: الكمية غير متوفرة بالكامل'),
          content: Text(
            'الكمية المطلوبة ($_quantity) أكبر من الرصيد المتوفر في هذا الموقع ($_availableStock).\n'
            'هل تريد المتابعة على أية حال؟ (قد ينتج رصيد سالب)',
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('متابعة', style: TextStyle(color: Colors.red)),
            ),
          ],
        ),
      );
      if (confirm != true) return;
    }

    setState(() => _isSubmitting = true);

    try {
      final now = DateTime.now();
      final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);
      final invoiceNumber = 'INV-${DateFormat('yyyyMMdd').format(_selectedDate)}-${now.millisecondsSinceEpoch % 10000}';

      final status = _paidAmount >= _totalAmount
          ? 'paid'
          : (_paidAmount > 0 ? 'partial' : 'unpaid');

      final deliveredCrates = int.tryParse(_cratesDeliveredController.text) ?? 0;
      final returnedCrates = int.tryParse(_cratesReturnedController.text) ?? 0;
      final prevCrates = _selectedCustomer!.remainingCrates;

      final invoiceData = <String, dynamic>{
        'invoice_number': invoiceNumber,
        'customer_id': _selectedCustomer!.id,
        'customer_name': _selectedCustomer!.name,
        'date': dateStr,
        'transaction_type': 'بيع',
        'quantity': _quantity.toInt(),
        'unit_price': _unitPrice,
        'amount': _totalAmount,
        'discount': _discount,
        'paid_amount': _paidAmount,
        'remaining_amount': _remainingAmount,
        'status': status,
        'crates_delivered': deliveredCrates,
        'crates_returned': returnedCrates,
        'previous_balance': prevCrates,
        'current_balance': prevCrates + deliveredCrates - returnedCrates,
        'notes': _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
        'product_id': _selectedProduct!.id,
        'hub_id': _selectedHub!.id,
        'created_at': now.toIso8601String(),
      };

      if (!mounted) return;
      await context.read<InvoicesCubit>().createInvoice(invoiceData);

      if (mounted) {
        Navigator.of(context).pop(true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('تم إنشاء الفاتورة رقم $invoiceNumber بنجاح'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ أثناء حفظ الفاتورة: $e'), backgroundColor: Colors.red),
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
          maxWidth: 800,
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Title row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.receipt_long, color: AppColors.primary, size: 28),
                          const SizedBox(width: 8),
                          const Text(
                            'إنشاء فاتورة مبيعات جديدة',
                            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const Divider(height: 24),

                  // Form content scrollable
                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // 1. Customer & Hub
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Customer Dropdown
                              Expanded(
                                flex: 3,
                                child: BlocBuilder<CustomersCubit, CustomersState>(
                                  builder: (context, state) {
                                    final customers = state is CustomersLoaded ? state.customers : <Customer>[];
                                    final uniqueCustomers = {for (final c in customers) c.id: c}.values.toList();
                                    final currentCust = uniqueCustomers.where((c) => c.id == _selectedCustomer?.id).firstOrNull;
                                    return DropdownButtonFormField<int>(
                                      value: currentCust?.id,
                                      decoration: InputDecoration(
                                        labelText: 'العميل *',
                                        prefixIcon: const Icon(Icons.person),
                                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                                      ),
                                      isExpanded: true,
                                      items: uniqueCustomers.map((c) {
                                        return DropdownMenuItem<int>(
                                          value: c.id,
                                          child: Text('${c.name} (دين: ${c.customerDebt.toStringAsFixed(0)} ج | أقفاص: ${c.remainingCrates})'),
                                        );
                                      }).toList(),
                                      onChanged: (id) => setState(() => _selectedCustomer = uniqueCustomers.where((c) => c.id == id).firstOrNull),
                                      validator: (v) => v == null ? 'مطلوب' : null,
                                    );
                                  },
                                ),
                              ),
                              const SizedBox(width: 16),
                              // Hub Dropdown
                              Expanded(
                                flex: 2,
                                child: BlocBuilder<HubsCubit, HubsState>(
                                  builder: (context, state) {
                                    final hubs = state is HubsLoaded ? state.hubs.where((h) => h.isActive).toList() : <Hub>[];
                                    final uniqueHubs = {for (final h in hubs) h.id: h}.values.toList();
                                    final currentHub = uniqueHubs.where((h) => h.id == _selectedHub?.id).firstOrNull;
                                    return DropdownButtonFormField<int>(
                                      value: currentHub?.id,
                                      decoration: InputDecoration(
                                        labelText: 'الموقع المنصرف منه *',
                                        prefixIcon: const Icon(Icons.warehouse),
                                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                                      ),
                                      isExpanded: true,
                                      items: uniqueHubs.map((h) {
                                        return DropdownMenuItem<int>(
                                          value: h.id,
                                          child: Text('${h.name} (${h.hubTypeLabel})'),
                                        );
                                      }).toList(),
                                      onChanged: (id) => _onHubChanged(uniqueHubs.where((h) => h.id == id).firstOrNull),
                                      validator: (v) => v == null ? 'مطلوب' : null,
                                    );
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // 2. Product & Stock Display
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Product Dropdown
                              Expanded(
                                flex: 3,
                                child: BlocBuilder<ProductsCubit, ProductsState>(
                                  builder: (context, state) {
                                    final products = state is ProductsLoaded ? state.products.where((p) => p.isActive).toList() : <Product>[];
                                    final uniqueProducts = {for (final p in products) p.id: p}.values.toList();
                                    final currentProduct = uniqueProducts.where((p) => p.id == _selectedProduct?.id).firstOrNull;
                                    return DropdownButtonFormField<int>(
                                      value: currentProduct?.id,
                                      decoration: InputDecoration(
                                        labelText: 'المنتج *',
                                        prefixIcon: const Icon(Icons.category),
                                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                                      ),
                                      isExpanded: true,
                                      items: uniqueProducts.map((p) {
                                        return DropdownMenuItem<int>(
                                          value: p.id,
                                          child: Text('${p.name} (${p.unit})'),
                                        );
                                      }).toList(),
                                      onChanged: (id) => _onProductChanged(uniqueProducts.where((p) => p.id == id).firstOrNull),
                                      validator: (v) => v == null ? 'مطلوب' : null,
                                    );
                                  },
                                ),
                              ),
                              const SizedBox(width: 16),
                              // Stock indicator badge
                              Expanded(
                                flex: 2,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                  decoration: BoxDecoration(
                                    color: _availableStock > 0 ? Colors.green.shade50 : Colors.red.shade50,
                                    border: Border.all(
                                      color: _availableStock > 0 ? Colors.green.shade300 : Colors.red.shade300,
                                    ),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        _availableStock > 0 ? Icons.inventory_2 : Icons.warning_amber,
                                        color: _availableStock > 0 ? Colors.green.shade700 : Colors.red.shade700,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Text(
                                              'الرصيد المتاح:',
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: Colors.grey.shade700,
                                              ),
                                            ),
                                            _isLoadingStock
                                                ? const SizedBox(
                                                    height: 14,
                                                    width: 14,
                                                    child: CircularProgressIndicator(strokeWidth: 2),
                                                  )
                                                : Text(
                                                    '${_availableStock.toStringAsFixed(0)} ${_selectedProduct?.unit ?? 'وحدة'}',
                                                    style: TextStyle(
                                                      fontWeight: FontWeight.bold,
                                                      fontSize: 14,
                                                      color: _availableStock > 0 ? Colors.green.shade800 : Colors.red.shade800,
                                                    ),
                                                  ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // 3. Quantity, Unit Price, Discount
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _qtyController,
                                  keyboardType: TextInputType.number,
                                  decoration: InputDecoration(
                                    labelText: 'الكمية المباعة *',
                                    prefixIcon: const Icon(Icons.numbers),
                                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                                  ),
                                  onChanged: (v) {
                                    setState(() {
                                      _cratesDeliveredController.text = v;
                                    });
                                  },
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
                                  decoration: InputDecoration(
                                    labelText: 'سعر الوحدة (ج) *',
                                    prefixIcon: const Icon(Icons.attach_money),
                                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                                  ),
                                  onChanged: (_) => setState(() {}),
                                  validator: (v) {
                                    final val = double.tryParse(v ?? '');
                                    if (val == null || val < 0) return 'سعر غير صالح';
                                    return null;
                                  },
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: TextFormField(
                                  controller: _discountController,
                                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                  decoration: InputDecoration(
                                    labelText: 'الخصم (ج)',
                                    prefixIcon: const Icon(Icons.discount_outlined),
                                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                                  ),
                                  onChanged: (_) => setState(() {}),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // 4. Date Picker
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: _selectDate,
                                  icon: const Icon(Icons.calendar_today, size: 18),
                                  label: Text(
                                    'تاريخ الفاتورة: ${DateFormat('yyyy-MM-dd').format(_selectedDate)}',
                                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(vertical: 16),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // 5. Financial Summary Card
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.blueGrey.shade50,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.blueGrey.shade100),
                            ),
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text('إجمالي الفاتورة:', style: TextStyle(fontSize: 15, color: Colors.blueGrey.shade800)),
                                    Text(
                                      '${_totalAmount.toStringAsFixed(2)} جنيه',
                                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
                                    ),
                                  ],
                                ),
                                const Divider(height: 16),
                                Row(
                                  children: [
                                    Expanded(
                                      child: TextFormField(
                                        controller: _paidController,
                                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                        decoration: InputDecoration(
                                          labelText: 'المبلغ المدفوع نقداً (ج)',
                                          prefixIcon: const Icon(Icons.payments_outlined, color: Colors.green),
                                          filled: true,
                                          fillColor: Colors.white,
                                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                                        ),
                                        onChanged: (_) => setState(() {}),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    TextButton(
                                      onPressed: () {
                                        setState(() {
                                          _paidController.text = _totalAmount.toStringAsFixed(2);
                                        });
                                      },
                                      child: const Text('دفع كامل'),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        'المبلغ المتبقي على العميل (دين جديد):',
                                        style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      '${_remainingAmount.toStringAsFixed(2)} جنيه',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: _remainingAmount > 0 ? Colors.red.shade700 : Colors.green.shade700,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),

                          // 6. Notes
                          TextFormField(
                            controller: _notesController,
                            maxLines: 2,
                            decoration: InputDecoration(
                              labelText: 'ملاحظات إضافية (اختياري)',
                              prefixIcon: const Icon(Icons.note_alt_outlined),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const Divider(height: 24),
                  // Actions row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: _isSubmitting ? null : () => Navigator.pop(context),
                        child: const Text('إلغاء'),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton.icon(
                        onPressed: _isSubmitting ? null : _submit,
                        icon: _isSubmitting
                            ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : const Icon(Icons.check_circle_outline),
                        label: Text(_isSubmitting ? 'جارٍ الحفظ...' : 'حفظ وترحيل الفاتورة'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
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
    );
  }
}
