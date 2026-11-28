import 'package:flutter/material.dart';

import '../../cubit/dashboard_state.dart';

class MonthlyReportsTable extends StatelessWidget {
  final List<MonthlyReport> reports;
  const MonthlyReportsTable({super.key, required this.reports});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .05),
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
                    'السجل الشهري',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Color(0xff1A1F36),
                    ),
                  ),
                  Text(
                    'إجماليات المبيعات والتحصيلات والأرباح شهراً بشهر',
                    style: TextStyle(fontSize: 12, color: Color(0xff64748B)),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),

          if (reports.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Column(
                  children: [
                    Icon(Icons.history, size: 48, color: Color(0xffCBD5E1)),
                    SizedBox(height: 12),
                    Text(
                      'لا توجد تقارير شهرية بعد\nستظهر هنا تلقائياً مع نهاية كل شهر',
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
                  DataColumn(label: Text('الشهر')),
                  DataColumn(label: Text('إجمالي المبيعات'), numeric: true),
                  DataColumn(label: Text('إجمالي التحصيل'), numeric: true),
                  DataColumn(label: Text('المتبقي'), numeric: true),
                  DataColumn(label: Text('إجمالي المصاريف'), numeric: true),
                  DataColumn(label: Text('صافي الربح'), numeric: true),
                  // DataColumn(label: Text('الحالة')),
                ],
                rows: List.generate(reports.length, (i) {
                  final r = reports[i];
                  final isProfit = r.actualNetProfit >= 0;
                  return DataRow(
                    color: WidgetStateProperty.all(
                      i.isEven ? Colors.white : const Color(0xffF8FAFC),
                    ),
                    cells: [
                      DataCell(
                        Text(
                          r.monthLabel,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      DataCell(
                        _amountCell(r.totalSales, const Color(0xff1565C0)),
                      ),
                      DataCell(
                        _amountCell(r.totalCollected, const Color(0xff16A34A)),
                      ),
                      DataCell(
                        _amountCell(r.remaining, const Color(0xffDC2626)),
                      ),
                      DataCell(
                        _amountCell(r.totalExpenses, const Color(0xffE65100)),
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
                            '${isProfit ? '+' : ''}${r.actualNetProfit.toStringAsFixed(0)} ج',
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

          if (reports.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 12),
            // ── مجاميع إجمالية ──────────────────────────────────
            _SummaryRow(reports: reports),
          ],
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

class _SummaryRow extends StatelessWidget {
  final List<MonthlyReport> reports;
  const _SummaryRow({required this.reports});

  @override
  Widget build(BuildContext context) {
    final totalSales = reports.fold<double>(0, (s, r) => s + r.totalSales);
    final totalCollected = reports.fold<double>(
      0,
      (s, r) => s + r.totalCollected,
    );
    final totalRemaining = totalSales - totalCollected;
    final totalExpenses = reports.fold<double>(
      0,
      (s, r) => s + r.totalExpenses,
    );
    // final totalProfit = reports.fold<double>(0, (s, r) => s + r.netProfit);
    final totalProfit = totalSales - totalExpenses;
    final isProfit = totalProfit >= 0;

    return Row(
      children: [
        const Text(
          'الإجمالي الكلي:',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 14,
            color: Color(0xff1A1F36),
          ),
        ),
        const Spacer(),
        _SummaryChip(
          label: 'مبيعات',
          value: totalSales,
          color: const Color(0xff1565C0),
        ),
        const SizedBox(width: 12),
        _SummaryChip(
          label: 'تحصيل',
          value: totalCollected,
          color: const Color(0xff16A34A),
        ),
        const SizedBox(width: 12),
        _SummaryChip(
          label: 'مستحقات متبقية',
          value: totalRemaining,
          color: const Color(0xffDC2626),
        ),
        const SizedBox(width: 12),
        _SummaryChip(
          label: 'مصاريف',
          value: totalExpenses,
          color: const Color(0xffE65100),
        ),
        const SizedBox(width: 12),
        _SummaryChip(
          label: 'ربح صافي',
          value: totalProfit,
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
