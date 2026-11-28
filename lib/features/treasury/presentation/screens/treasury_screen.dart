import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../../../core/di/injection.dart' as di;
import '../../../../core/services/treasury_service.dart';
import '../../../hubs/domain/entities/hub.dart';
import '../../../hubs/domain/repositories/hubs_repository.dart';

class TreasuryScreen extends StatefulWidget {
  const TreasuryScreen({super.key});

  @override
  State<TreasuryScreen> createState() => _TreasuryScreenState();
}

class _TreasuryScreenState extends State<TreasuryScreen> {
  double _treasuryBalance = 0.0;
  List<TreasuryEntry> _transactions = [];
  List<DriverCustodyRecord> _custodies = [];
  bool _isLoading = true;
  String _typeFilter = 'all';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final treasury = di.sl<TreasuryService>();
      final bal = await treasury.getBalance();
      final txs = await treasury.getTransactions(type: _typeFilter);
      final csts = await treasury.getDriverCustodies();

      if (mounted) {
        setState(() {
          _treasuryBalance = bal;
          _transactions = txs;
          _custodies = csts;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showCashInDialog() {
    showDialog(
      context: context,
      builder: (_) => _CashTransactionDialog(
        title: 'إيداع نقدي في الخزينة',
        isCashIn: true,
        onSubmitted: (type, amount, date, notes) async {
          await di.sl<TreasuryService>().recordTransaction(
            type: type,
            amount: amount,
            date: date,
            notes: notes,
          );
          _loadData();
        },
      ),
    );
  }

  void _showCashOutDialog() {
    showDialog(
      context: context,
      builder: (_) => _CashTransactionDialog(
        title: 'صرف نقدي من الخزينة',
        isCashIn: false,
        onSubmitted: (type, amount, date, notes) async {
          await di.sl<TreasuryService>().recordTransaction(
            type: type,
            amount: -amount,
            date: date,
            notes: notes,
          );
          _loadData();
        },
      ),
    );
  }

  void _showGiveAdvanceDialog() {
    showDialog(
      context: context,
      builder: (_) => _GiveAdvanceDialog(
        onSubmitted: (driverId, driverName, hubId, amount, date, notes) async {
          await di.sl<TreasuryService>().giveDriverAdvance(
            driverId: driverId,
            driverName: driverName,
            hubId: hubId,
            amount: amount,
            date: date,
            notes: notes,
          );
          _loadData();
        },
      ),
    );
  }

  void _showSettleCustodyDialog(DriverCustodyRecord custody) {
    showDialog(
      context: context,
      builder: (_) => _SettleCustodyDialog(
        custody: custody,
        onSubmitted: (settledAmount, date, notes) async {
          await di.sl<TreasuryService>().settleDriverCustody(
            custodyId: custody.id,
            settledAmount: settledAmount,
            date: date,
            notes: notes,
          );
          _loadData();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: DefaultTabController(
        length: 2,
        child: Scaffold(
          backgroundColor: const Color(0xffF8FAFC),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Container(
                color: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                child: Row(
                  children: [
                    const Icon(Icons.account_balance_wallet_rounded, color: Color(0xff1565C0), size: 28),
                    const SizedBox(width: 12),
                    const Text(
                      'الخزينة والسيولة النقدية وعهد السائقين',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.refresh),
                      tooltip: 'تحديث',
                      onPressed: _loadData,
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),

              // KPI Row
              Container(
                color: Colors.white,
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final isNarrow = constraints.maxWidth < 900;
                    final balanceCard = Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xff1565C0), Color(0xff0D47A1)],
                        ),
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xff1565C0).withOpacity(0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('رصيد الخزينة الفعلي الحالي', style: TextStyle(color: Colors.white70, fontSize: 13)),
                          const SizedBox(height: 6),
                          _isLoading
                              ? const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                              : Text(
                                  '${_treasuryBalance.toStringAsFixed(2)} جنيه',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 24,
                                  ),
                                ),
                        ],
                      ),
                    );

                    final actionButtons = Wrap(
                      spacing: 12,
                      runSpacing: 10,
                      children: [
                        ElevatedButton.icon(
                          onPressed: _showCashInDialog,
                          icon: const Icon(Icons.arrow_downward, color: Colors.white),
                          label: const Text('إيداع نقدي'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green.shade700,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                        ElevatedButton.icon(
                          onPressed: _showCashOutDialog,
                          icon: const Icon(Icons.arrow_upward, color: Colors.white),
                          label: const Text('صرف نقدي'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red.shade700,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                        ElevatedButton.icon(
                          onPressed: _showGiveAdvanceDialog,
                          icon: const Icon(Icons.person_add_alt_1_outlined, color: Colors.white),
                          label: const Text('صرف سلفة سائق'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.amber.shade900,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ],
                    );

                    if (isNarrow) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          balanceCard,
                          const SizedBox(height: 14),
                          actionButtons,
                        ],
                      );
                    }

                    return Row(
                      children: [
                        Expanded(child: balanceCard),
                        const SizedBox(width: 16),
                        actionButtons,
                      ],
                    );
                  },
                ),
              ),

              // Tabs bar
              const TabBar(
                labelColor: Color(0xff1565C0),
                unselectedLabelColor: Color(0xff64748B),
                indicatorColor: Color(0xff1565C0),
                tabs: [
                  Tab(text: 'سجل حركات الخزينة'),
                  Tab(text: 'سلف وعهد السائقين'),
                ],
              ),
              const Divider(height: 1),

              // Tab View
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : TabBarView(
                        children: [
                          _buildTransactionsTab(),
                          _buildCustodiesTab(),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTransactionsTab() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Text('تصفية حسب نوع الحركة: ', style: TextStyle(fontSize: 14)),
              const SizedBox(width: 8),
              DropdownButton<String>(
                value: _typeFilter,
                items: const [
                  DropdownMenuItem(value: 'all', child: Text('جميع الحركات')),
                  DropdownMenuItem(value: 'collection', child: Text('تحصيلات عملاء')),
                  DropdownMenuItem(value: 'supplier_payment', child: Text('سداد موردين')),
                  DropdownMenuItem(value: 'expense', child: Text('مصروفات عامة')),
                  DropdownMenuItem(value: 'driver_advance', child: Text('سلف سائقين')),
                  DropdownMenuItem(value: 'capital_deposit', child: Text('إيداعات رأس مال')),
                  DropdownMenuItem(value: 'withdrawal', child: Text('مسحوبات')),
                ],
                onChanged: (v) {
                  if (v != null) {
                    setState(() => _typeFilter = v);
                    _loadData();
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: _transactions.isEmpty
                ? const Center(child: Text('لا توجد حركات نقدية مسجلة في هذه الفترة'))
                : Card(
                    elevation: 1.5,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: SingleChildScrollView(
                      child: DataTable(
                        columns: const [
                          DataColumn(label: Text('رقم الحركة')),
                          DataColumn(label: Text('نوع الحركة')),
                          DataColumn(label: Text('المبلغ')),
                          DataColumn(label: Text('التاريخ')),
                          DataColumn(label: Text('ملاحظات')),
                        ],
                        rows: _transactions.map((t) {
                          final isPositive = t.amount > 0;
                          return DataRow(cells: [
                            DataCell(Text(t.transactionRef, style: const TextStyle(fontFamily: 'monospace', fontSize: 11))),
                            DataCell(Text(t.typeLabel)),
                            DataCell(Text(
                              '${isPositive ? '+' : ''}${t.amount.toStringAsFixed(2)} ج',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: isPositive ? Colors.green.shade800 : Colors.red.shade800,
                              ),
                            )),
                            DataCell(Text(t.date)),
                            DataCell(Text(t.notes ?? '—')),
                          ]);
                        }).toList(),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildCustodiesTab() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: _custodies.isEmpty
          ? const Center(child: Text('لا توجد سلف أو عهد سائقين مسجلة'))
          : Card(
              elevation: 1.5,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: SingleChildScrollView(
                child: DataTable(
                  columns: const [
                    DataColumn(label: Text('رقم العهدة')),
                    DataColumn(label: Text('اسم السائق')),
                    DataColumn(label: Text('نوع العهدة')),
                    DataColumn(label: Text('المبلغ')),
                    DataColumn(label: Text('التاريخ')),
                    DataColumn(label: Text('الحالة')),
                    DataColumn(label: Text('ملاحظات')),
                    DataColumn(label: Text('إجراءات')),
                  ],
                  rows: _custodies.map((c) {
                    final isPending = c.status == 'pending';
                    return DataRow(cells: [
                      DataCell(Text(c.custodyRef, style: const TextStyle(fontFamily: 'monospace', fontSize: 11))),
                      DataCell(Text(c.driverName, style: const TextStyle(fontWeight: FontWeight.bold))),
                      DataCell(Text(c.typeLabel)),
                      DataCell(Text('${c.amount.toStringAsFixed(2)} ج', style: const TextStyle(fontWeight: FontWeight.bold))),
                      DataCell(Text(c.date)),
                      DataCell(
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: isPending ? Colors.amber.shade100 : Colors.green.shade100,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            isPending ? 'معلقة (ذمة)' : 'تمت التسوية',
                            style: TextStyle(
                              fontSize: 12,
                              color: isPending ? Colors.amber.shade900 : Colors.green.shade800,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      DataCell(Text(c.notes ?? '—')),
                      DataCell(
                        isPending
                            ? ElevatedButton(
                                onPressed: () => _showSettleCustodyDialog(c),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.teal.shade700,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                ),
                                child: const Text('تسوية', style: TextStyle(fontSize: 12)),
                              )
                            : const Text('—'),
                      ),
                    ]);
                  }).toList(),
                ),
              ),
            ),
    );
  }
}

// ── Cash In / Out Dialog ──────────────────────────────────────────────────────

class _CashTransactionDialog extends StatefulWidget {
  final String title;
  final bool isCashIn;
  final Future<void> Function(String type, double amount, String date, String? notes) onSubmitted;

  const _CashTransactionDialog({
    required this.title,
    required this.isCashIn,
    required this.onSubmitted,
  });

  @override
  State<_CashTransactionDialog> createState() => _CashTransactionDialogState();
}

class _CashTransactionDialogState extends State<_CashTransactionDialog> {
  final _amountController = TextEditingController();
  final _notesController = TextEditingController();
  late String _selectedType;
  DateTime _date = DateTime.now();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _selectedType = widget.isCashIn ? 'capital_deposit' : 'expense';
  }

  @override
  void dispose() {
    _amountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 450,
          maxHeight: MediaQuery.sizeOf(context).height * 0.88,
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                Text(widget.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const Divider(height: 20),
                DropdownButtonFormField<String>(
                  value: _selectedType,
                  decoration: const InputDecoration(labelText: 'النوع', border: OutlineInputBorder()),
                  items: widget.isCashIn
                      ? const [
                          DropdownMenuItem(value: 'capital_deposit', child: Text('إيداع رأس مال إضافي')),
                          DropdownMenuItem(value: 'collection', child: Text('تحصيل نقدي مباشر')),
                        ]
                      : const [
                          DropdownMenuItem(value: 'expense', child: Text('مصروفات عامة ونثرية')),
                          DropdownMenuItem(value: 'withdrawal', child: Text('مسحوبات شخصية للشريك/المالك')),
                        ],
                  onChanged: (v) => setState(() => _selectedType = v!),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _amountController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'المبلغ (جنيه) *', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: () async {
                    final p = await showDatePicker(
                      context: context,
                      initialDate: _date,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2035),
                    );
                    if (p != null) setState(() => _date = p);
                  },
                  icon: const Icon(Icons.calendar_today, size: 16),
                  label: Text(DateFormat('yyyy-MM-dd').format(_date)),
                  style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _notesController,
                  decoration: const InputDecoration(labelText: 'بيان / ملاحظات', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
                    const SizedBox(width: 12),
                    ElevatedButton(
                      onPressed: _saving
                          ? null
                          : () async {
                              final amt = double.tryParse(_amountController.text) ?? 0.0;
                              if (amt <= 0) return;
                              setState(() => _saving = true);
                              final dStr = DateFormat('yyyy-MM-dd').format(_date);
                              await widget.onSubmitted(_selectedType, amt, dStr, _notesController.text.trim().isEmpty ? null : _notesController.text.trim());
                              if (mounted) Navigator.pop(context);
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: widget.isCashIn ? Colors.green.shade700 : Colors.red.shade700,
                        foregroundColor: Colors.white,
                      ),
                      child: Text(_saving ? 'جارٍ الحفظ...' : 'حفظ الحركة'),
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

// ── Give Driver Advance Dialog ────────────────────────────────────────────────

class _GiveAdvanceDialog extends StatefulWidget {
  final Future<void> Function(int driverId, String driverName, int? hubId, double amount, String date, String? notes) onSubmitted;

  const _GiveAdvanceDialog({required this.onSubmitted});

  @override
  State<_GiveAdvanceDialog> createState() => _GiveAdvanceDialogState();
}

class _GiveAdvanceDialogState extends State<_GiveAdvanceDialog> {
  final _driverNameController = TextEditingController();
  final _amountController = TextEditingController();
  final _notesController = TextEditingController();
  Hub? _selectedVehicle;
  List<Hub> _vehicles = [];
  DateTime _date = DateTime.now();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadVehicles();
  }

  Future<void> _loadVehicles() async {
    try {
      final hubsRepo = di.sl<HubsRepository>();
      final list = await hubsRepo.getAllHubs();
      if (mounted) {
        setState(() {
          _vehicles = list.where((h) => h.hubType == 'vehicle').toList();
        });
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _driverNameController.dispose();
    _amountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 450,
          maxHeight: MediaQuery.sizeOf(context).height * 0.88,
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                const Text('صرف سلفة أو عهدة لسائق / مندوب', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const Divider(height: 20),
                TextFormField(
                  controller: _driverNameController,
                  decoration: const InputDecoration(labelText: 'اسم السائق / المندوب *', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 14),
                if (_vehicles.isNotEmpty) ...[
                  Builder(
                    builder: (context) {
                      final uniqueVehicles = {for (final v in _vehicles) v.id: v}.values.toList();
                      final currentVehicle = uniqueVehicles.where((v) => v.id == _selectedVehicle?.id).firstOrNull;
                      return DropdownButtonFormField<int>(
                        value: currentVehicle?.id,
                        decoration: const InputDecoration(labelText: 'السيارة المرتبطة (اختياري)', border: OutlineInputBorder()),
                        items: [
                          const DropdownMenuItem<int>(value: null, child: Text('بدون سيارة محددة')),
                          ...uniqueVehicles.map((v) => DropdownMenuItem<int>(value: v.id, child: Text(v.name))),
                        ],
                        onChanged: (id) => setState(() => _selectedVehicle = id == null ? null : uniqueVehicles.where((v) => v.id == id).firstOrNull),
                      );
                    },
                  ),
                  const SizedBox(height: 14),
                ],
                TextFormField(
                  controller: _amountController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'مبلغ السلفة (جنيه) *', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: () async {
                    final p = await showDatePicker(
                      context: context,
                      initialDate: _date,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2035),
                    );
                    if (p != null) setState(() => _date = p);
                  },
                  icon: const Icon(Icons.calendar_today, size: 16),
                  label: Text(DateFormat('yyyy-MM-dd').format(_date)),
                  style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _notesController,
                  decoration: const InputDecoration(labelText: 'ملاحظات / سبب السلفة', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
                    const SizedBox(width: 12),
                    ElevatedButton(
                      onPressed: _saving
                          ? null
                          : () async {
                              final name = _driverNameController.text.trim();
                              final amt = double.tryParse(_amountController.text) ?? 0.0;
                              if (name.isEmpty || amt <= 0) return;
                              setState(() => _saving = true);
                              final dStr = DateFormat('yyyy-MM-dd').format(_date);
                              await widget.onSubmitted(
                                1, // default driverId
                                name,
                                _selectedVehicle?.id,
                                amt,
                                dStr,
                                _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
                              );
                              if (mounted) Navigator.pop(context);
                            },
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.amber.shade900, foregroundColor: Colors.white),
                      child: Text(_saving ? 'جارٍ الحفظ...' : 'صرف وترحيل'),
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

// ── Settle Driver Custody Dialog ──────────────────────────────────────────────

class _SettleCustodyDialog extends StatefulWidget {
  final DriverCustodyRecord custody;
  final Future<void> Function(double settledAmount, String date, String? notes) onSubmitted;

  const _SettleCustodyDialog({required this.custody, required this.onSubmitted});

  @override
  State<_SettleCustodyDialog> createState() => _SettleCustodyDialogState();
}

class _SettleCustodyDialogState extends State<_SettleCustodyDialog> {
  late final TextEditingController _amountController;
  final _notesController = TextEditingController();
  DateTime _date = DateTime.now();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController(text: widget.custody.amount.toStringAsFixed(2));
  }

  @override
  void dispose() {
    _amountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 450,
          maxHeight: MediaQuery.sizeOf(context).height * 0.88,
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                Text('تسوية عهدة السائق: ${widget.custody.driverName}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const Divider(height: 20),
                Text('قيمة العهدة الأصلية: ${widget.custody.amount.toStringAsFixed(2)} جنيه', style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _amountController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'المبلغ المردود للخزينة (جنيه) *', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: () async {
                    final p = await showDatePicker(
                      context: context,
                      initialDate: _date,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2035),
                    );
                    if (p != null) setState(() => _date = p);
                  },
                  icon: const Icon(Icons.calendar_today, size: 16),
                  label: Text(DateFormat('yyyy-MM-dd').format(_date)),
                  style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _notesController,
                  decoration: const InputDecoration(labelText: 'ملاحظات التسوية', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
                    const SizedBox(width: 12),
                    ElevatedButton(
                      onPressed: _saving
                          ? null
                          : () async {
                              final amt = double.tryParse(_amountController.text) ?? 0.0;
                              if (amt <= 0) return;
                              setState(() => _saving = true);
                              final dStr = DateFormat('yyyy-MM-dd').format(_date);
                              await widget.onSubmitted(
                                amt,
                                dStr,
                                _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
                              );
                              if (mounted) Navigator.pop(context);
                            },
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.teal.shade700, foregroundColor: Colors.white),
                      child: Text(_saving ? 'جارٍ الحفظ...' : 'تأكيد التسوية'),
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
