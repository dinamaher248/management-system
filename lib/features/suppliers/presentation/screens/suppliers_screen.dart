import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:crates_management_system/features/supplier_payments/presentation/cubit/supplier_payments_cubit.dart';
import 'package:crates_management_system/features/supplier_payments/presentation/cubit/supplier_payments_state.dart';
import '../../domain/entities/supplier.dart';
import '../cubit/suppliers_cubit.dart';
import '../cubit/suppliers_state.dart';

class SuppliersScreen extends StatelessWidget {
  const SuppliersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: DefaultTabController(
        length: 2,
        child: Scaffold(
          backgroundColor: const Color(0xffF8FAFC),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header action bar ──────────────────────────────────────────
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                color: Colors.white,
                child: Row(
                  children: [
                    const Icon(Icons.local_shipping_rounded,
                        color: Color(0xff1565C0), size: 24),
                    const SizedBox(width: 10),
                    const Text('الموردون وحسابات الدفع',
                        style: TextStyle(
                            fontSize: 20, fontWeight: FontWeight.bold)),
                    const Spacer(),
                    ElevatedButton.icon(
                      onPressed: () => _showAddDialog(context),
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('إضافة مورد'),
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

              // ── Tab Bar ────────────────────────────────────────────────────
              const TabBar(
                labelColor: Color(0xff1565C0),
                unselectedLabelColor: Color(0xff64748B),
                indicatorColor: Color(0xff1565C0),
                tabs: [
                  Tab(text: 'قائمة الموردين والأرصدة'),
                  Tab(text: 'سجل سندات الصرف'),
                ],
              ),
              const Divider(height: 1),

              // ── Tab Views ──────────────────────────────────────────────────
              Expanded(
                child: TabBarView(
                  children: [
                    // Tab 1: Suppliers & Balances
                    BlocBuilder<SuppliersCubit, SuppliersState>(
                      builder: (context, state) {
                        if (state is SuppliersLoading) {
                          return const Center(
                              child: CircularProgressIndicator());
                        }
                        if (state is SuppliersError) {
                          return Center(child: Text('خطأ: ${state.message}'));
                        }
                        if (state is SuppliersLoaded) {
                          if (state.suppliers.isEmpty) {
                            return const Center(
                                child: Text('لا يوجد موردون مسجّلون'));
                          }
                          return SingleChildScrollView(
                            padding: const EdgeInsets.all(24),
                            child: Card(
                              elevation: 2,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                              child: DataTable(
                                columns: const [
                                  DataColumn(label: Text('اسم المورد')),
                                  DataColumn(label: Text('الهاتف')),
                                  DataColumn(
                                      label: Text('رصيد افتتاحي'),
                                      numeric: true),
                                  DataColumn(
                                      label: Text('إجمالي المشتريات'),
                                      numeric: true),
                                  DataColumn(
                                      label: Text('إجمالي المسدد'),
                                      numeric: true),
                                  DataColumn(
                                      label: Text('المتبقي للمورد'),
                                      numeric: true),
                                  DataColumn(label: Text('الحالة')),
                                  DataColumn(label: Text('إجراءات')),
                                ],
                                rows: state.suppliers.map((s) {
                                  return DataRow(cells: [
                                    DataCell(Text(s.name,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold))),
                                    DataCell(Text(s.phone ?? '—')),
                                    DataCell(Text(
                                        '${s.openingBalance.toStringAsFixed(2)} ج')),
                                    DataCell(Text(
                                        '${s.totalPurchases.toStringAsFixed(2)} ج')),
                                    DataCell(Text(
                                        '${s.totalPaid.toStringAsFixed(2)} ج')),
                                    DataCell(Text(
                                      '${s.currentBalance.toStringAsFixed(2)} ج',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: s.currentBalance > 0
                                            ? Colors.red.shade700
                                            : Colors.green.shade700,
                                      ),
                                    )),
                                    DataCell(
                                      Chip(
                                        label: Text(
                                            s.isActive ? 'نشط' : 'متوقف',
                                            style: TextStyle(
                                                fontSize: 11,
                                                color: s.isActive
                                                    ? Colors.green.shade800
                                                    : Colors.red.shade800)),
                                        backgroundColor: s.isActive
                                            ? Colors.green.shade50
                                            : Colors.red.shade50,
                                        visualDensity: VisualDensity.compact,
                                      ),
                                    ),
                                    DataCell(Row(
                                      children: [
                                        ElevatedButton.icon(
                                          onPressed: () =>
                                              _showPayDialog(context, s),
                                          icon: const Icon(Icons.payment,
                                              size: 14),
                                          label: const Text('سداد'),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor:
                                                const Color(0xff1565C0),
                                            foregroundColor: Colors.white,
                                            visualDensity:
                                                VisualDensity.compact,
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        IconButton(
                                          icon: const Icon(Icons.edit_outlined,
                                              size: 18,
                                              color: Color(0xff1565C0)),
                                          tooltip: 'تعديل',
                                          onPressed: () =>
                                              _showEditDialog(context, s),
                                        ),
                                        if (s.isActive)
                                          IconButton(
                                            icon: Icon(Icons.block,
                                                size: 18,
                                                color: Colors.red.shade400),
                                            tooltip: 'إيقاف',
                                            onPressed: () =>
                                                _confirmDeactivate(context, s),
                                          ),
                                      ],
                                    )),
                                  ]);
                                }).toList(),
                              ),
                            ),
                          );
                        }
                        return const SizedBox.shrink();
                      },
                    ),

                    // Tab 2: Payments History
                    BlocBuilder<SupplierPaymentsCubit, SupplierPaymentsState>(
                      builder: (context, state) {
                        if (state is SupplierPaymentsLoading) {
                          return const Center(
                              child: CircularProgressIndicator());
                        }
                        if (state is SupplierPaymentsError) {
                          return Center(child: Text('خطأ: ${state.message}'));
                        }
                        if (state is SupplierPaymentsLoaded) {
                          if (state.payments.isEmpty) {
                            return const Center(
                                child: Text('لا توجد سندات صرف مسجلة'));
                          }
                          return SingleChildScrollView(
                            padding: const EdgeInsets.all(24),
                            child: Card(
                              elevation: 2,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                              child: DataTable(
                                columns: const [
                                  DataColumn(label: Text('رقم السند')),
                                  DataColumn(label: Text('المورد')),
                                  DataColumn(
                                      label: Text('المبلغ المسدد'),
                                      numeric: true),
                                  DataColumn(label: Text('طريقة الدفع')),
                                  DataColumn(label: Text('تاريخ السداد')),
                                  DataColumn(label: Text('ملاحظات')),
                                ],
                                rows: state.payments.map((p) {
                                  return DataRow(cells: [
                                    DataCell(Text(p.paymentRef,
                                        style: const TextStyle(
                                            fontFamily: 'monospace'))),
                                    DataCell(Text(p.supplierName ?? '—')),
                                    DataCell(Text(
                                        '${p.amount.toStringAsFixed(2)} ج',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: Colors.green))),
                                    DataCell(Text(p.method == 'cash'
                                        ? 'نقداً'
                                        : p.method == 'bank'
                                            ? 'تحويل بنكي'
                                            : p.method)),
                                    DataCell(Text(p.paymentDate.length >= 10
                                        ? p.paymentDate.substring(0, 10)
                                        : p.paymentDate)),
                                    DataCell(Text(p.notes ?? '—')),
                                  ]);
                                }).toList(),
                              ),
                            ),
                          );
                        }
                        return const SizedBox.shrink();
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAddDialog(BuildContext ctx) => showDialog(
        context: ctx,
        builder: (_) => _SupplierFormDialog(
            onSave: (v) => ctx.read<SuppliersCubit>().addSupplier(v)),
      );

  void _showEditDialog(BuildContext ctx, Supplier s) => showDialog(
        context: ctx,
        builder: (_) => _SupplierFormDialog(
          initial: s,
          onSave: (v) => ctx.read<SuppliersCubit>().updateSupplier(s.id, v),
        ),
      );

  void _showPayDialog(BuildContext ctx, Supplier s) => showDialog(
        context: ctx,
        builder: (_) => MultiBlocProvider(
          providers: [
            BlocProvider.value(value: ctx.read<SuppliersCubit>()),
            BlocProvider.value(value: ctx.read<SupplierPaymentsCubit>()),
          ],
          child: _SupplierPaymentDialog(
            supplier: s,
            onSuccess: () {
              ctx.read<SuppliersCubit>().load();
              ctx.read<SupplierPaymentsCubit>().load();
            },
          ),
        ),
      );

  void _confirmDeactivate(BuildContext ctx, Supplier s) {
    showDialog(
      context: ctx,
      builder: (dCtx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('تأكيد الإيقاف'),
          content: Text('هل تريد إيقاف المورد "${s.name}"؟'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(dCtx),
                child: const Text('إلغاء')),
            ElevatedButton(
              onPressed: () {
                ctx.read<SuppliersCubit>().deactivateSupplier(s.id);
                Navigator.pop(dCtx);
              },
              style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red, foregroundColor: Colors.white),
              child: const Text('إيقاف'),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Supplier form dialog ─────────────────────────────────────────────────────

class _SupplierFormDialog extends StatefulWidget {
  final Supplier? initial;
  final Future<void> Function(Map<String, Object?> values) onSave;

  const _SupplierFormDialog({this.initial, required this.onSave});

  @override
  State<_SupplierFormDialog> createState() => _SupplierFormDialogState();
}

class _SupplierFormDialogState extends State<_SupplierFormDialog> {
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _address;
  late final TextEditingController _opening;
  late final TextEditingController _notes;
  bool _saving = false;
  String? _nameError;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.initial?.name ?? '');
    _phone = TextEditingController(text: widget.initial?.phone ?? '');
    _address = TextEditingController(text: widget.initial?.address ?? '');
    _opening = TextEditingController(
        text: (widget.initial?.openingBalance ?? 0).toString());
    _notes = TextEditingController(text: widget.initial?.notes ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    _opening.dispose();
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.initial != null;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Dialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: SizedBox(
          width: 480,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(isEdit ? 'تعديل مورد' : 'إضافة مورد جديد',
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 20),
                TextField(
                  controller: _name,
                  decoration: InputDecoration(
                    labelText: 'اسم المورد *',
                    errorText: _nameError,
                    border: const OutlineInputBorder(),
                  ),
                  onChanged: (_) => setState(() => _nameError = null),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _phone,
                  decoration: const InputDecoration(
                      labelText: 'الهاتف', border: OutlineInputBorder()),
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _address,
                  decoration: const InputDecoration(
                      labelText: 'العنوان', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _opening,
                  decoration: const InputDecoration(
                    labelText: 'رصيد افتتاحي (مستحق للمورد)',
                    border: OutlineInputBorder(),
                    suffixText: 'ج.م',
                  ),
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _notes,
                  decoration: const InputDecoration(
                      labelText: 'ملاحظات (اختياري)',
                      border: OutlineInputBorder()),
                  maxLines: 2,
                ),
                const SizedBox(height: 24),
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
                          foregroundColor: Colors.white),
                      child: _saving
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white))
                          : const Text('حفظ'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (_name.text.trim().isEmpty) {
      setState(() => _nameError = 'اسم المورد مطلوب');
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.onSave({
        'name': _name.text.trim(),
        'phone': _phone.text.trim().isEmpty ? null : _phone.text.trim(),
        'address': _address.text.trim().isEmpty ? null : _address.text.trim(),
        'opening_balance': double.tryParse(_opening.text.trim()) ?? 0.0,
        'notes': _notes.text.trim().isEmpty ? null : _notes.text.trim(),
      });
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('خطأ: $e')));
        setState(() => _saving = false);
      }
    }
  }
}

// ─── Record Payment Dialog ───────────────────────────────────────────────────

class _SupplierPaymentDialog extends StatefulWidget {
  final Supplier supplier;
  final VoidCallback onSuccess;

  const _SupplierPaymentDialog({
    required this.supplier,
    required this.onSuccess,
  });

  @override
  State<_SupplierPaymentDialog> createState() => _SupplierPaymentDialogState();
}

class _SupplierPaymentDialogState extends State<_SupplierPaymentDialog> {
  final _amount = TextEditingController();
  final _date = TextEditingController(
      text: DateTime.now().toIso8601String().substring(0, 10));
  final _notes = TextEditingController();
  String _method = 'cash';
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    _date.dispose();
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Dialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 440,
            maxHeight: MediaQuery.sizeOf(context).height * 0.88,
          ),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: SingleChildScrollView(
              child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.payment,
                        color: Color(0xff1565C0), size: 22),
                    const SizedBox(width: 8),
                    Text('سند صرف للمورد: ${widget.supplier.name}',
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold)),
                  ],
                ),
                const Divider(),
                const SizedBox(height: 10),
                Text(
                  'الرصيد المستحق الحالي: ${widget.supplier.currentBalance.toStringAsFixed(2)} ج.م',
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, color: Colors.blueGrey),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _amount,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'المبلغ المسدد *',
                    border: OutlineInputBorder(),
                    suffixText: 'ج.م',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _date,
                  decoration: const InputDecoration(
                    labelText: 'تاريخ السداد *',
                    border: OutlineInputBorder(),
                    hintText: 'YYYY-MM-DD',
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _method,
                  decoration: const InputDecoration(
                    labelText: 'طريقة الدفع',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'cash', child: Text('نقداً (خزينة)')),
                    DropdownMenuItem(value: 'bank', child: Text('تحويل بنكي')),
                    DropdownMenuItem(value: 'check', child: Text('شيك')),
                  ],
                  onChanged: (v) => setState(() => _method = v!),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _notes,
                  decoration: const InputDecoration(
                    labelText: 'ملاحظات (اختياري)',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 2,
                ),
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  Text(_error!, style: const TextStyle(color: Colors.red)),
                ],
                const SizedBox(height: 20),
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
                      ),
                      child: _saving
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white))
                          : const Text('تسجيل السداد'),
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

  Future<void> _submit() async {
    final amt = double.tryParse(_amount.text.trim()) ?? 0;
    if (amt <= 0) {
      setState(() => _error = 'يرجى إدخال مبلغ صحيح');
      return;
    }
    setState(() => _saving = true);
    try {
      await context.read<SupplierPaymentsCubit>().addPayment({
        'supplier_id': widget.supplier.id,
        'amount': amt,
        'payment_date': _date.text.trim(),
        'method': _method,
        'notes': _notes.text.trim().isEmpty ? null : _notes.text.trim(),
      });
      widget.onSuccess();
      if (mounted) Navigator.pop(context);
    } catch (e) {
      setState(() {
        _error = e.toString();
        _saving = false;
      });
    }
  }
}
