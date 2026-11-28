import 'package:flutter/material.dart';

import '../../../../../core/database/database_service.dart';
import '../../../../../core/di/injection.dart' as di;

class DailyReportsTable extends StatefulWidget {
  const DailyReportsTable({super.key});

  @override
  State<DailyReportsTable> createState() => _DailyReportsTableState();
}

class _DayRow {
  final DateTime date;
  final double sales;
  final double collected;
  final double expenses;
  final double profit;

  _DayRow({
    required this.date,
    required this.sales,
    required this.collected,
    required this.expenses,
    required this.profit,
  });

  /// المتبقي (الديون على العملاء) لهذا اليوم
  /// = المبيعات - التحصيل (لا تقل عن صفر)
  double get remaining => (sales - collected) < 0 ? 0 : (sales - collected);
}

class _DailyReportsTableState extends State<DailyReportsTable> {
  final DatabaseService _db = di.sl<DatabaseService>();

  late int _selectedYear;
  late int _selectedMonth;
  int? _selectedDay;
  bool _onlyActiveDays = false;

  bool _loading = true;
  List<_DayRow> _rows = [];
  // ── إجماليات الشهر والسنة المختارين ──
  Map<String, double> _monthTotals = {};
  Map<String, double> _yearTotals = {};

  static const _monthNames = [
    '',
    'يناير',
    'فبراير',
    'مارس',
    'إبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedYear = now.year;
    _selectedMonth = now.month;
    _load();
  }

  int _daysInMonth(int year, int month) {
    final firstOfNextMonth = (month == 12)
        ? DateTime(year + 1, 1, 1)
        : DateTime(year, month + 1, 1);
    return firstOfNextMonth.subtract(const Duration(days: 1)).day;
  }

  Future<void> _load() async {
    setState(() => _loading = true);

    final daysCount = _daysInMonth(_selectedYear, _selectedMonth);
    final rows = <_DayRow>[];

    if (_selectedDay != null) {
      final totals = await _db.calcDayTotals(
        _selectedYear,
        _selectedMonth,
        _selectedDay!,
      );
      rows.add(
        _DayRow(
          date: DateTime(_selectedYear, _selectedMonth, _selectedDay!),
          sales: totals['sales'] ?? 0,
          collected: totals['collected'] ?? 0,
          expenses: totals['expenses'] ?? 0,
          profit: totals['profit'] ?? 0,
        ),
      );
    } else {
      for (int d = 1; d <= daysCount; d++) {
        final totals = await _db.calcDayTotals(
          _selectedYear,
          _selectedMonth,
          d,
        );
        rows.add(
          _DayRow(
            date: DateTime(_selectedYear, _selectedMonth, d),
            sales: totals['sales'] ?? 0,
            collected: totals['collected'] ?? 0,
            expenses: totals['expenses'] ?? 0,
            profit: totals['profit'] ?? 0,
          ),
        );
      }
    }

    final filteredRows = _onlyActiveDays
        ? rows
              .where((r) => r.sales != 0 || r.collected != 0 || r.expenses != 0)
              .toList()
        : rows;
    // ── إجمالي الشهر كامل (بدون فلتر اليوم) ──
    final monthTotals = await _db.calcMonthTotals(
      _selectedYear,
      _selectedMonth,
    );

    // ── إجمالي السنة كاملة ──
    final yearTotals = await _db.calcYearTotals(_selectedYear);

    if (mounted) {
      setState(() {
        _rows = filteredRows;
        _monthTotals = monthTotals;
        _yearTotals = yearTotals;
        _loading = false;
      });
    }
  }

  String _formatDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(.05),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── العنوان ──────────────────────────────────────────
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xffEEF2FF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.bar_chart_rounded,
                  color: Color(0xff4F46E5),
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'السجل اليومي',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Color(0xff1A1F36),
                    ),
                  ),
                  Text(
                    'إجماليات المبيعات والتحصيلات والأرباح يوماً بيوم',
                    style: TextStyle(fontSize: 12, color: Color(0xff64748B)),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),

          // ── شريط الفلاتر ────────────────────────────────────
          _buildFilterBar(),
          const SizedBox(height: 20),

          if (_loading)
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: CircularProgressIndicator(),
              ),
            )
          else if (_rows.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Column(
                  children: [
                    Icon(Icons.history, size: 48, color: Color(0xffCBD5E1)),
                    SizedBox(height: 12),
                    Text(
                      'لا توجد بيانات لهذا الاختيار',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Color(0xff94A3B8), fontSize: 14),
                    ),
                  ],
                ),
              ),
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowColor: WidgetStateProperty.all(
                  const Color(0xffF8FAFC),
                ),
                headingTextStyle: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: Color(0xff475569),
                  fontSize: 13,
                ),
                dataTextStyle: const TextStyle(
                  fontSize: 13,
                  color: Color(0xff1E293B),
                ),
                headingRowHeight: 48,
                dataRowMinHeight: 52,
                dataRowMaxHeight: 56,
                dividerThickness: 0.5,
                columns: const [
                  DataColumn(label: Text('اليوم')),
                  DataColumn(label: Text('المبيعات'), numeric: true),
                  DataColumn(label: Text('التحصيل'), numeric: true),
                  DataColumn(label: Text('المتبقي'), numeric: true),
                  DataColumn(label: Text('المصاريف'), numeric: true),
                  DataColumn(label: Text('صافي الربح'), numeric: true),
                  // DataColumn(label: Text('الحالة')),
                ],
                rows: List.generate(_rows.length, (i) {
                  final r = _rows[i];
                  final isProfit = r.profit >= 0;
                  return DataRow(
                    color: WidgetStateProperty.all(
                      i.isEven ? Colors.white : const Color(0xffF8FAFC),
                    ),
                    cells: [
                      DataCell(
                        Text(
                          _formatDate(r.date),
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      DataCell(_amountCell(r.sales, const Color(0xff1565C0))),
                      DataCell(
                        _amountCell(r.collected, const Color(0xff16A34A)),
                      ),
                      DataCell(
                        _amountCell(r.remaining, const Color(0xffDC2626)),
                      ),
                      DataCell(
                        _amountCell(r.expenses, const Color(0xffE65100)),
                      ),
                      DataCell(
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: isProfit
                                ? const Color(0xffDCFCE7)
                                : const Color(0xffFEE2E2),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${isProfit ? '+' : ''}${r.profit.toStringAsFixed(0)} ج',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                              color: isProfit
                                  ? const Color(0xff16A34A)
                                  : const Color(0xffDC2626),
                            ),
                          ),
                        ),
                      ),
                      // DataCell(_statusBadge(r)),
                    ],
                  );
                }),
              ),
            ),

          if (_rows.isNotEmpty) ...[
            const SizedBox(height: 20),
            const Divider(),
            const SizedBox(height: 16),

            // ── الإجمالي الكلي الشهري ──
            Text(
              'الإجمالي الكلي الشهري (${_monthNames[_selectedMonth]} $_selectedYear)',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: Color(0xff1A1F36),
              ),
            ),
            const SizedBox(height: 10),
            _TotalsRow(totals: _monthTotals),

            const SizedBox(height: 20),
            const Divider(),
            const SizedBox(height: 16),

            // ── الإجمالي الكلي السنوي ──
            Text(
              'الإجمالي الكلي السنوي (سنة $_selectedYear)',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: Color(0xff1A1F36),
              ),
            ),
            const SizedBox(height: 10),
            _TotalsRow(totals: _yearTotals),
          ],
        ],
      ),
    );
  }

  // ── شريط الفلاتر (سنة + شهر + يوم اختياري) ────────────────
  Widget _buildFilterBar() {
    final now = DateTime.now();
    final years = List<int>.generate(6, (i) => now.year - 3 + i);
    final daysCount = _daysInMonth(_selectedYear, _selectedMonth);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xffF1F5F9),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xffE2E8F0)),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          // ── اختيار السنة ──
          _buildDropdown<int>(
            label: 'السنة',
            value: _selectedYear,
            items: years,
            itemLabel: (y) => '$y',
            onChanged: (y) {
              if (y == null) return;
              setState(() {
                _selectedYear = y;
                // ضبط اليوم المحدد لو كان خارج نطاق الشهر/السنة الجديدة
                final maxDay = _daysInMonth(_selectedYear, _selectedMonth);
                if (_selectedDay != null && _selectedDay! > maxDay) {
                  _selectedDay = null;
                }
              });
              _load();
            },
          ),

          // ── اختيار الشهر ──
          _buildDropdown<int>(
            label: 'الشهر',
            value: _selectedMonth,
            items: List.generate(12, (i) => i + 1),
            itemLabel: (m) => _monthNames[m],
            onChanged: (m) {
              if (m == null) return;
              setState(() {
                _selectedMonth = m;
                final maxDay = _daysInMonth(_selectedYear, _selectedMonth);
                if (_selectedDay != null && _selectedDay! > maxDay) {
                  _selectedDay = null;
                }
              });
              _load();
            },
          ),

          // ── اختيار يوم محدد (اختياري) ──
          _buildDropdown<int?>(
            label: 'اليوم',
            value: _selectedDay,
            items: [null, ...List.generate(daysCount, (i) => i + 1)],
            itemLabel: (d) => d == null ? 'كل الأيام' : '$d',
            onChanged: (d) {
              setState(() => _selectedDay = d);
              _load();
            },
          ),
          // ── فلتر: عرض الأيام اللي فيها حركة فقط ──
          FilterChip(
            label: const Text(
              'ايام بها حركة فقط',
              style: TextStyle(fontSize: 12),
            ),
            selected: _onlyActiveDays,
            selectedColor: const Color(0xff1565C0).withOpacity(0.15),
            checkmarkColor: const Color(0xff1565C0),
            labelStyle: TextStyle(
              color: _onlyActiveDays
                  ? const Color(0xff1565C0)
                  : const Color(0xff64748B),
              fontWeight: _onlyActiveDays ? FontWeight.w700 : FontWeight.w500,
            ),
            side: BorderSide(
              color: _onlyActiveDays
                  ? const Color(0xff1565C0)
                  : const Color(0xffCBD5E1),
            ),
            onSelected: (selected) {
              setState(() => _onlyActiveDays = selected);
              _load();
            },
          ),
          // ── زر إعادة تعيين / تحديث ──
          if (_selectedDay != null)
            TextButton.icon(
              onPressed: () {
                setState(() => _selectedDay = null);
                _load();
              },
              icon: const Icon(Icons.clear_all, size: 16),
              label: const Text('عرض كل الشهر'),
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xffDC2626),
                textStyle: const TextStyle(fontSize: 12),
              ),
            ),
          TextButton.icon(
            onPressed: _load,
            icon: const Icon(Icons.refresh, size: 16),
            label: const Text('تحديث'),
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xff1565C0),
              textStyle: const TextStyle(fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDropdown<T>({
    required String label,
    required T value,
    required List<T> items,
    required String Function(T) itemLabel,
    required ValueChanged<T?> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xffCBD5E1)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$label: ',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0xff64748B),
            ),
          ),
          DropdownButton<T>(
            value: value,
            underline: const SizedBox(),
            isDense: true,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Color(0xff1565C0),
            ),
            items: items
                .map(
                  (item) => DropdownMenuItem<T>(
                    value: item,
                    child: Text(itemLabel(item)),
                  ),
                )
                .toList(),
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Widget _amountCell(double amount, Color color) {
    return Text(
      '${amount.toStringAsFixed(0)} ج',
      style: TextStyle(color: color, fontWeight: FontWeight.w600),
    );
  }
}

class _TotalsRow extends StatelessWidget {
  final Map<String, double> totals;
  const _TotalsRow({required this.totals});

  @override
  Widget build(BuildContext context) {
    final sales = totals['sales'] ?? 0;
    final collected = totals['collected'] ?? 0;
    final expenses = totals['expenses'] ?? 0;
    final remaining = (sales - collected) < 0 ? 0.0 : (sales - collected);
    final profit = sales - expenses;
    final isProfit = profit >= 0;

    return Wrap(
      spacing: 20,
      runSpacing: 12,
      children: [
        _SummaryChip(
          label: 'مبيعات',
          value: sales,
          color: const Color(0xff1565C0),
        ),
        _SummaryChip(
          label: 'تحصيل',
          value: collected,
          color: const Color(0xff16A34A),
        ),
        _SummaryChip(
          label: 'مستحقات متبقية',
          value: remaining,
          color: const Color(0xffDC2626),
        ),
        _SummaryChip(
          label: 'مصاريف',
          value: expenses,
          color: const Color(0xffE65100),
        ),
        _SummaryChip(
          label: 'ربح صافي',
          value: profit,
          color: isProfit ? const Color(0xff16A34A) : const Color(0xffDC2626),
          isBold: true,
        ),
      ],
    );
  }
}

class _SummaryChip extends StatelessWidget {
  final String label;
  final double value;
  final Color color;
  final bool isBold;
  const _SummaryChip({
    required this.label,
    required this.value,
    required this.color,
    this.isBold = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: Color(0xff94A3B8)),
        ),
        Text(
          '${value.toStringAsFixed(0)} ج',
          style: TextStyle(
            color: color,
            fontWeight: isBold ? FontWeight.w800 : FontWeight.w600,
            fontSize: isBold ? 15 : 13,
          ),
        ),
      ],
    );
  }
}
