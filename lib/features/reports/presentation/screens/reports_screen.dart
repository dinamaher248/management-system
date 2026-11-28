import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../../../core/di/injection.dart' as di;
import '../../../../core/services/reporting_service.dart';
import '../../../../core/utils/app_colors.dart';
import '../../../../core/utils/widgets/kpi_card.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  DateTime? _fromDate;
  DateTime? _toDate;
  String _datePreset = 'month'; // 'all', 'today', 'month', 'custom'

  FinancialStatement? _statement;
  List<StockValuationSummary> _stockValuation = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _applyPreset('month');
  }

  void _applyPreset(String preset) {
    final now = DateTime.now();
    setState(() {
      _datePreset = preset;
      if (preset == 'today') {
        _fromDate = DateTime(now.year, now.month, now.day);
        _toDate = DateTime(now.year, now.month, now.day);
      } else if (preset == 'month') {
        _fromDate = DateTime(now.year, now.month, 1);
        _toDate = DateTime(now.year, now.month, now.day);
      } else if (preset == 'all') {
        _fromDate = null;
        _toDate = null;
      }
    });
    _loadReport();
  }

  Future<void> _loadReport() async {
    setState(() => _isLoading = true);
    try {
      final reporting = di.sl<ReportingService>();
      final fStr = _fromDate != null ? DateFormat('yyyy-MM-dd').format(_fromDate!) : null;
      final tStr = _toDate != null ? DateFormat('yyyy-MM-dd').format(_toDate!) : null;

      final stmt = await reporting.getFinancialStatement(fromDate: fStr, toDate: tStr);
      final stockVal = await reporting.getStockValuationReport();

      if (mounted) {
        setState(() {
          _statement = stmt;
          _stockValuation = stockVal;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  double get _totalStockValue =>
      _stockValuation.fold(0.0, (acc, item) => acc + item.carryingValue);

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
                    const Icon(Icons.analytics_rounded, color: Color(0xff1565C0), size: 28),
                    const SizedBox(width: 12),
                    const Text(
                      'التقارير المالية والأرباح وتقييم المخزون',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.refresh),
                      tooltip: 'تحديث البيانات',
                      onPressed: _loadReport,
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),

              // Filter bar
              Container(
                color: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      const Text('الفترة الزمنية:', style: TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(width: 12),
                      ChoiceChip(
                        label: const Text('هذا الشهر'),
                        selected: _datePreset == 'month',
                        onSelected: (_) => _applyPreset('month'),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text('اليوم'),
                        selected: _datePreset == 'today',
                        onSelected: (_) => _applyPreset('today'),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text('الكل (تاريخي)'),
                        selected: _datePreset == 'all',
                        onSelected: (_) => _applyPreset('all'),
                      ),
                      const SizedBox(width: 16),
                      // From Date picker
                      OutlinedButton.icon(
                        onPressed: () async {
                          final p = await showDatePicker(
                            context: context,
                            initialDate: _fromDate ?? DateTime.now(),
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2035),
                          );
                          if (p != null) {
                            setState(() {
                              _fromDate = p;
                              _datePreset = 'custom';
                            });
                            _loadReport();
                          }
                        },
                        icon: const Icon(Icons.calendar_today, size: 14),
                        label: Text(_fromDate != null ? DateFormat('yyyy-MM-dd').format(_fromDate!) : 'من تاريخ'),
                      ),
                      const SizedBox(width: 8),
                      // To Date picker
                      OutlinedButton.icon(
                        onPressed: () async {
                          final p = await showDatePicker(
                            context: context,
                            initialDate: _toDate ?? DateTime.now(),
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2035),
                          );
                          if (p != null) {
                            setState(() {
                              _toDate = p;
                              _datePreset = 'custom';
                            });
                            _loadReport();
                          }
                        },
                        icon: const Icon(Icons.event, size: 14),
                        label: Text(_toDate != null ? DateFormat('yyyy-MM-dd').format(_toDate!) : 'إلى تاريخ'),
                      ),
                    ],
                  ),
                ),
              ),

              // Tabs
              const TabBar(
                labelColor: Color(0xff1565C0),
                unselectedLabelColor: Color(0xff64748B),
                indicatorColor: Color(0xff1565C0),
                tabs: [
                  Tab(text: 'قائمة الأرباح والخسائر (P&L)'),
                  Tab(text: 'تقييم المخزون برأس المال العامل'),
                ],
              ),
              const Divider(height: 1),

              // Body
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : TabBarView(
                        children: [
                          _buildProfitAndLossTab(),
                          _buildStockValuationTab(),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProfitAndLossTab() {
    final s = _statement;
    if (s == null) return const SizedBox.shrink();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 5 Financial KPIs
          LayoutBuilder(
            builder: (context, constraints) {
              final itemWidth = (constraints.maxWidth - 48) / 5 > 190
                  ? (constraints.maxWidth - 48) / 5
                  : 190.0;
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    SizedBox(
                      width: itemWidth,
                      child: KpiCard(
                        isExpanded: false,
                        title: 'إجمالي المبيعات',
                        value: '${s.totalRevenue.toStringAsFixed(0)} ج',
                        icon: Icons.point_of_sale,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: itemWidth,
                      child: KpiCard(
                        isExpanded: false,
                        title: 'تكلفة البضاعة (COGS)',
                        value: '${s.totalCogs.toStringAsFixed(0)} ج',
                        icon: Icons.receipt_long,
                        color: Colors.blueGrey,
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: itemWidth,
                      child: KpiCard(
                        isExpanded: false,
                        title: 'مجمل الربح',
                        value: '${s.grossProfit.toStringAsFixed(0)} ج',
                        icon: Icons.trending_up,
                        color: s.grossProfit >= 0 ? AppColors.success : AppColors.danger,
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: itemWidth,
                      child: KpiCard(
                        isExpanded: false,
                        title: 'المصروفات التشغيلية',
                        value: '${s.totalOperatingExpenses.toStringAsFixed(0)} ج',
                        icon: Icons.money_off,
                        color: AppColors.warning,
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: itemWidth,
                      child: KpiCard(
                        isExpanded: false,
                        title: 'صافي الربح النهائي',
                        value: '${s.netProfit.toStringAsFixed(0)} ج',
                        icon: Icons.account_balance,
                        color: s.netProfit >= 0 ? Colors.green.shade800 : Colors.red.shade900,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 28),

          // Product Profit Breakdown Table
          const Text(
            'تحليل ربحية المنتجات (وفقاً لتكلفة المتوسط المرجح WAC عند البيع)',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          s.productProfits.isEmpty
              ? Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Center(
                      child: Text('لا توجد مبيعات مسجلة في الفترة المحددة', style: TextStyle(color: Colors.grey.shade600)),
                    ),
                  ),
                )
              : Card(
                  elevation: 1.5,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      columns: const [
                        DataColumn(label: Text('المنتج')),
                        DataColumn(label: Text('الكمية المباعة')),
                        DataColumn(label: Text('الوحدة')),
                        DataColumn(label: Text('إجمالي الإيرادات')),
                        DataColumn(label: Text('تكلفة البضاعة (COGS)')),
                        DataColumn(label: Text('مجمل الربح')),
                        DataColumn(label: Text('هامش الربح %')),
                      ],
                      rows: s.productProfits.map((p) {
                        final isPositive = p.grossProfit >= 0;
                        return DataRow(cells: [
                          DataCell(Text(p.productName, style: const TextStyle(fontWeight: FontWeight.bold))),
                          DataCell(Text(p.quantitySold.toStringAsFixed(1))),
                          DataCell(Text(p.productUnit)),
                          DataCell(Text('${p.totalRevenue.toStringAsFixed(2)} ج')),
                          DataCell(Text('${p.totalCogs.toStringAsFixed(2)} ج')),
                          DataCell(Text(
                            '${p.grossProfit.toStringAsFixed(2)} ج',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: isPositive ? Colors.green.shade800 : Colors.red.shade800,
                            ),
                          )),
                          DataCell(Text(
                            '${p.marginPercentage.toStringAsFixed(1)}%',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: isPositive ? Colors.green.shade800 : Colors.red.shade800,
                            ),
                          )),
                        ]);
                      }).toList(),
                    ),
                  ),
                ),
          const SizedBox(height: 28),

          // Hub Profit Breakdown Table
          const Text(
            'تحليل الأرباح حسب منافذ البيع (المخازن والسيارات)',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          s.hubProfits.isEmpty
              ? Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Center(
                      child: Text('لا توجد مبيعات مسجلة للمواقع في هذه الفترة', style: TextStyle(color: Colors.grey.shade600)),
                    ),
                  ),
                )
              : Card(
                  elevation: 1.5,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      columns: const [
                        DataColumn(label: Text('الموقع / المنفذ')),
                        DataColumn(label: Text('نوع الموقع')),
                        DataColumn(label: Text('إجمالي الإيرادات')),
                        DataColumn(label: Text('تكلفة البضاعة المباعة')),
                        DataColumn(label: Text('الربح الإجمالي')),
                      ],
                      rows: s.hubProfits.map((h) {
                        final isPositive = h.grossProfit >= 0;
                        return DataRow(cells: [
                          DataCell(Text(h.hubName, style: const TextStyle(fontWeight: FontWeight.bold))),
                          DataCell(Text(h.hubType == 'vehicle' ? 'سيارة توزيع' : 'مخزن / ثلاجة')),
                          DataCell(Text('${h.totalRevenue.toStringAsFixed(2)} ج')),
                          DataCell(Text('${h.totalCogs.toStringAsFixed(2)} ج')),
                          DataCell(Text(
                            '${h.grossProfit.toStringAsFixed(2)} ج',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: isPositive ? Colors.green.shade800 : Colors.red.shade800,
                            ),
                          )),
                        ]);
                      }).toList(),
                    ),
                  ),
                ),
        ],
      ),
    );
  }

  Widget _buildStockValuationTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Total Valuation KPI
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xff1565C0), Color(0xff0D47A1)]),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('إجمالي القيمة الدفترية للمخزون (رأس المال في البضاعة)', style: TextStyle(color: Colors.white70, fontSize: 14)),
                    const SizedBox(height: 6),
                    Text(
                      '${_totalStockValue.toStringAsFixed(2)} جنيه',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 26),
                    ),
                  ],
                ),
                const Icon(Icons.inventory_2_outlined, color: Colors.white54, size: 48),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Valuation Table
          const Text(
            'تفاصيل تقييم المخزون الحالي في جميع المخازن والسيارات (الكمية × متوسط التكلفة WAC)',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          _stockValuation.isEmpty
              ? Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Center(
                      child: Text('لا يوجد مخزون حالي في النظام', style: TextStyle(color: Colors.grey.shade600)),
                    ),
                  ),
                )
              : Card(
                  elevation: 1.5,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      columns: const [
                        DataColumn(label: Text('الموقع')),
                        DataColumn(label: Text('نوع الموقع')),
                        DataColumn(label: Text('المنتج')),
                        DataColumn(label: Text('الكمية الحالية')),
                        DataColumn(label: Text('الوحدة')),
                        DataColumn(label: Text('متوسط التكلفة (WAC)')),
                        DataColumn(label: Text('القيمة الدفترية')),
                      ],
                      rows: _stockValuation.map((item) {
                        return DataRow(cells: [
                          DataCell(Text(item.hubName, style: const TextStyle(fontWeight: FontWeight.bold))),
                          DataCell(Text(item.hubType == 'vehicle' ? 'سيارة' : 'مخزن')),
                          DataCell(Text(item.productName)),
                          DataCell(Text(item.quantity.toStringAsFixed(1))),
                          DataCell(Text(item.unit)),
                          DataCell(Text('${item.currentWac.toStringAsFixed(2)} ج')),
                          DataCell(Text(
                            '${item.carryingValue.toStringAsFixed(2)} ج',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          )),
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
