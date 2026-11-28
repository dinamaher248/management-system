import 'package:flutter/material.dart';

import '../../../../../core/database/database_service.dart';
import '../../../../../core/di/injection.dart' as di;

class _DelayedCustomerRow {
  final int customerId;
  final String name;
  final String? phone;
  final String? address;
  final int remainingCrates;
  final int delayDays;

  _DelayedCustomerRow({
    required this.customerId,
    required this.name,
    this.phone,
    this.address,
    required this.remainingCrates,
    required this.delayDays,
  });
}

class DelayedCustomersTable extends StatefulWidget {
  const DelayedCustomersTable({super.key});

  @override
  State<DelayedCustomersTable> createState() => _DelayedCustomersTableState();
}

class _DelayedCustomersTableState extends State<DelayedCustomersTable> {
  bool _loading = true;
  String? _error;
  List<_DelayedCustomerRow> _allRows = [];

  // الفلتر الحالي: 7 / 15 / 30 يوم فيما أكتر
  int _minDaysFilter = 7;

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

      // ── نفس منطق DelayedCratesChart: نجلب لكل عميل لسه عنده أقفاص
      // تاريخ أقدم فاتورة (أول مرة اخد فيها أقفاص ولسه ما رجعهاش) ──
      final rows = await db.query('''
        SELECT
          c.id                                                  AS customer_id,
          c.name                                                AS customer_name,
          c.phone                                               AS customer_phone,
          c.address                                             AS customer_address,
          (c.crates_taken - c.crates_returned)                  AS remaining_crates,
          MIN(i.created_at)                                     AS oldest_invoice_date
        FROM customers c
        LEFT JOIN invoices i
          ON i.customer_id = c.id
         AND i.crates_delivered > 0
        WHERE (c.crates_taken - c.crates_returned) > 0
          AND c.is_archived = 0
        GROUP BY c.id
        HAVING remaining_crates > 0
        ORDER BY oldest_invoice_date ASC
      ''');

      final result = <_DelayedCustomerRow>[];

      for (final row in rows) {
        final remaining = (row['remaining_crates'] as int?) ?? 0;
        if (remaining <= 0) continue;

        final oldestDateStr = row['oldest_invoice_date'] as String?;
        int delayDays = 0;
        if (oldestDateStr != null && oldestDateStr.isNotEmpty) {
          try {
            final oldestDate = DateTime.parse(oldestDateStr);
            delayDays = now.difference(oldestDate).inDays;
          } catch (_) {
            delayDays = 0;
          }
        }

        // ما نعرضش أي عميل تأخيره أقل من 7 أيام أصلاً (مفيش تأخير يستحق التنبيه)
        if (delayDays < 7) continue;

        result.add(
          _DelayedCustomerRow(
            customerId: row['customer_id'] as int,
            name: row['customer_name'] as String? ?? '',
            phone: row['customer_phone'] as String?,
            address: row['customer_address'] as String?,
            remainingCrates: remaining,
            delayDays: delayDays,
          ),
        );
      }

      // ترتيب من الأكثر تأخيراً للأقل
      result.sort((a, b) => b.delayDays.compareTo(a.delayDays));

      if (mounted) {
        setState(() {
          _allRows = result;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = e.toString();
        });
      }
    }
  }

  /// عدد الأقفاص لو تجاوز العميل المدة المحددة، وإلا صفر
  int _cratesIfPassed(_DelayedCustomerRow r, int days) =>
      r.delayDays >= days ? r.remainingCrates : 0;

  List<_DelayedCustomerRow> get _filteredRows =>
      _allRows.where((r) => r.delayDays >= _minDaysFilter).toList();

  @override
  Widget build(BuildContext context) {
    if (!_loading && _error == null && _allRows.isEmpty) {
      return const SizedBox.shrink();
    }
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
                  color: const Color(0xffFFF1F2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.warning_amber_rounded,
                  color: Color(0xffDC2626),
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'العملاء المتأخرين في إرجاع الأقفاص',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xff1A1F36),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'العملاء اللي لسه عندهم أقفاص متأخرة 7 أيام فأكتر',
                      style: TextStyle(fontSize: 12, color: Color(0xff64748B)),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: _load,
                icon: const Icon(Icons.refresh_rounded, size: 20),
                tooltip: 'تحديث',
                style: IconButton.styleFrom(
                  backgroundColor: Colors.grey.shade100,
                  foregroundColor: Colors.grey.shade700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // ── فلتر المدة ───────────────────────────────────────
          _buildFilterChips(),
          const SizedBox(height: 20),

          if (_loading)
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: CircularProgressIndicator(),
              ),
            )
          else if (_error != null)
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, color: Colors.red, size: 40),
                  const SizedBox(height: 8),
                  Text('حدث خطأ: $_error'),
                  TextButton(
                    onPressed: _load,
                    child: const Text('إعادة المحاولة'),
                  ),
                ],
              ),
            )
          else if (_filteredRows.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 40),
                child: Column(
                  children: [
                    Icon(
                      Icons.check_circle_outline,
                      color: Colors.green.shade400,
                      size: 48,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _allRows.isEmpty
                          ? 'لا يوجد عملاء متأخرين في إرجاع الأقفاص'
                          : 'لا يوجد عملاء بتأخير $_minDaysFilter يوم فأكتر',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontWeight: FontWeight.w600,
                      ),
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
                  DataColumn(label: Text('م')),
                  DataColumn(label: Text('اسم العميل')),
                  DataColumn(label: Text('العنوان')),
                  DataColumn(label: Text('التليفون')),
                  DataColumn(label: Text('أيام التأخير'), numeric: true),
                  DataColumn(label: Text('أقفاص (7+ يوم)'), numeric: true),
                  DataColumn(label: Text('أقفاص (15+ يوم)'), numeric: true),
                  DataColumn(label: Text('أقفاص (30+ يوم)'), numeric: true),
                  DataColumn(label: Text('الحالة')),
                ],
                rows: List.generate(_filteredRows.length, (i) {
                  final r = _filteredRows[i];
                  return DataRow(
                    color: WidgetStateProperty.all(
                      i.isEven ? Colors.white : const Color(0xffF8FAFC),
                    ),
                    cells: [
                      DataCell(Text('${i + 1}')),
                      DataCell(
                        Text(
                          r.name,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      DataCell(Text(r.address ?? '-')),
                      DataCell(Text(r.phone ?? '-')),
                      DataCell(
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: _delayColor(
                              r.delayDays,
                            ).withValues(alpha: .1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${r.delayDays} يوم',
                            style: TextStyle(
                              color: _delayColor(r.delayDays),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      DataCell(Text('${_cratesIfPassed(r, 7)}')),
                      DataCell(Text('${_cratesIfPassed(r, 15)}')),
                      DataCell(Text('${_cratesIfPassed(r, 30)}')),
                      DataCell(_statusBadge(r.delayDays)),
                    ],
                  );
                }),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFilterChips() {
    final options = [7, 15, 30];
    return Wrap(
      spacing: 10,
      children: options.map((d) {
        final selected = _minDaysFilter == d;
        return ChoiceChip(
          label: Text('$d يوم فأكتر'),
          selected: selected,
          selectedColor: const Color(0xffDC2626).withValues(alpha: .15),
          labelStyle: TextStyle(
            color: selected ? const Color(0xffDC2626) : Colors.grey.shade700,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            fontSize: 13,
          ),
          side: BorderSide(
            color: selected ? const Color(0xffDC2626) : Colors.grey.shade300,
          ),
          onSelected: (_) => setState(() => _minDaysFilter = d),
        );
      }).toList(),
    );
  }

  Color _delayColor(int days) {
    if (days >= 30) return const Color(0xff7F1D1D);
    if (days >= 15) return const Color(0xffDC2626);
    return const Color(0xffD97706);
  }

  Widget _statusBadge(int days) {
    if (days >= 30) {
      return _badge('حرج جداً', const Color(0xff7F1D1D));
    } else if (days >= 15) {
      return _badge('حرج', const Color(0xffDC2626));
    } else {
      return _badge('متابعة', const Color(0xffD97706));
    }
  }

  Widget _badge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
    );
  }
}
