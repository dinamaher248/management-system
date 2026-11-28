import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/database/database_service.dart';
import '../../../../core/di/injection.dart' as di;
import '../../../customers/presentation/cubit/customers_cubit.dart';
import '../../../products/presentation/cubit/products_cubit.dart';
import '../../../suppliers/presentation/cubit/suppliers_cubit.dart';
import '../../domain/entities/hub.dart';
import '../cubit/hubs_cubit.dart';
import '../cubit/hubs_state.dart';
import 'widgets/reconciliation_dialogs.dart';

class HubsScreen extends StatelessWidget {
  final int initialTab;
  const HubsScreen({super.key, this.initialTab = 0});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: DefaultTabController(
        length: 3,
        initialIndex: initialTab,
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
                    const Icon(Icons.warehouse_rounded,
                        color: Color(0xff1565C0), size: 24),
                    const SizedBox(width: 10),
                    const Text('المواقع والمخازن والسيارات',
                        style: TextStyle(
                            fontSize: 20, fontWeight: FontWeight.bold)),
                    const Spacer(),
                    ElevatedButton.icon(
                      onPressed: () => _showAddDialog(context),
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('إضافة موقع جديد'),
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

              // ── Tabs ─────────────────────────────────────────────────────
              const TabBar(
                labelColor: Color(0xff1565C0),
                unselectedLabelColor: Color(0xff64748B),
                indicatorColor: Color(0xff1565C0),
                tabs: [
                  Tab(text: 'المواقع (المخازن والسيارات)'),
                  Tab(text: 'أرصدة المخزون الحالية'),
                  Tab(text: 'التسويات والمرتجعات'),
                ],
              ),
              const Divider(height: 1),

              // ── Tab bodies ───────────────────────────────────────────────
              Expanded(
                child: BlocBuilder<HubsCubit, HubsState>(
                  builder: (context, state) {
                    if (state is HubsLoading) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (state is HubsError) {
                      return Center(child: Text('خطأ: ${state.message}'));
                    }
                    if (state is HubsLoaded) {
                      return TabBarView(
                        children: [
                          _HubsTab(hubs: state.hubs),
                          _StockTab(stock: state.allStock),
                          const _ReconciliationsAndReturnsTab(),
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
      ),
    );
  }

  void _showAddDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => _HubFormDialog(
        onSave: (values) => context.read<HubsCubit>().addHub(values),
      ),
    );
  }
}

// ─── Hubs list tab ───────────────────────────────────────────────────────────

class _HubsTab extends StatelessWidget {
  final List<Hub> hubs;
  const _HubsTab({required this.hubs});

  @override
  Widget build(BuildContext context) {
    if (hubs.isEmpty) {
      return const Center(
        child: Text('لا توجد مواقع مسجلة. اضغط على "إضافة موقع" للبدء.'),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(24),
      itemCount: hubs.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final hub = hubs[index];
        final isVehicle = hub.hubType == 'vehicle';
        return Card(
          elevation: 1.5,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: ListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            leading: CircleAvatar(
              backgroundColor: isVehicle
                  ? Colors.amber.shade100
                  : const Color(0xffE3F2FD),
              foregroundColor: isVehicle
                  ? Colors.amber.shade900
                  : const Color(0xff1565C0),
              child: Icon(
                  isVehicle ? Icons.local_shipping_rounded : Icons.store_rounded),
            ),
            title: Text(hub.name,
                style: const TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 16)),
            subtitle: Text(
              '${hub.hubTypeLabel}${hub.description != null && hub.description!.isNotEmpty ? ' — ${hub.description}' : ''}',
              style: const TextStyle(color: Color(0xff64748B)),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _StatusBadge(isActive: hub.isActive),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.edit_outlined, size: 20),
                  onPressed: () => _showEditDialog(context, hub),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showEditDialog(BuildContext context, Hub hub) {
    showDialog(
      context: context,
      builder: (_) => _HubFormDialog(
        initial: hub,
        onSave: (values) =>
            context.read<HubsCubit>().updateHub(hub.id, values),
      ),
    );
  }
}

// ─── Stock tab ───────────────────────────────────────────────────────────────

class _StockTab extends StatelessWidget {
  final List<dynamic> stock;
  const _StockTab({required this.stock});

  @override
  Widget build(BuildContext context) {
    if (stock.isEmpty) {
      return const Center(child: Text('لا يوجد مخزون مسجّل حالياً'));
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Card(
        elevation: 2,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: DataTable(
          columns: const [
            DataColumn(label: Text('الموقع')),
            DataColumn(label: Text('المنتج')),
            DataColumn(label: Text('الكمية الحالية')),
            DataColumn(label: Text('الوحدة')),
            DataColumn(label: Text('متوسط التكلفة (WAC)')),
            DataColumn(label: Text('القيمة الإجمالية')),
            DataColumn(label: Text('إجراءات')),
          ],
          rows: stock.map((s) {
            final wac = s.currentWac ?? 0.0;
            final value = s.quantity * wac;
            return DataRow(cells: [
              DataCell(Text(s.hubName ?? '—', style: const TextStyle(fontWeight: FontWeight.bold))),
              DataCell(Text(s.productName ?? '—')),
              DataCell(Text(
                s.quantity.toStringAsFixed(1),
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: s.quantity > 0 ? Colors.green.shade800 : Colors.red.shade800,
                ),
              )),
              DataCell(Text(s.productUnit ?? '—')),
              DataCell(Text('${wac.toStringAsFixed(2)} ج')),
              DataCell(Text('${value.toStringAsFixed(2)} ج')),
              DataCell(
                OutlinedButton.icon(
                  onPressed: () {
                    showDialog(
                      context: context,
                      builder: (_) => MultiBlocProvider(
                        providers: [
                          BlocProvider.value(value: context.read<HubsCubit>()),
                          BlocProvider.value(value: context.read<ProductsCubit>()),
                        ],
                        child: StockReconciliationDialog(
                          initialHub: Hub(
                            id: s.hubId,
                            name: s.hubName ?? '',
                            hubType: 'warehouse',
                            isActive: true,
                            createdAt: '',
                          ),
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.tune, size: 16),
                  label: const Text('تسوية جرد', style: TextStyle(fontSize: 12)),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  ),
                ),
              ),
            ]);
          }).toList(),
        ),
      ),
    );
  }
}

// ─── Reconciliations & Returns Tab ──────────────────────────────────────────

class _ReconciliationsAndReturnsTab extends StatefulWidget {
  const _ReconciliationsAndReturnsTab();

  @override
  State<_ReconciliationsAndReturnsTab> createState() => _ReconciliationsAndReturnsTabState();
}

class _ReconciliationsAndReturnsTabState extends State<_ReconciliationsAndReturnsTab> {
  List<Map<String, dynamic>> _reconciliations = [];
  List<Map<String, dynamic>> _returns = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final db = di.sl<DatabaseService>();
      final recs = await db.query('''
        SELECT r.*, h.name as hub_name, p.name as product_name, p.unit as product_unit
        FROM stock_reconciliations r
        JOIN hubs h ON h.id = r.hub_id
        JOIN products p ON p.id = r.product_id
        ORDER BY r.id DESC LIMIT 50
      ''');
      final rets = await db.query('''
        SELECT ret.*, h.name as hub_name, p.name as product_name, p.unit as product_unit,
               c.name as customer_name, s.name as supplier_name
        FROM returns ret
        JOIN hubs h ON h.id = ret.hub_id
        JOIN products p ON p.id = ret.product_id
        LEFT JOIN customers c ON c.id = ret.customer_id
        LEFT JOIN suppliers s ON s.id = ret.supplier_id
        ORDER BY ret.id DESC LIMIT 50
      ''');

      if (mounted) {
        setState(() {
          _reconciliations = recs;
          _returns = rets;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Action Buttons Bar
          Wrap(
            spacing: 12,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 10,
                children: [
                  ElevatedButton.icon(
                    onPressed: () async {
                      final res = await showDialog(
                        context: context,
                        builder: (_) => MultiBlocProvider(
                          providers: [
                            BlocProvider.value(value: context.read<HubsCubit>()),
                            BlocProvider.value(value: context.read<ProductsCubit>()),
                          ],
                          child: const StockReconciliationDialog(),
                        ),
                      );
                      if (res == true) _loadData();
                    },
                    icon: const Icon(Icons.fact_check_outlined, size: 18),
                    label: const Text('تسوية جرد فعلي لموقع'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xff1565C0),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: () async {
                      final res = await showDialog(
                        context: context,
                        builder: (_) => MultiBlocProvider(
                          providers: [
                            BlocProvider.value(value: context.read<CustomersCubit>()),
                            BlocProvider.value(value: context.read<HubsCubit>()),
                            BlocProvider.value(value: context.read<ProductsCubit>()),
                          ],
                          child: const SaleReturnDialog(),
                        ),
                      );
                      if (res == true) _loadData();
                    },
                    icon: const Icon(Icons.keyboard_return, size: 18),
                    label: const Text('تسجيل مرتجع مبيعات (عميل)'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange.shade800,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: () async {
                      final res = await showDialog(
                        context: context,
                        builder: (_) => MultiBlocProvider(
                          providers: [
                            BlocProvider.value(value: context.read<SuppliersCubit>()),
                            BlocProvider.value(value: context.read<HubsCubit>()),
                            BlocProvider.value(value: context.read<ProductsCubit>()),
                          ],
                          child: const PurchaseReturnDialog(),
                        ),
                      );
                      if (res == true) _loadData();
                    },
                    icon: const Icon(Icons.assignment_return, size: 18),
                    label: const Text('تسجيل مرتجع مشتريات (مورد)'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.deepPurple.shade700,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                  ),
                ],
              ),
              IconButton(
                onPressed: _loadData,
                icon: const Icon(Icons.refresh),
                tooltip: 'تحديث البيانات',
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Reconciliations section
          const Text(
            'سجل تسويات الجرد الفعلية (عجز / زيادة / تالف)',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          _loading
              ? const Center(child: CircularProgressIndicator())
              : _reconciliations.isEmpty
                  ? Card(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Center(child: Text('لا توجد تسويات جرد مسجلة حتى الآن', style: TextStyle(color: Colors.grey.shade600))),
                      ),
                    )
                  : Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          columns: const [
                            DataColumn(label: Text('رقم التسوية')),
                            DataColumn(label: Text('الموقع')),
                            DataColumn(label: Text('المنتج')),
                            DataColumn(label: Text('الرصيد الدفتري')),
                            DataColumn(label: Text('الرصيد الفعلي')),
                            DataColumn(label: Text('الفرق')),
                            DataColumn(label: Text('السبب')),
                            DataColumn(label: Text('التاريخ')),
                          ],
                          rows: _reconciliations.map((r) {
                            final diff = (r['difference_quantity'] as num?)?.toDouble() ?? 0.0;
                            final reasonStr = r['reason'] == 'shortage_loss'
                                ? 'عجز / فقد'
                                : (r['reason'] == 'damaged'
                                    ? 'تالف'
                                    : (r['reason'] == 'surplus_gain' ? 'زيادة' : 'تصحيح'));
                            return DataRow(cells: [
                              DataCell(Text('${r['reconciliation_ref']}', style: const TextStyle(fontFamily: 'monospace', fontSize: 11))),
                              DataCell(Text('${r['hub_name']}')),
                              DataCell(Text('${r['product_name']}')),
                              DataCell(Text('${(r['system_quantity'] as num?)?.toStringAsFixed(1)}')),
                              DataCell(Text('${(r['physical_quantity'] as num?)?.toStringAsFixed(1)}', style: const TextStyle(fontWeight: FontWeight.bold))),
                              DataCell(Text(
                                '${diff >= 0 ? '+' : ''}${diff.toStringAsFixed(1)}',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: diff >= 0 ? Colors.green.shade800 : Colors.red.shade800,
                                ),
                              )),
                              DataCell(Text(reasonStr)),
                              DataCell(Text('${r['reconciliation_date']}')),
                            ]);
                          }).toList(),
                        ),
                      ),
                    ),
          const SizedBox(height: 32),

          // Returns section
          const Text(
            'سجل المرتجعات (مرتجع مبيعات / مشتريات)',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          _loading
              ? const SizedBox.shrink()
              : _returns.isEmpty
                  ? Card(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Center(child: Text('لا توجد مرتجعات مسجلة حتى الآن', style: TextStyle(color: Colors.grey.shade600))),
                      ),
                    )
                  : Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          columns: const [
                            DataColumn(label: Text('رقم المرتجع')),
                            DataColumn(label: Text('النوع')),
                            DataColumn(label: Text('الطرف (عميل/مورد)')),
                            DataColumn(label: Text('الموقع')),
                            DataColumn(label: Text('المنتج')),
                            DataColumn(label: Text('الكمية')),
                            DataColumn(label: Text('سعر الوحدة')),
                            DataColumn(label: Text('إجمالي القيمة')),
                            DataColumn(label: Text('التاريخ')),
                          ],
                          rows: _returns.map((ret) {
                            final isSale = ret['return_type'] == 'customer_sale_return';
                            final party = isSale ? (ret['customer_name'] ?? '—') : (ret['supplier_name'] ?? '—');
                            final totalVal = ((ret['quantity'] as num?)?.toDouble() ?? 0.0) * ((ret['return_price'] as num?)?.toDouble() ?? 0.0);
                            return DataRow(cells: [
                              DataCell(Text('${ret['return_ref']}', style: const TextStyle(fontFamily: 'monospace', fontSize: 11))),
                              DataCell(Text(
                                isSale ? 'مرتجع مبيعات' : 'مرتجع مشتريات',
                                style: TextStyle(color: isSale ? Colors.orange.shade800 : Colors.deepPurple.shade700, fontWeight: FontWeight.bold),
                              )),
                              DataCell(Text('$party')),
                              DataCell(Text('${ret['hub_name']}')),
                              DataCell(Text('${ret['product_name']}')),
                              DataCell(Text('${(ret['quantity'] as num?)?.toStringAsFixed(1)}')),
                              DataCell(Text('${(ret['return_price'] as num?)?.toStringAsFixed(2)} ج')),
                              DataCell(Text('${totalVal.toStringAsFixed(2)} ج', style: const TextStyle(fontWeight: FontWeight.bold))),
                              DataCell(Text('${ret['return_date']}')),
                            ]);
                          }).toList(),
                        ),
                      ),
                    ),
        ],
      ),
    );
  }
}

// ─── Status badge ────────────────────────────────────────────────────────────

class _StatusBadge extends StatelessWidget {
  final bool isActive;
  const _StatusBadge({required this.isActive});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isActive ? Colors.green.shade50 : Colors.red.shade50,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isActive ? Colors.green.shade200 : Colors.red.shade200,
        ),
      ),
      child: Text(
        isActive ? 'نشط' : 'معطّل',
        style: TextStyle(
          color: isActive ? Colors.green.shade800 : Colors.red.shade800,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

// ─── Hub form dialog ─────────────────────────────────────────────────────────

class _HubFormDialog extends StatefulWidget {
  final Hub? initial;
  final Future<void> Function(Map<String, Object?> values) onSave;

  const _HubFormDialog({this.initial, required this.onSave});

  @override
  State<_HubFormDialog> createState() => _HubFormDialogState();
}

class _HubFormDialogState extends State<_HubFormDialog> {
  late final TextEditingController _name;
  late final TextEditingController _description;
  late String _hubType;
  bool _saving = false;
  String? _nameError;

  static const _types = ['warehouse', 'vehicle'];
  static const _typeLabels = {'warehouse': 'مخزن / ثلاجة', 'vehicle': 'سيارة'};

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.initial?.name ?? '');
    _description =
        TextEditingController(text: widget.initial?.description ?? '');
    _hubType = widget.initial?.hubType ?? _types.first;
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.initial != null;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: SizedBox(
          width: 460,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(isEdit ? 'تعديل موقع' : 'إضافة موقع جديد',
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 20),

                // Name
                TextField(
                  controller: _name,
                  decoration: InputDecoration(
                    labelText: 'اسم الموقع *',
                    errorText: _nameError,
                    border: const OutlineInputBorder(),
                  ),
                  onChanged: (_) => setState(() => _nameError = null),
                ),
                const SizedBox(height: 14),

                // Type
                DropdownButtonFormField<String>(
                  value: _hubType,
                  decoration: const InputDecoration(
                      labelText: 'النوع', border: OutlineInputBorder()),
                  items: _types
                      .map((t) => DropdownMenuItem(
                          value: t, child: Text(_typeLabels[t]!)))
                      .toList(),
                  onChanged: (v) => setState(() => _hubType = v!),
                ),
                const SizedBox(height: 14),

                // Description
                TextField(
                  controller: _description,
                  decoration: const InputDecoration(
                      labelText: 'الوصف (اختياري)',
                      border: OutlineInputBorder()),
                  maxLines: 2,
                ),
                const SizedBox(height: 24),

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
      setState(() => _nameError = 'اسم الموقع مطلوب');
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.onSave({
        'name': _name.text.trim(),
        'hub_type': _hubType,
        'description': _description.text.trim().isEmpty
            ? null
            : _description.text.trim(),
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
