import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class ActivityTablesSection extends StatelessWidget {
  final List<Map<String, String>> collections;
  final List<Map<String, String>> crateReturns;
  final List<Map<String, String>> depositPayouts;
  final List<Map<String, String>> receivedDeposits;

  const ActivityTablesSection({
    super.key,
    required this.collections,
    required this.crateReturns,
    required this.depositPayouts,
    required this.receivedDeposits,
  });

  double _sumCol(List<Map<String, String>> rows, String col) {
    return rows.fold(0, (s, r) => s + (double.tryParse(r[col] ?? '0') ?? 0));
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        _SectionTable(
          title: 'التحصيلات',
          icon: Icons.payments_rounded,
          color: const Color(0xFF2E7D32),
          summary:
              'إجمالي: ${_sumCol(collections, 'amount').toStringAsFixed(0)} ج',
          table: _CollectionsTable(rows: collections),
        ),
        const SizedBox(height: 20),
        _SectionTable(
          title: 'استلام الأقفاص الفارغة',
          icon: Icons.inventory_2_rounded,
          color: const Color(0xFF1565C0),
          summary:
              'إجمالي الأقفاص: ${_sumCol(crateReturns, 'crates').toStringAsFixed(0)}',
          table: _CrateReturnsTable(rows: crateReturns),
        ),
        const SizedBox(height: 20),
        _SectionTable(
          title: 'الرهون المستلمة من العملاء',
          icon: Icons.move_to_inbox_rounded,
          color: const Color(0xFF6A1B9A),
          summary:
              'إجمالي: ${_sumCol(receivedDeposits, 'amount').toStringAsFixed(0)} ج',
          table: _ReceivedDepositsTable(rows: receivedDeposits),
        ),
        const SizedBox(height: 20),
        _SectionTable(
          title: 'صرف رهون الأقفاص',
          icon: Icons.account_balance_wallet_rounded,
          color: const Color(0xFFE65100),
          summary:
              'إجمالي: ${_sumCol(depositPayouts, 'amount').toStringAsFixed(0)} ج',
          table: _DepositPayoutsTable(rows: depositPayouts),
        ),
      ],
    );
  }
}

class _SectionTable extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final String summary;
  final Widget table;

  const _SectionTable({
    required this.title,
    required this.icon,
    required this.color,
    required this.summary,
    required this.table,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.07),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(18),
              ),
              border: Border(
                bottom: BorderSide(color: color.withValues(alpha: 0.15)),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: color, size: 18),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: GoogleFonts.cairo(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF0D1F35),
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: color.withValues(alpha: 0.3)),
                  ),
                  child: Text(
                    summary,
                    style: GoogleFonts.cairo(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: color,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(padding: const EdgeInsets.all(12), child: table),
        ],
      ),
    );
  }
}

class _CollectionsTable extends StatelessWidget {
  final List<Map<String, String>> rows;
  const _CollectionsTable({required this.rows});

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) return _emptyRow('لا توجد تحصيلات مسجلة');
    return Table(
      border: TableBorder.all(color: const Color(0xFFE8EDF4), width: 1),
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      columnWidths: const {
        0: FlexColumnWidth(1.2), // رقم السند
        1: FlexColumnWidth(1.8), // التاريخ
        2: FlexColumnWidth(2.5), // العميل
        3: FlexColumnWidth(2.0), // المبلغ
        4: FlexColumnWidth(2.5), // ملاحظات
      },
      children: [
        TableRow(
          decoration: const BoxDecoration(color: Color(0xFF2E7D32)),
          children: [
            _TH('رقم السند'),
            _TH('التاريخ'),
            _TH('العميل'),
            _TH('المبلغ'),
            _TH('ملاحظات'),
          ],
        ),
        for (int i = 0; i < rows.length; i++)
          TableRow(
            decoration: BoxDecoration(
              color: i.isEven ? Colors.white : const Color(0xFFF8FAFC),
            ),
            children: [
              _TD(rows[i]['number'] ?? '', mono: true, small: true),
              _TD(rows[i]['date'] ?? ''),
              _TD(rows[i]['customer'] ?? '', bold: true),
              _TD(
                '${rows[i]['amount']} ج',
                bold: true,
                color: const Color(0xFF2E7D32),
              ),
              _TD(rows[i]['notes']!.isEmpty ? '—' : rows[i]['notes']!),
            ],
          ),
      ],
    );
  }
}

class _CrateReturnsTable extends StatelessWidget {
  final List<Map<String, String>> rows;
  const _CrateReturnsTable({required this.rows});

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) return _emptyRow('لا توجد أقفاص مستلمة');
    return Table(
      border: TableBorder.all(color: const Color(0xFFE8EDF4), width: 1),
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      columnWidths: const {
        0: FlexColumnWidth(1.8),
        1: FlexColumnWidth(2.5),
        2: FlexColumnWidth(1.5),
        3: FlexColumnWidth(1.8),
        4: FlexColumnWidth(2.5),
      },
      children: [
        TableRow(
          decoration: const BoxDecoration(color: Color(0xFF1565C0)),
          children: [
            _TH('التاريخ'),
            _TH('العميل'),
            _TH('الأقفاص'),
            _TH('قيمة الرهن'),
            _TH('ملاحظات'),
          ],
        ),
        for (int i = 0; i < rows.length; i++)
          TableRow(
            decoration: BoxDecoration(
              color: i.isEven ? Colors.white : const Color(0xFFF8FAFC),
            ),
            children: [
              _TD(rows[i]['date'] ?? ''),
              _TD(rows[i]['customer'] ?? '', bold: true),
              _TD(
                rows[i]['crates'] ?? '0',
                bold: true,
                color: const Color(0xFF1565C0),
              ),
              _TD('${rows[i]['deposit']} ج', color: Colors.green),
              _TD(rows[i]['notes']!.isEmpty ? '—' : rows[i]['notes']!),
            ],
          ),
      ],
    );
  }
}

class _DepositPayoutsTable extends StatelessWidget {
  final List<Map<String, String>> rows;
  const _DepositPayoutsTable({required this.rows});

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) return _emptyRow('لا توجد رهون مصروفة');
    return Table(
      border: TableBorder.all(color: const Color(0xFFE8EDF4), width: 1),
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      columnWidths: const {
        0: FlexColumnWidth(2.0),
        1: FlexColumnWidth(2.5),
        2: FlexColumnWidth(1.8),
        3: FlexColumnWidth(2.5),
      },
      children: [
        TableRow(
          decoration: const BoxDecoration(color: Color(0xFFE65100)),
          children: [
            _TH('التاريخ'),
            _TH('العميل'),
            _TH('المبلغ'),
            _TH('ملاحظات'),
          ],
        ),
        for (int i = 0; i < rows.length; i++)
          TableRow(
            decoration: BoxDecoration(
              color: i.isEven ? Colors.white : const Color(0xFFF8FAFC),
            ),
            children: [
              _TD(rows[i]['date'] ?? ''),
              _TD(rows[i]['customer'] ?? '', bold: true),
              _TD(
                '${rows[i]['amount']} ج',
                bold: true,
                color: const Color(0xFFE65100),
              ),
              _TD(rows[i]['notes']!.isEmpty ? '—' : rows[i]['notes']!),
            ],
          ),
      ],
    );
  }
}

class _ReceivedDepositsTable extends StatelessWidget {
  final List<Map<String, String>> rows;
  const _ReceivedDepositsTable({required this.rows});

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) return _emptyRow('لا توجد رهون مستلمة من العملاء');
    return Table(
      border: TableBorder.all(color: const Color(0xFFE8EDF4), width: 1),
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      columnWidths: const {
        0: FlexColumnWidth(2.0),
        1: FlexColumnWidth(2.5),
        2: FlexColumnWidth(1.8),
        3: FlexColumnWidth(2.5),
      },
      children: [
        TableRow(
          decoration: const BoxDecoration(color: Color(0xFF6A1B9A)),
          children: [
            _TH('التاريخ'),
            _TH('العميل'),
            _TH('المبلغ'),
            _TH('ملاحظات'),
          ],
        ),
        for (int i = 0; i < rows.length; i++)
          TableRow(
            decoration: BoxDecoration(
              color: i.isEven ? Colors.white : const Color(0xFFF8FAFC),
            ),
            children: [
              _TD(rows[i]['date'] ?? ''),
              _TD(rows[i]['customer'] ?? '', bold: true),
              _TD(
                '${rows[i]['amount']} ج',
                bold: true,
                color: const Color(0xFF6A1B9A),
              ),
              _TD(rows[i]['notes']!.isEmpty ? '—' : rows[i]['notes']!),
            ],
          ),
      ],
    );
  }
}

Widget _emptyRow(String msg) {
  return Container(
    color: const Color(0xFFF8FAFC),
    padding: const EdgeInsets.symmetric(vertical: 20),
    child: Center(
      child: Text(
        msg,
        style: GoogleFonts.cairo(fontSize: 12, color: const Color(0xFF6B7A8D)),
      ),
    ),
  );
}

class _TH extends StatelessWidget {
  final String text;
  const _TH(this.text);
  @override
  Widget build(BuildContext context) {
    return TableCell(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: GoogleFonts.cairo(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: Colors.white,
            letterSpacing: 0.3,
          ),
        ),
      ),
    );
  }
}

class _TD extends StatelessWidget {
  final String text;
  final Color? color;
  final bool bold;
  final bool mono;
  final bool small;

  const _TD(
    this.text, {
    this.color,
    this.bold = false,
    this.mono = false,
    this.small = false,
  });

  @override
  Widget build(BuildContext context) {
    return TableCell(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
        child: Text(
          text,
          textAlign: TextAlign.center,
          overflow: TextOverflow.ellipsis,
          maxLines: 2,
          style: mono
              ? TextStyle(
                  fontFamily: 'monospace',
                  fontSize: small ? 9 : 11,
                  fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
                  color: color ?? const Color(0xFF0D1F35),
                )
              : GoogleFonts.cairo(
                  fontSize: small ? 10 : 11,
                  fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
                  color: color ?? const Color(0xFF0D1F35),
                  height: 1.4,
                ),
        ),
      ),
    );
  }
}
