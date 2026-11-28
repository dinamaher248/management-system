import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../../../core/database/database_service.dart';
import '../../../../../core/di/injection.dart' as di;

// ─────────────────────────────────────────────────────────────────────────────
//  نموذج بيانات كل شريحة تأخير
// ─────────────────────────────────────────────────────────────────────────────
class _DelayBucket {
  final String label; // النص الذي يظهر تحت الشريط
  final String tooltip; // التوضيح الكامل عند التمرير
  final int cratesCount; // عدد الأقفاص في هذه الشريحة
  final int customersCount; // عدد العملاء في هذه الشريحة
  final Color color;

  const _DelayBucket({
    required this.label,
    required this.tooltip,
    required this.cratesCount,
    required this.customersCount,
    required this.color,
  });
}

// ─────────────────────────────────────────────────────────────────────────────
//  DelayedCratesChart — مرتبط بالداتا بيز
// ─────────────────────────────────────────────────────────────────────────────
class DelayedCratesChart extends StatefulWidget {
  const DelayedCratesChart({super.key});

  @override
  State<DelayedCratesChart> createState() => _DelayedCratesChartState();
}

class _DelayedCratesChartState extends State<DelayedCratesChart> {
  bool _loading = true;
  String? _error;
  List<_DelayBucket> _buckets = [];
  int _totalDelayedCrates = 0;
  int _totalDelayedCustomers = 0;
  int? _touchedIndex;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final db = di.sl<DatabaseService>();
      final now = DateTime.now();

      // ── الاستعلام الأساسي ────────────────────────────────────────────────
      // نجلب أقدم فاتورة غير مكتملة (لا تزال هناك أقفاص عند العميل)
      // ونحسب عدد الأيام من تاريخ الفاتورة حتى اليوم
      //
      // منطق الحساب:
      //   - نبحث في جدول customers عن من لديه (crates_taken - crates_returned) > 0
      //   - نجلب تاريخ أقدم فاتورة لهذا العميل (MIN created_at من invoices)
      //   - عدد أيام التأخير = اليوم - تاريخ أقدم فاتورة
      //
      final rows = await db.query('''
        SELECT
          c.id                                                  AS customer_id,
          c.name                                                AS customer_name,
          (c.crates_taken - c.crates_returned)                  AS remaining_crates,
          MIN(i.created_at)                                     AS oldest_invoice_date
        FROM customers c
        LEFT JOIN invoices i
          ON i.customer_id = c.id
         AND i.crates_delivered > 0
        WHERE (c.crates_taken - c.crates_returned) > 0
        GROUP BY c.id
        HAVING remaining_crates > 0
        ORDER BY oldest_invoice_date ASC
      ''');

      // ── تصنيف كل عميل في شريحة التأخير المناسبة ────────────────────────
      // الشرائح: 7+ يوم، 15+ يوم، 30+ يوم، 60+ يوم
      int crates7 = 0, customers7 = 0;
      int crates15 = 0, customers15 = 0;
      int crates30 = 0, customers30 = 0;
      int crates60 = 0, customers60 = 0;

      for (final row in rows) {
        final remaining = (row['remaining_crates'] as int?) ?? 0;
        if (remaining <= 0) continue;

        final oldestDateStr = row['oldest_invoice_date'] as String?;

        int delayDays = 0;
        if (oldestDateStr != null && oldestDateStr.isNotEmpty) {
          try {
            final oldestDate = DateTime.parse(oldestDateStr);
            // حساب عدد الأيام = الفارق بين اليوم وتاريخ أقدم فاتورة
            delayDays = now.difference(oldestDate).inDays;
          } catch (_) {
            delayDays = 0;
          }
        }

        // تصنيف في الشريحة الأعلى التي ينتمي إليها (تراكمي)
        // كل عميل يدخل في كل الشرائح التي يتجاوزها
        if (delayDays >= 7) {
          //7
          crates7 += remaining;
          customers7++;
        }
        if (delayDays >= 15) {
          //15
          crates15 += remaining;
          customers15++;
        }
        if (delayDays >= 30) {
          crates30 += remaining;
          customers30++;
        }
        if (delayDays >= 60) {
          crates60 += remaining;
          customers60++;
        }
      }

      // ── بناء الشرائح ────────────────────────────────────────────────────
      _buckets = [
        _DelayBucket(
          label: '7+ يوم',
          tooltip: '$customers7 عميل\n$crates7 قفص',
          cratesCount: crates7,
          customersCount: customers7,
          color: Colors.orange,
        ),
        _DelayBucket(
          label: '15+ يوم',
          tooltip: '$customers15 عميل\n$crates15 قفص',
          cratesCount: crates15,
          customersCount: customers15,
          color: Colors.deepOrange,
        ),
        _DelayBucket(
          label: '30+ يوم',
          tooltip: '$customers30 عميل\n$crates30 قفص',
          cratesCount: crates30,
          customersCount: customers30,
          color: Colors.red,
        ),
        _DelayBucket(
          label: '60+ يوم',
          tooltip: '$customers60 عميل\n$crates60 قفص',
          cratesCount: crates60,
          customersCount: customers60,
          color: Colors.red.shade900,
        ),
      ];

      // إجمالي الأقفاص المتأخرة (7+ يوم) وعدد العملاء الفريدين
      _totalDelayedCrates = crates7;
      _totalDelayedCustomers = customers7;

      setState(() => _loading = false);
    } catch (e) {
      setState(() {
        _loading = false;
        _error = e.toString();
      });
    }
  }

  // ── أقصى قيمة للمحور Y (مع هامش 20%) ────────────────────────────────────
  double get _maxY {
    final max = _buckets.isEmpty
        ? 10.0
        : _buckets
              .map((b) => b.cratesCount.toDouble())
              .reduce((a, b) => a > b ? a : b);
    return max <= 0 ? 10.0 : max * 1.25;
  }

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
          // ── Header ─────────────────────────────────────────────────────
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'الأقفاص المتأخرة',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (!_loading && _error == null)
                      Text(
                        '$_totalDelayedCustomers عميل · $_totalDelayedCrates قفص (7+ يوم)',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                  ],
                ),
              ),
              // زر تحديث
              IconButton(
                onPressed: _load,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                tooltip: 'تحديث',
                style: IconButton.styleFrom(
                  backgroundColor: Colors.grey.shade100,
                  foregroundColor: Colors.grey.shade700,
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // ── Body ───────────────────────────────────────────────────────
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 40),
            const SizedBox(height: 8),
            Text('حدث خطأ', style: TextStyle(color: Colors.grey.shade600)),
            TextButton(onPressed: _load, child: const Text('إعادة المحاولة')),
          ],
        ),
      );
    }

    // final allZero = _buckets.every((b) => b.cratesCount == 0);
    // if (allZero) {
    //   return Center(
    //     child: Column(
    //       mainAxisSize: MainAxisSize.min,
    //       children: [
    //         Icon(
    //           Icons.check_circle_outline,
    //           color: Colors.green.shade400,
    //           size: 48,
    //         ),
    //         const SizedBox(height: 8),
    //         Text(
    //           'لا توجد أقفاص متأخرة ',
    //           style: TextStyle(
    //             color: Colors.grey.shade600,
    //             fontWeight: FontWeight.w600,
    //           ),
    //         ),
    //         Text(
    //           'جميع الأقفاص مرتجعة في الوقت المناسب',
    //           style: TextStyle(color: Colors.grey.shade400, fontSize: 12),
    //         ),
    //       ],
    //     ),
    //   );
    // }

    return Column(
      children: [
        // ── الرسم البياني ──────────────────────────────────────────────
        Expanded(
          child: BarChart(
            BarChartData(
              alignment: BarChartAlignment.spaceEvenly,
              groupsSpace: 12,
              maxY: _maxY,
              minY: 0,

              // ── التفاعل عند اللمس ─────────────────────────────────
              barTouchData: BarTouchData(
                touchTooltipData: BarTouchTooltipData(
                  tooltipBorderRadius: BorderRadius.circular(10),
                  getTooltipColor: (_) =>
                      const Color(0xff1A1F36).withValues(alpha: .85),
                  getTooltipItem: (group, groupIndex, rod, rodIndex) {
                    final b = _buckets[groupIndex];
                    return BarTooltipItem(
                      '${b.label}\n',
                      const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                      children: [
                        TextSpan(
                          text: '${b.cratesCount} قفص\n',
                          style: TextStyle(
                            color: b.color,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        TextSpan(
                          text: '${b.customersCount} عميل',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: .75),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    );
                  },
                ),
                touchCallback: (event, response) {
                  setState(() {
                    _touchedIndex = response?.spot?.touchedBarGroupIndex;
                  });
                },
              ),

              // ── الشبكة ────────────────────────────────────────────
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                getDrawingHorizontalLine: (value) =>
                    FlLine(color: Colors.grey.shade100, strokeWidth: 1),
              ),

              borderData: FlBorderData(show: false),

              // ── المحاور ───────────────────────────────────────────
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                rightTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 36,
                    getTitlesWidget: (value, meta) {
                      if (value == 0 || value == meta.max) {
                        return const SizedBox();
                      }
                      return Text(
                        value.toInt().toString(),
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.grey.shade500,
                        ),
                      );
                    },
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 32,
                    getTitlesWidget: (value, meta) {
                      final idx = value.toInt();
                      if (idx < 0 || idx >= _buckets.length) {
                        return const SizedBox();
                      }
                      return Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          _buckets[idx].label,
                          style: TextStyle(
                            fontSize: 10,
                            color: _touchedIndex == idx
                                ? _buckets[idx].color
                                : Colors.grey.shade600,
                            fontWeight: _touchedIndex == idx
                                ? FontWeight.w800
                                : FontWeight.normal,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),

              // ── الأشرطة ───────────────────────────────────────────
              barGroups: List.generate(_buckets.length, (i) {
                final b = _buckets[i];
                final isTouched = _touchedIndex == i;
                return BarChartGroupData(
                  x: i,
                  barRods: [
                    BarChartRodData(
                      // ارتفاع الشريط = عدد الأقفاص
                      toY: b.cratesCount.toDouble(),
                      width: isTouched ? 22 : 16,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(8),
                      ),
                      // الشريط اللامع عند الضغط
                      color: isTouched
                          ? b.color
                          : b.color.withValues(alpha: .75),
                      backDrawRodData: BackgroundBarChartRodData(
                        show: true,
                        toY: _maxY,
                        color: Colors.grey.shade50,
                      ),
                    ),
                  ],
                );
              }),
            ),
            swapAnimationDuration: const Duration(milliseconds: 400),
            swapAnimationCurve: Curves.easeInOut,
          ),
        ),

        const SizedBox(height: 12),

        // ── ملخص نصي أسفل الرسم ───────────────────────────────────────
        _buildSummaryRow(),
      ],
    );
  }

  Widget _buildSummaryRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: List.generate(_buckets.length, (i) {
        final b = _buckets[i];
        return _SummaryChip(
          label: b.label,
          crates: b.cratesCount,
          customers: b.customersCount,
          color: b.color,
          isActive: _touchedIndex == i,
        );
      }),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  بطاقة الملخص لكل شريحة
// ─────────────────────────────────────────────────────────────────────────────
class _SummaryChip extends StatelessWidget {
  final String label;
  final int crates;
  final int customers;
  final Color color;
  final bool isActive;

  const _SummaryChip({
    required this.label,
    required this.crates,
    required this.customers,
    required this.color,
    required this.isActive,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isActive ? color.withValues(alpha: .1) : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isActive ? color.withValues(alpha: .4) : Colors.grey.shade200,
          width: isActive ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: isActive ? color : Colors.grey.shade500,
              fontWeight: isActive ? FontWeight.w700 : FontWeight.normal,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '$crates',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: isActive ? color : Colors.grey.shade700,
            ),
          ),
          Text(
            '$customers عميل',
            style: TextStyle(fontSize: 9, color: Colors.grey.shade400),
          ),
        ],
      ),
    );
  }
}
