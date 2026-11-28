import '../../../core/config/app_config.dart';
import '../../../core/design/fmt.dart';
import '../../../core/services/operations_models.dart';
import '../../../core/services/operations_service.dart';
import '../../../core/services/print_service.dart';

/// Turns page data into printable documents.
class Printables {
  Printables(this._ops, this._printer);

  final OperationsService _ops;
  final PrintService _printer;

  static String _d(String iso) => AppConfig.displayDate(iso);

  Future<void> invoice(InvoiceRow inv) => _printer.printDocument(
        title: '${inv.kindLabel} رقم ${inv.number}',
        info: [
          '${inv.isSale ? 'العميل' : 'المورد'}: ${inv.party}',
          'التاريخ: ${_d(inv.date)}',
        ],
        tables: [
          PrintTable(
            headers: const ['البيان', 'الإجمالي', 'المدفوع', 'المتبقي'],
            rows: [
              [inv.items, Fmt.money(inv.total), Fmt.money(inv.paid), Fmt.money(inv.remaining)],
            ],
            totals: [
              'الإجمالي: ${Fmt.money(inv.total)}',
              if (inv.remaining > 0.0001) 'المتبقي (آجل): ${Fmt.money(inv.remaining)}',
            ],
          ),
        ],
      );

  Future<void> statement(AccountStatement st) {
    final balanceText = st.isCustomer
        ? 'الآجل المتبقي على العميل: ${Fmt.money(st.balance)}'
        : st.balance < 0
            ? 'المورد مدين لنا: ${Fmt.money(-st.balance)}'
            : 'علينا للمورد: ${Fmt.money(st.balance)}';
    return _printer.printDocument(
      title: 'كشف حساب ${st.isCustomer ? 'عميل' : 'مورد'}',
      info: ['${st.isCustomer ? 'العميل' : 'المورد'}: ${st.name}'],
      tables: [
        PrintTable(
          headers: st.isCustomer
              ? const ['التاريخ', 'البيان', 'مبيعات (مدين)', 'مدفوع (دائن)', 'الرصيد']
              : const ['التاريخ', 'البيان', 'مشتريات', 'مدفوع', 'الرصيد'],
          rows: [
            for (final l in st.lines)
              [
                l.date.isEmpty ? '' : _d(l.date),
                l.description,
                l.debit == 0 ? '' : Fmt.money(l.debit),
                l.credit == 0 ? '' : Fmt.money(l.credit),
                Fmt.money(l.balance),
              ],
          ],
          totals: [balanceText],
        ),
      ],
    );
  }

  // ── Reports ─────────────────────────────────────────────────────

  Future<void> salesReport() async {
    final rows = await _ops.sales();
    final total = rows.fold<double>(0, (s, r) => s + r.amount);
    final credit = rows.fold<double>(0, (s, r) => s + r.remaining);
    return _printer.printDocument(title: 'تقرير المبيعات', tables: [
      PrintTable(
        headers: const ['التاريخ', 'العميل', 'الصنف', 'الكمية', 'السعر', 'الإجمالي', 'المتبقي'],
        rows: [
          for (final r in rows)
            [_d(r.date), r.customerName, r.productName, Fmt.qty(r.quantity), Fmt.money(r.unitPrice), Fmt.money(r.amount), Fmt.money(r.remaining)],
        ],
        totals: ['إجمالي المبيعات: ${Fmt.money(total)}', 'إجمالي الآجل: ${Fmt.money(credit)}'],
      ),
    ]);
  }

  Future<void> purchasesReport() async {
    final rows = await _ops.purchases();
    final total = rows.fold<double>(0, (s, r) => s + r.total);
    return _printer.printDocument(title: 'تقرير المشتريات', tables: [
      PrintTable(
        headers: const ['التاريخ', 'المورد', 'الأصناف', 'الإجمالي', 'المدفوع', 'المتبقي'],
        rows: [
          for (final r in rows)
            [_d(r.date), r.supplierName, r.items, Fmt.money(r.total), Fmt.money(r.paid), Fmt.money(r.remaining)],
        ],
        totals: ['إجمالي المشتريات: ${Fmt.money(total)}'],
      ),
    ]);
  }

  Future<void> customerBalancesReport() async {
    final rows = await _ops.customers();
    final total = rows.fold<double>(0, (s, r) => s + r.balance);
    return _printer.printDocument(title: 'أرصدة العملاء (الآجل)', tables: [
      PrintTable(
        headers: const ['العميل', 'الهاتف', 'المبيعات', 'المدفوع', 'الآجل'],
        rows: [
          for (final r in rows)
            [r.name, r.phone, Fmt.money(r.totalSales), Fmt.money(r.totalPaid), Fmt.money(r.balance)],
        ],
        totals: ['إجمالي الآجل: ${Fmt.money(total)}'],
      ),
    ]);
  }

  Future<void> supplierBalancesReport() async {
    final rows = await _ops.suppliers();
    return _printer.printDocument(title: 'أرصدة الموردين', tables: [
      PrintTable(
        headers: const ['المورد', 'المشتريات', 'المدفوع', 'الرصيد'],
        rows: [
          for (final r in rows)
            [
              r.name,
              Fmt.money(r.totalPurchases),
              Fmt.money(r.totalPaid),
              r.balance < 0 ? '${Fmt.money(-r.balance)} (المورد مدين لنا)' : '${Fmt.money(r.balance)} (علينا)',
            ],
        ],
      ),
    ]);
  }

  Future<void> stockReport() async {
    final rows = await _ops.stock();
    final value = rows.fold<double>(0, (s, r) => s + r.value);
    return _printer.printDocument(
      title: 'تقرير المخزون',
      info: const ['كل الأصناف في المخزن الرئيسي'],
      tables: [
        PrintTable(
          headers: const ['الصنف', 'الوحدة', 'الكمية', 'متوسط التكلفة', 'القيمة'],
          rows: [
            for (final r in rows)
              [r.name, r.unit, Fmt.qty(r.quantity), Fmt.money(r.wac), Fmt.money(r.value)],
          ],
          totals: ['قيمة المخزون: ${Fmt.money(value)}'],
        ),
      ],
    );
  }

  Future<void> treasuryReport() async {
    final rows = await _ops.ledger();
    final balance = await _ops.cashBalance();
    return _printer.printDocument(title: 'حركة الخزينة', tables: [
      PrintTable(
        headers: const ['التاريخ', 'النوع', 'الطرف / البيان', 'القيمة', 'حركة الخزينة'],
        rows: [
          for (final r in rows)
            [
              _d(r.date),
              r.kindLabel,
              r.party,
              Fmt.money(r.total),
              r.cash.abs() < 0.005 ? 'آجل' : '${r.cash > 0 ? '+' : '-'} ${Fmt.money(r.cash.abs())}',
            ],
        ],
        totals: ['رصيد الخزينة: ${Fmt.money(balance)}'],
      ),
    ]);
  }

  Future<void> expensesReport() async {
    final rows = await _ops.expenses();
    final total = rows.fold<double>(0, (s, r) => s + r.amount);
    return _printer.printDocument(title: 'تقرير المصروفات', tables: [
      PrintTable(
        headers: const ['التاريخ', 'البند', 'الوصف', 'المبلغ'],
        rows: [
          for (final r in rows) [_d(r.date), r.category, r.description, Fmt.money(r.amount)],
        ],
        totals: ['إجمالي المصروفات: ${Fmt.money(total)}'],
      ),
    ]);
  }

  Future<void> profitReport() async {
    final p = await _ops.expensesPage();
    return _printer.printDocument(title: 'ملخص الأرباح', tables: [
      PrintTable(
        headers: const ['البند', 'المبلغ'],
        rows: [
          ['المبيعات', Fmt.money(p.revenue)],
          ['تكلفة البضاعة المباعة', Fmt.money(p.cogs)],
          ['مجمل الربح', Fmt.money(p.grossProfit)],
          ['المصروفات', Fmt.money(p.totalExpenses)],
          ['صافي الربح', Fmt.money(p.netProfit)],
          ['رصيد الخزينة', Fmt.money(p.cashBalance)],
        ],
      ),
    ]);
  }
}
