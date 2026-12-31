import 'dart:convert';
import 'package:flutter/foundation.dart';

import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../config/app_config.dart';
import '../database/database_service.dart';
import '../database/ledger_sql.dart';
import 'inventory_service.dart';
import 'opening_stock_import.dart';
import 'operations_models.dart';
import 'reporting_service.dart';
import 'treasury_service.dart';

/// A business rule was broken. [message] is Arabic and safe to show.
/// Quantity text without trailing zeros.
class Fmt0 {
  Fmt0._();
  static String q(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);
}

class OperationException implements Exception {
  const OperationException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// One place for every operation of the five pages.
///
/// Suppliers, stock, purchases and sales stay linked here: a purchase raises
/// stock and the supplier balance, a sale lowers stock and raises the customer
/// balance, and every money movement appears on the treasury page (built from
/// [ledgerSql]). After each successful write [changes] ticks so every open page
/// and the dashboard reload.
class OperationsService {
  OperationsService(this._db, this._inventory, this._treasury, this._reporting);

  final DatabaseService _db;
  final InventoryService _inventory;
  final TreasuryService _treasury;
  final ReportingService _reporting;

  final ValueNotifier<int> changes = ValueNotifier<int>(0);
  void _changed() => changes.value++;

  static int _seq = 0;
  static String _now() => DateTime.now().toIso8601String();
  static String _ref(String prefix) =>
      '$prefix${DateTime.now().microsecondsSinceEpoch}_${++_seq}';

  static void _checkDate(String isoDate) {
    if (isoDate.compareTo(AppConfig.openingDateIso) < 0) {
      throw const OperationException(
        'لا يمكن تسجيل عملية قبل تاريخ الافتتاح 19/11/2026',
      );
    }
  }

  static void _checkPositive(double v, String what) {
    if (v <= 0) throw OperationException('$what يجب أن يكون أكبر من صفر');
  }

  /// طرق الدفع على الفاتورة: كاش / تحويل / آجل.
  static const List<String> paymentMethods = ['كاش', 'تحويل', 'آجل'];

  static void _checkPaymentMethod(String? method) {
    if (method != null && method.trim().isNotEmpty && !paymentMethods.contains(method)) {
      throw const OperationException('اختر طريقة الدفع');
    }
  }

  /// SQL for a product's display label (name - color - size) on alias [p].
  static String _labelSql(String p) =>
      "($p.name || CASE WHEN COALESCE($p.color, '') != '' THEN ' - ' || $p.color ELSE '' END"
      " || CASE WHEN COALESCE($p.size, '') != '' THEN ' - ' || $p.size ELSE '' END)";

  Future<void> _checkAccount(int accountId) async {
    final r = await _db.query(
      'SELECT id FROM cash_accounts WHERE id = ? AND is_active = 1',
      [accountId],
    );
    if (r.isEmpty) throw const OperationException('اختر الحساب (الخزنة أو الشخص)');
  }

  Future<void> _checkHub(int hubId) async {
    final r = await _db.query(
      'SELECT id FROM hubs WHERE id = ? AND is_active = 1',
      [hubId],
    );
    if (r.isEmpty) throw const OperationException('اختر المخزن');
  }

  Future<List<OptionItem>> hubs() async {
    final rows = await _db.query(
      'SELECT id, name FROM hubs WHERE is_active = 1 ORDER BY id',
    );
    return [for (final r in rows) OptionItem(r['id'] as int, r['name'].toString())];
  }

  // ════════════════════════════════════════════════════════════════
  // Reads
  // ════════════════════════════════════════════════════════════════

  Future<List<OptionItem>> productOptions() async {
    final rows = await _db.query(
      'SELECT id, name, color, size FROM products WHERE is_active = 1 '
      'ORDER BY name, color, size',
    );
    return [
      for (final r in rows)
        OptionItem(
          r['id'] as int,
          productLabel(
            r['name'].toString(),
            r['color']?.toString() ?? '',
            r['size']?.toString() ?? '',
          ),
        ),
    ];
  }

  /// Cash accounts with their balances. The treasury total is their sum.
  Future<List<CashAccountRow>> cashAccounts() async {
    final rows = await _db.query('''
      SELECT a.id, a.name, a.kind,
        COALESCE((SELECT SUM(l.cash) FROM ($ledgerSql) l
                  WHERE l.account_id = a.id), 0) AS balance
      FROM cash_accounts a
      WHERE a.is_active = 1
      ORDER BY a.id
    ''');
    return rows.map(CashAccountRow.fromMap).toList();
  }

  Future<List<OptionItem>> accountOptions() async =>
      [for (final a in await cashAccounts()) a.option];

  Future<List<SupplierRow>> suppliers() async {
    final rows = await _db.query('''
      SELECT s.*,
        COALESCE((SELECT SUM(pd.total_amount) FROM purchase_documents pd
                  WHERE pd.supplier_id = s.id
                    AND COALESCE(pd.cancelled_at, '') = ''), 0) AS total_purchases,
        COALESCE((SELECT SUM(pd.paid_amount) FROM purchase_documents pd
                  WHERE pd.supplier_id = s.id
                    AND COALESCE(pd.cancelled_at, '') = ''), 0)
        + COALESCE((SELECT SUM(sp.amount) FROM supplier_payments sp
                  WHERE sp.supplier_id = s.id
                    AND COALESCE(sp.cancelled_at, '') = ''), 0) AS total_paid
      FROM suppliers s
      WHERE s.is_active = 1
      ORDER BY s.name
    ''');
    return rows.map(SupplierRow.fromMap).toList();
  }

  Future<List<PurchaseRow>> purchases() async {
    final rows = await _db.query('''
      SELECT pd.*, COALESCE(s.name, '') AS supplier_name,
        COALESCE((SELECT GROUP_CONCAT(${_labelSql('p')} || ' × ' || pl.quantity, '، ')
                  FROM purchase_lines pl JOIN products p ON p.id = pl.product_id
                  WHERE pl.purchase_id = pd.id), '') AS items,
        (SELECT GROUP_CONCAT(pl2.product_id) FROM purchase_lines pl2
                  WHERE pl2.purchase_id = pd.id) AS product_ids
      FROM purchase_documents pd
      LEFT JOIN suppliers s ON s.id = pd.supplier_id
      WHERE COALESCE(pd.cancelled_at, '') = ''
      ORDER BY pd.purchase_date DESC, pd.id DESC
    ''');
    return rows.map(PurchaseRow.fromMap).toList();
  }

  Future<PurchasesPageData> purchasesPage() async => PurchasesPageData(
        purchases: await purchases(),
        suppliers: await suppliers(),
        products: await productOptions(),
        accounts: await accountOptions(),
        hubs: await hubs(),
      );

  Future<List<CustomerRow>> customers() async {
    final rows = await _db.query('''
      SELECT c.*,
        COALESCE((SELECT MAX(substr(i.date, 1, 10)) FROM invoices i
                  WHERE i.customer_id = c.id
                    AND COALESCE(i.cancelled_at, '') = ''), '') AS last_invoice,
        COALESCE((SELECT MAX(substr(COALESCE(p.date, p.created_at), 1, 10))
                  FROM payments p WHERE p.customer_id = c.id
                    AND COALESCE(p.cancelled_at, '') = ''), '') AS last_payment
      FROM customers c
      WHERE COALESCE(c.is_archived, 0) = 0
      ORDER BY c.name
    ''');
    return rows.map(CustomerRow.fromMap).toList();
  }

  static final _salesSelect = '''
    SELECT i.*, COALESCE(${_labelSql('p')}, i.transaction_type) AS product_name,
      COALESCE(r.name, '') AS rep_name,
      COALESCE((SELECT SUM(srl.quantity) FROM sale_return_lines srl
                JOIN sale_returns sr ON sr.id = srl.return_id
                WHERE sr.invoice_id = i.id), 0) AS returned_quantity,
      COALESCE((SELECT SUM(srl.line_total) FROM sale_return_lines srl
                JOIN sale_returns sr ON sr.id = srl.return_id
                WHERE sr.invoice_id = i.id), 0) AS returned_amount
    FROM invoices i
    LEFT JOIN products p ON p.id = i.product_id
    LEFT JOIN sales_reps r ON r.id = i.rep_id
  ''';

  Future<List<SaleRow>> sales() async {
    final rows = await _db.query(
      "$_salesSelect WHERE COALESCE(i.status, '') != 'cancelled' "
      'ORDER BY i.date DESC, i.id DESC',
    );
    return rows.map(SaleRow.fromMap).toList();
  }

  Future<List<SaleReturnRow>> saleReturns() async {
    final rows = await _db.query('''
      SELECT sr.*,
        COALESCE(i.invoice_number, '') AS invoice_number,
        COALESCE(h.name, '') AS hub_name,
        COALESCE(${_labelSql('p')}, '') AS product_name,
        COALESCE(srl.quantity, 0) AS quantity,
        COALESCE(srl.unit_price, 0) AS unit_price
      FROM sale_returns sr
      LEFT JOIN sale_return_lines srl ON srl.return_id = sr.id
      LEFT JOIN products p ON p.id = srl.product_id
      LEFT JOIN hubs h ON h.id = sr.hub_id
      LEFT JOIN invoices i ON i.id = sr.invoice_id
      ORDER BY sr.return_date DESC, sr.id DESC
    ''');
    return rows.map(SaleReturnRow.fromMap).toList();
  }

  Future<SalesPageData> salesPage() async => SalesPageData(
        sales: await sales(),
        customers: await customers(),
        products: await stock(hubId: AppConfig.mainWarehouseId),
        accounts: await accountOptions(),
        hubs: await hubs(),
        returns: await saleReturns(),
        reps: await repOptions(),
      );

  Future<CustomerCardData> customerCard(int customerId) async {
    final c = await _db.query('SELECT * FROM customers WHERE id = ?', [customerId]);
    if (c.isEmpty) throw const OperationException('العميل غير موجود');
    final s = await _db.query(
      "$_salesSelect WHERE i.customer_id = ? AND COALESCE(i.status, '') != 'cancelled' "
      'ORDER BY i.date DESC, i.id DESC',
      [customerId],
    );
    final p = await _db.query(
      "SELECT id, COALESCE(date, created_at) AS date, amount, notes FROM payments "
      "WHERE customer_id = ? AND COALESCE(type, 'collect') = 'collect' "
      'ORDER BY date DESC, id DESC',
      [customerId],
    );
    return CustomerCardData(
      customer: CustomerRow.fromMap(c.first),
      sales: s.map(SaleRow.fromMap).toList(),
      collections: p.map(CollectionRow.fromMap).toList(),
    );
  }

  /// Company stock per product (for [hubId] when provided, or all hubs).
  Future<List<StockRow>> stock({int? hubId}) async {
    final qtySql = hubId != null
        ? 'COALESCE((SELECT hs.quantity FROM hub_stock hs WHERE hs.product_id = p.id AND hs.hub_id = ?), 0)'
        : 'COALESCE((SELECT SUM(hs.quantity) FROM hub_stock hs WHERE hs.product_id = p.id), 0)';
    final rows = await _db.query('''
      SELECT p.id, p.name, p.color, p.size, p.unit, p.min_stock_alert,
        $qtySql AS quantity,
        COALESCE(pw.current_wac, 0) AS current_wac
      FROM products p
      LEFT JOIN product_wac pw ON pw.product_id = p.id
      WHERE p.is_active = 1
      ORDER BY p.name, p.color, p.size
    ''', hubId != null ? [hubId] : null);
    return rows.map(StockRow.fromMap).toList();
  }

  /// Stock for one hub, or for every hub together when [hubId] is null.
  Future<StockPageData> stockPage({int? hubId}) async => StockPageData(
        await stock(hubId: hubId),
        hubs: await hubs(),
        selectedHubId: hubId,
      );

  Future<List<ExpenseRow>> expenses() async {
    final rows = await _db.query(
      "SELECT * FROM expenses WHERE COALESCE(cancelled_at, '') = '' "
      'ORDER BY date DESC, id DESC',
    );
    return rows.map(ExpenseRow.fromMap).toList();
  }

  Future<List<LedgerRow>> ledger() async {
    final rows = await _db.query(
      "SELECT l.*, COALESCE(a.name, '') AS account_name FROM ($ledgerSql) l "
      'LEFT JOIN cash_accounts a ON a.id = l.account_id '
      'ORDER BY l.date DESC, l.created_at DESC',
    );
    return rows.map(LedgerRow.fromMap).toList();
  }

  Future<double> cashBalance() => _db.getTreasuryBalance();

  Future<ExpensesPageData> expensesPage() async {
    final fs = await _reporting.getFinancialStatement();
    return ExpensesPageData(
      expenses: await expenses(),
      ledger: await ledger(),
      accounts: await cashAccounts(),
      cashBalance: await cashBalance(),
      revenue: fs.totalRevenue,
      cogs: fs.totalCogs,
      totalExpenses: fs.totalOperatingExpenses,
    );
  }

  /// All invoices (sales + purchases), newest first.
  Future<List<InvoiceRow>> invoices() async {
    final list = [
      for (final s in await sales()) InvoiceRow.sale(s),
      for (final p in await purchases()) InvoiceRow.purchase(p),
    ];
    list.sort((a, b) {
      final d = b.date.compareTo(a.date);
      return d != 0 ? d : b.id.compareTo(a.id);
    });
    return list;
  }

  Future<AccountsPageData> accountsPage() async => AccountsPageData(
        invoices: await invoices(),
        customers: await customers(),
        suppliers: await suppliers(),
        reps: await reps(),
      );

  static AccountStatement _statement({
    required bool isCustomer,
    required int id,
    required String name,
    required double opening,
    required List<({String date, String desc, double debit, double credit, String order})> moves,
  }) {
    moves.sort((a, b) => a.order.compareTo(b.order));
    var balance = opening;
    final lines = <StatementLine>[
      StatementLine(
        date: '',
        description: 'رصيد افتتاحي',
        debit: opening > 0 ? opening : 0,
        credit: opening < 0 ? -opening : 0,
        balance: opening,
      ),
    ];
    for (final m in moves) {
      balance += m.debit - m.credit;
      lines.add(StatementLine(
        date: m.date,
        description: m.desc,
        debit: m.debit,
        credit: m.credit,
        balance: balance,
      ));
    }
    return AccountStatement(isCustomer: isCustomer, id: id, name: name, lines: lines);
  }

  /// كشف حساب عميل: sales raise the balance, every payment lowers it
  /// (cash with the sale and later collections).
  Future<AccountStatement> customerStatement(int customerId) async {
    final c = await _db.query('SELECT * FROM customers WHERE id = ?', [customerId]);
    if (c.isEmpty) throw const OperationException('العميل غير موجود');
    final customer = CustomerRow.fromMap(c.first);
    final sales = await _db.query(
      "$_salesSelect WHERE i.customer_id = ? AND COALESCE(i.status, '') != 'cancelled'",
      [customerId],
    );
    final cashWithSale = await _db.query(
      "SELECT related_id, SUM(amount) AS a FROM treasury_transactions "
      "WHERE related_type = 'invoice' GROUP BY related_id",
    );
    final cashBySale = {
      for (final r in cashWithSale)
        (r['related_id'] as int?): (r['a'] as num?)?.toDouble() ?? 0.0,
    };
    final pays = await _db.query(
      "SELECT id, COALESCE(date, created_at) AS date, amount, created_at FROM payments "
      "WHERE customer_id = ? AND COALESCE(type, 'collect') = 'collect'",
      [customerId],
    );
    final moves = <({String date, String desc, double debit, double credit, String order})>[];
    for (final r in sales) {
      final s = SaleRow.fromMap(r);
      final created = r['created_at']?.toString() ?? '';
      moves.add((
        date: s.date,
        desc: 'فاتورة بيع ${s.number} — ${s.productName} × ${Fmt0.q(s.quantity)}',
        debit: s.amount,
        credit: 0,
        order: '${s.date}|$created|a',
      ));
      final cash = cashBySale[s.id] ?? 0;
      if (cash > 0) {
        moves.add((
          date: s.date,
          desc: 'نقدي مع الفاتورة ${s.number}',
          debit: 0,
          credit: cash,
          order: '${s.date}|$created|b',
        ));
      }
    }
    for (final r in pays) {
      final date = r['date'].toString();
      final d = date.length >= 10 ? date.substring(0, 10) : date;
      moves.add((
        date: d,
        desc: 'تحصيل',
        debit: 0,
        credit: (r['amount'] as num).toDouble(),
        order: '$d|${r['created_at']}|c',
      ));
    }
    final rets = await _db.query(
      'SELECT return_number, return_date, total_amount, refund_cash, created_at '
      'FROM sale_returns WHERE customer_id = ?',
      [customerId],
    );
    for (final r in rets) {
      final date = r['return_date'].toString();
      final d = date.length >= 10 ? date.substring(0, 10) : date;
      final created = r['created_at']?.toString() ?? '';
      final total = (r['total_amount'] as num?)?.toDouble() ?? 0.0;
      final ref = r['return_number']?.toString() ?? '';
      moves.add((
        date: d,
        desc: 'مرتجع مبيعات $ref',
        debit: 0,
        credit: total,
        order: '$d|$created|d',
      ));
      if (((r['refund_cash'] as num?)?.toInt() ?? 0) == 1 && total > 0) {
        moves.add((
          date: d,
          desc: 'استرداد نقدي للمرتجع $ref',
          debit: total,
          credit: 0,
          order: '$d|$created|e',
        ));
      }
    }
    return _statement(
      isCustomer: true,
      id: customer.id,
      name: customer.name,
      opening: customer.openingDebt,
      moves: moves,
    );
  }

  /// كشف حساب مورد: purchases raise what we owe, payments lower it.
  /// A negative balance means the supplier owes us.
  Future<AccountStatement> supplierStatement(int supplierId) async {
    final s = await _db.query('SELECT * FROM suppliers WHERE id = ?', [supplierId]);
    if (s.isEmpty) throw const OperationException('المورد غير موجود');
    final name = s.first['name'].toString();
    final opening = (s.first['opening_balance'] as num?)?.toDouble() ?? 0;
    final moves = <({String date, String desc, double debit, double credit, String order})>[];
    for (final r in await _db.query(
      'SELECT * FROM purchase_documents WHERE supplier_id = ?',
      [supplierId],
    )) {
      final date = r['purchase_date'].toString();
      final created = r['created_at']?.toString() ?? '';
      final total = (r['total_amount'] as num?)?.toDouble() ?? 0;
      final paid = (r['paid_amount'] as num?)?.toDouble() ?? 0;
      moves.add((
        date: date,
        desc: 'فاتورة شراء ${r['document_number']}',
        debit: total,
        credit: 0,
        order: '$date|$created|a',
      ));
      if (paid > 0) {
        moves.add((
          date: date,
          desc: 'مدفوع مع الفاتورة ${r['document_number']}',
          debit: 0,
          credit: paid,
          order: '$date|$created|b',
        ));
      }
    }
    for (final r in await _db.query(
      'SELECT * FROM supplier_payments WHERE supplier_id = ?',
      [supplierId],
    )) {
      final date = r['payment_date'].toString();
      moves.add((
        date: date,
        desc: 'سداد للمورد',
        debit: 0,
        credit: (r['amount'] as num).toDouble(),
        order: '$date|${r['created_at']}|c',
      ));
    }
    return _statement(isCustomer: false, id: supplierId, name: name, opening: opening, moves: moves);
  }

  // ════════════════════════════════════════════════════════════════
  // Writes
  // ════════════════════════════════════════════════════════════════

  // ── تيم المناديب ────────────────────────────────────────────────

  Future<void> _checkRep(int repId) async {
    final r = await _db.query(
      'SELECT id FROM sales_reps WHERE id = ? AND is_active = 1',
      [repId],
    );
    if (r.isEmpty) throw const OperationException('اختر المندوب');
  }

  /// Every rep with his own sales totals, newest activity first.
  Future<List<RepRow>> reps() async {
    final rows = await _db.query('''
      SELECT r.id, r.name, r.phone, r.is_active,
        COALESCE((SELECT COUNT(*) FROM invoices i
                  WHERE i.rep_id = r.id AND COALESCE(i.status, '') != 'cancelled'), 0)
          AS invoice_count,
        COALESCE((SELECT SUM(i.amount) FROM invoices i
                  WHERE i.rep_id = r.id AND COALESCE(i.status, '') != 'cancelled'), 0)
          AS total_sales,
        COALESCE((SELECT SUM(i.paid_amount) FROM invoices i
                  WHERE i.rep_id = r.id AND COALESCE(i.status, '') != 'cancelled'), 0)
          AS total_paid,
        COALESCE((SELECT SUM(i.remaining_amount) FROM invoices i
                  WHERE i.rep_id = r.id AND COALESCE(i.status, '') != 'cancelled'), 0)
          AS total_remaining
      FROM sales_reps r
      ORDER BY r.is_active DESC, total_sales DESC, r.name
    ''');
    return rows.map(RepRow.fromMap).toList();
  }

  /// The reps that can be picked on a new invoice.
  Future<List<OptionItem>> repOptions() async {
    final rows = await _db.query(
      'SELECT id, name FROM sales_reps WHERE is_active = 1 ORDER BY name',
    );
    return [for (final r in rows) OptionItem(r['id'] as int, r['name'].toString())];
  }

  Future<int> addRep({required String name, String? phone}) async {
    final clean = name.trim();
    if (clean.isEmpty) throw const OperationException('اكتب اسم المندوب');
    final exists = await _db.query(
      'SELECT id FROM sales_reps WHERE TRIM(name) = ? AND is_active = 1 LIMIT 1',
      [clean],
    );
    if (exists.isNotEmpty) {
      throw const OperationException('يوجد مندوب بنفس الاسم');
    }
    final id = await _db.insert('sales_reps', {
      'name': clean,
      'phone': phone,
      'is_active': 1,
      'created_at': _now(),
    });
    _changed();
    return id;
  }

  Future<void> updateRep(int id, {required String name, String? phone}) async {
    final clean = name.trim();
    if (clean.isEmpty) throw const OperationException('اكتب اسم المندوب');
    await _db.update(
      'sales_reps',
      {'name': clean, 'phone': phone},
      'id = ?',
      [id],
    );
    // The invoice keeps the rep id; its stored customer name is unaffected.
    _changed();
  }

  /// Hides the rep from the pickers; his invoices stay as they are.
  Future<void> archiveRep(int id) async {
    await _db.update('sales_reps', {'is_active': 0}, 'id = ?', [id]);
    _changed();
  }

  /// The invoices of one rep, for his statement (كشف المندوب).
  Future<List<SaleRow>> repSales(int repId) async {
    final rows = await _db.query(
      "$_salesSelect WHERE i.rep_id = ? AND COALESCE(i.status, '') != 'cancelled' "
      'ORDER BY i.date, i.id',
      [repId],
    );
    return rows.map(SaleRow.fromMap).toList();
  }

  Future<int> addSupplier({
    required String name,
    String? phone,
    double openingBalance = 0,
    String? notes,
  }) async {
    if (name.trim().isEmpty) throw const OperationException('اكتب اسم المورد');
    final id = await _db.insert('suppliers', {
      'name': name.trim(),
      'phone': phone,
      'notes': notes,
      'opening_balance': openingBalance,
      'is_active': 1,
      'created_at': _now(),
    });
    _changed();
    return id;
  }

  /// One purchase line into [hubId]. Raises stock and WAC; any
  /// unpaid part is added to the supplier's balance.
  Future<int> addPurchase({
    required int supplierId,
    required int productId,
    required double quantity,
    required double unitCost,
    required double paid,
    required String date,
    String? notes,
    int accountId = 1,
    int hubId = AppConfig.mainWarehouseId,
    String? paymentMethod,
  }) async {
    _checkDate(date);
    await _checkOpen(date);
    _checkPositive(quantity, 'الكمية');
    _checkPositive(unitCost, 'السعر');
    await _checkAccount(accountId);
    await _checkHub(hubId);
    _checkPaymentMethod(paymentMethod);
    final total = quantity * unitCost;
    if (paid < 0 || paid > total + 0.001) {
      throw const OperationException('المدفوع لا يمكن أن يزيد عن إجمالي الفاتورة');
    }
    final docNumber = _ref('PO');
    late int id;
    await _db.runInTransaction((txn) async {
      id = await txn.insert('purchase_documents', {
        'document_number': docNumber,
        'supplier_id': supplierId,
        'hub_id': hubId,
        'purchase_date': date,
        'status': 'posted',
        'total_amount': total,
        'transport_cost': 0,
        'paid_amount': paid,
        'payment_method': paymentMethod,
        'notes': notes,
        'cash_account_id': accountId,
        'created_at': _now(),
      });
      await txn.insert('purchase_lines', {
        'purchase_id': id,
        'product_id': productId,
        'quantity': quantity,
        'unit_cost': unitCost,
        'transport_cost_allocated': 0,
        'effective_unit_cost': unitCost,
        'wac_before': 0,
        'wac_after': 0,
      });
    });
    await _inventory.postPurchase(
      purchaseId: id,
      docNumber: docNumber,
      hubId: hubId,
      purchaseDate: date,
      lines: [
        PurchaseLineInput(
          productId: productId,
          quantity: quantity,
          unitCost: unitCost,
          transportCostAllocated: 0,
          effectiveUnitCost: unitCost,
        ),
      ],
      postedBy: null,
    );
    _changed();
    return id;
  }

  /// Settles what is between us and a supplier, whichever way it points.
  ///
  /// When we owe him the settlement is a payment (cash out of [accountId]).
  /// When he owes us it is recorded as a purchase — goods received against the
  /// credit — with a product and quantity when the goods actually came in, or
  /// as a settlement purchase with no lines when it is the balance alone.
  /// Either way the supplier balance moves toward zero and the ledger stays
  /// right.
  Future<int> settleSupplier({
    required int supplierId,
    required double amount,
    required String date,
    String? notes,
    int accountId = 1,
    int? productId,
    double? quantity,
    int hubId = AppConfig.mainWarehouseId,
  }) async {
    _checkPositive(amount, 'المبلغ');
    SupplierRow? row;
    for (final s in await suppliers()) {
      if (s.id == supplierId) {
        row = s;
        break;
      }
    }
    if (row == null) throw const OperationException('اختر المورد');
    final balance = row.balance;
    if (balance.abs() < 0.005) {
      throw const OperationException('رصيد المورد صفر — مفيش تسوية مطلوبة');
    }
    if (balance > 0) {
      // علينا للمورد: سداد.
      return paySupplier(
        supplierId: supplierId,
        amount: amount,
        date: date,
        notes: notes ?? 'تسوية رصيد مورد',
        accountId: accountId,
      );
    }
    // المورد مدين لنا: تتسجل مشتريات.
    if (productId != null && (quantity ?? 0) > 0) {
      final qty = quantity!;
      return addPurchase(
        supplierId: supplierId,
        productId: productId,
        quantity: qty,
        unitCost: amount / qty,
        paid: 0,
        date: date,
        notes: notes ?? 'تسوية رصيد مورد',
        accountId: accountId,
        hubId: hubId,
      );
    }
    _checkDate(date);
    await _checkOpen(date);
    await _checkAccount(accountId);
    await _checkHub(hubId);
    final id = await _db.insert('purchase_documents', {
      'document_number': _ref('PO'),
      'supplier_id': supplierId,
      'hub_id': hubId,
      'purchase_date': date,
      'status': 'posted',
      'total_amount': amount,
      'transport_cost': 0,
      'paid_amount': 0,
      'payment_method': null,
      'notes': notes ?? 'تسوية رصيد مورد',
      'cash_account_id': accountId,
      'created_at': _now(),
    });
    _changed();
    return id;
  }

  Future<int> paySupplier({
    required int supplierId,
    required double amount,
    required String date,
    String? notes,
    int accountId = 1,
  }) async {
    _checkDate(date);
    await _checkOpen(date);
    _checkPositive(amount, 'المبلغ');
    await _checkAccount(accountId);
    final id = await _db.insert('supplier_payments', {
      'payment_ref': _ref('SPY'),
      'supplier_id': supplierId,
      'amount': amount,
      'payment_date': date,
      'method': 'cash',
      'notes': notes,
      'cash_account_id': accountId,
      'created_at': _now(),
    });
    _changed();
    return id;
  }

  Future<int> addCustomer({
    required String name,
    String? phone,
    String? address,
    double openingDebt = 0,
  }) async {
    if (name.trim().isEmpty) throw const OperationException('اكتب اسم العميل');
    final id = await _db.insert('customers', {
      'name': name.trim(),
      'phone': phone,
      'address': address,
      'opening_tomato_debt': openingDebt,
      'created_at': _now(),
    });
    _changed();
    return id;
  }

  Future<void> archiveCustomer(int id) async {
    await _db.update('customers', {'is_archived': 1}, 'id = ?', [id]);
    _changed();
  }

  /// A sale from [hubId] to a customer picked on the Sales page.
  /// Lowers stock (cost frozen at WAC), adds the unpaid part to the customer's
  /// credit and puts the paid part in the treasury.
  Future<int> addSale({
    required int customerId,
    required int productId,
    required double quantity,
    required double unitPrice,
    required double paid,
    required String date,
    String? notes,
    int accountId = 1,
    int hubId = AppConfig.mainWarehouseId,
    String? paymentMethod,
    int? repId,
  }) async {
    _checkDate(date);
    await _checkOpen(date);
    _checkPositive(quantity, 'الكمية');
    _checkPositive(unitPrice, 'السعر');
    await _checkAccount(accountId);
    await _checkHub(hubId);
    _checkPaymentMethod(paymentMethod);
    final amount = quantity * unitPrice;
    if (paid < 0 || paid > amount + 0.001) {
      throw const OperationException('المدفوع لا يمكن أن يزيد عن إجمالي الفاتورة');
    }
    final available = await _db.getHubStock(hubId, productId);
    if (available + 0.0001 < quantity) {
      throw OperationException('الكمية غير متوفرة في المخزن. المتاح: $available');
    }
    final cust = await _db.query('SELECT name FROM customers WHERE id = ?', [customerId]);
    if (cust.isEmpty) throw const OperationException('اختر العميل');
    final prod = await _db.query(
      "SELECT ${_labelSql('p')} AS name FROM products p WHERE p.id = ?",
      [productId],
    );
    if (repId != null) await _checkRep(repId);

    final remaining = amount - paid;
    final number = _ref('INV');
    final id = await _db.insert('invoices', {
      'invoice_number': number,
      'customer_id': customerId,
      'customer_name': cust.first['name'],
      'date': date,
      'transaction_type': prod.isEmpty ? 'بيع' : prod.first['name'],
      'quantity': quantity,
      'unit_price': unitPrice,
      'previous_balance': 0,
      'current_balance': 0,
      'amount': amount,
      'paid_amount': paid,
      'remaining_amount': remaining,
      'status': remaining <= 0.0001 ? 'paid' : (paid > 0 ? 'partial' : 'unpaid'),
      'payment_method': paymentMethod,
      'notes': notes,
      'product_id': productId,
      'hub_id': hubId,
      'cash_account_id': accountId,
      'rep_id': repId,
      'created_at': _now(),
    });
    try {
      await _inventory.postSale(
        invoiceId: id,
        hubId: hubId,
        productId: productId,
        quantity: quantity,
        salePrice: unitPrice,
        saleDate: date,
        postedBy: null,
      );
    } catch (_) {
      await _db.delete('invoices', 'id = ?', [id]);
      rethrow;
    }
    await _db.query(
      'UPDATE customers SET tomato_amount = COALESCE(tomato_amount, 0) + ?, '
      'paid_amount = COALESCE(paid_amount, 0) + ? WHERE id = ?',
      [amount, paid, customerId],
    );
    if (paid > 0) {
      await _treasuryRow(
        type: 'collection',
        amount: paid,
        date: date,
        accountId: accountId,
        relatedId: id,
        relatedType: 'invoice',
        notes: 'نقدي مع فاتورة بيع $number',
      );
    }
    _changed();
    return id;
  }

  /// Customer sale return into [hubId]. Raises hub_stock, writes the reverse
  /// movement row, lowers customer sales balance (`tomato_amount`), and if
  /// [refundCash] is true also lowers `paid_amount` and writes a cash-out row
  /// in treasury_transactions so the treasury sees the refund.
  Future<int> addSaleReturn({
    required int customerId,
    required int productId,
    required double quantity,
    required double unitPrice,
    required bool refundCash,
    required String date,
    int hubId = AppConfig.mainWarehouseId,
    int accountId = 1,
    String? notes,
    int? invoiceId,
  }) async {
    _checkDate(date);
    await _checkOpen(date);
    _checkPositive(quantity, 'الكمية');
    _checkPositive(unitPrice, 'السعر');
    await _checkHub(hubId);
    if (refundCash) await _checkAccount(accountId);

    // Returning against the original invoice: the invoice must belong to the
    // customer and the returned quantity may not pass what is still out.
    if (invoiceId != null) {
      final inv = await _db.query(
        'SELECT customer_id, quantity FROM invoices WHERE id = ?',
        [invoiceId],
      );
      if (inv.isEmpty) throw const OperationException('الفاتورة غير موجودة');
      if ((inv.first['customer_id'] as int?) != customerId) {
        throw const OperationException('الفاتورة لا تخص هذا العميل');
      }
      final soldQty = (inv.first['quantity'] as num?)?.toDouble() ?? 0.0;
      final returned = await _db.query(
        'SELECT COALESCE(SUM(srl.quantity), 0) AS q FROM sale_return_lines srl '
        'JOIN sale_returns sr ON sr.id = srl.return_id WHERE sr.invoice_id = ?',
        [invoiceId],
      );
      final already = (returned.first['q'] as num?)?.toDouble() ?? 0.0;
      if (already + quantity > soldQty + 0.0001) {
        throw OperationException(
          'الكمية المرتجعة أكبر من المتبقي في الفاتورة. المتاح: ${Fmt0.q(soldQty - already)}',
        );
      }
    }

    final cust = await _db.query('SELECT name FROM customers WHERE id = ?', [customerId]);
    if (cust.isEmpty) throw const OperationException('اختر العميل');
    final prod = await _db.query(
      'SELECT id FROM products WHERE id = ? AND is_active = 1',
      [productId],
    );
    if (prod.isEmpty) throw const OperationException('اختر الصنف');

    final totalAmount = quantity * unitPrice;
    final returnNumber = _ref('RET');
    final now = _now();
    late int returnId;

    await _db.runInTransaction((txn) async {
      final wacRow = await _db.getProductWac(productId, txn);
      final wacAtReturn = (wacRow?['current_wac'] as num?)?.toDouble() ?? 0.0;
      final prevQty = (wacRow?['total_quantity'] as num?)?.toDouble() ?? 0.0;
      final prevVal = (wacRow?['total_value'] as num?)?.toDouble() ?? 0.0;

      returnId = await txn.insert('sale_returns', {
        'return_number': returnNumber,
        'customer_id': customerId,
        'customer_name': cust.first['name'],
        'hub_id': hubId,
        'invoice_id': invoiceId,
        'return_date': date,
        'total_amount': totalAmount,
        'refund_cash': refundCash ? 1 : 0,
        'paid_amount': refundCash ? totalAmount : 0.0,
        'cash_account_id': accountId,
        'notes': notes,
        'created_by': null,
        'created_at': now,
      });

      await txn.insert('sale_return_lines', {
        'return_id': returnId,
        'product_id': productId,
        'quantity': quantity,
        'unit_price': unitPrice,
        'wac_at_return': wacAtReturn,
        'line_total': totalAmount,
      });

      final currentQty = await _db.getHubStock(hubId, productId, txn);
      await _db.upsertHubStock(txn, hubId, productId, currentQty + quantity);

      final newQty = prevQty + quantity;
      final newVal = double.parse((prevVal + quantity * wacAtReturn).toStringAsFixed(2));
      await _db.updateProductWac(txn, productId, wacAtReturn, newQty, newVal);

      await txn.insert('inventory_movements', {
        'movement_ref': _ref('SRT'),
        'movement_type': 'sale_return_in',
        'product_id': productId,
        'source_hub_id': null,
        'dest_hub_id': hubId,
        'quantity': quantity,
        'wac_at_movement': wacAtReturn,
        'value_moved': quantity * wacAtReturn,
        'related_doc_id': returnId,
        'related_doc_type': 'sale_return',
        'posted_date': date,
        'posted_by': null,
        'node_id': 'A',
        'sync_status': 'local',
        'created_at': now,
      });

      await txn.rawUpdate(
        'UPDATE customers SET tomato_amount = COALESCE(tomato_amount, 0) - ?, '
        'paid_amount = COALESCE(paid_amount, 0) - ? WHERE id = ?',
        [totalAmount, refundCash ? totalAmount : 0.0, customerId],
      );
    });

    if (refundCash) {
      await _treasuryRow(
        type: 'sale_return_refund',
        amount: -totalAmount,
        date: date,
        accountId: accountId,
        relatedId: returnId,
        relatedType: 'sale_return',
        notes: 'استرداد نقدي لمرتجع مبيعات $returnNumber',
      );
    }

    _changed();
    return returnId;
  }

  Future<int> addHub({
    required String name,
    String hubType = 'warehouse',
    String? description,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) throw const OperationException('اكتب اسم المخزن');
    final dup = await _db.query(
      'SELECT id FROM hubs WHERE is_active = 1 AND TRIM(name) = ?',
      [trimmed],
    );
    if (dup.isNotEmpty) throw const OperationException('يوجد مخزن بنفس الاسم');
    final id = await _db.insert('hubs', {
      'name': trimmed,
      'hub_type': hubType,
      'description': description,
      'is_active': 1,
      'created_at': _now(),
    });
    _changed();
    return id;
  }

  Future<void> transferStock({
    required int sourceHubId,
    required int destHubId,
    required int productId,
    required double quantity,
    required String date,
    String? notes,
  }) async {
    _checkDate(date);
    await _checkOpen(date);
    _checkPositive(quantity, 'الكمية');
    await _checkHub(sourceHubId);
    await _checkHub(destHubId);
    if (sourceHubId == destHubId) {
      throw const OperationException('اختر مخزنين مختلفين');
    }
    final available = await _db.getHubStock(sourceHubId, productId);
    if (available + 0.0001 < quantity) {
      throw OperationException('الكمية غير متوفرة في المخزن المصدر. المتاح: ${Fmt0.q(available)}');
    }
    await _inventory.postTransfer(
      sourceHubId: sourceHubId,
      destHubId: destHubId,
      productId: productId,
      quantity: quantity,
      transferDate: date,
      createdBy: null,
      notes: notes,
    );
    _changed();
  }

  /// Every stock movement between two hubs, newest first.
  Future<List<TransferRow>> stockTransfers() async {
    final rows = await _db.query('''
      SELECT t.*, COALESCE(s.name, '') AS source_name, COALESCE(d.name, '') AS dest_name,
        COALESCE(${_labelSql('p')}, '') AS product_name
      FROM stock_transfers t
      LEFT JOIN hubs s ON s.id = t.source_hub_id
      LEFT JOIN hubs d ON d.id = t.dest_hub_id
      LEFT JOIN products p ON p.id = t.product_id
      ORDER BY t.transfer_date DESC, t.id DESC
    ''');
    return rows.map(TransferRow.fromMap).toList();
  }

  /// Customer pays part of the credit: reduces the balance and settles the
  /// oldest unpaid sales first.
  Future<int> collectFromCustomer({
    required int customerId,
    required double amount,
    required String date,
    String? notes,
    int accountId = 1,
  }) async {
    _checkDate(date);
    await _checkOpen(date);
    _checkPositive(amount, 'المبلغ');
    await _checkAccount(accountId);
    late int id;
    await _db.runInTransaction((txn) async {
      id = await txn.insert('payments', {
        'payment_number': _ref('PAY'),
        'customer_id': customerId,
        'amount': amount,
        'method': 'cash',
        'notes': notes,
        'type': 'collect',
        'date': date,
        'cash_account_id': accountId,
        'created_at': _now(),
      });
      await txn.rawUpdate(
        'UPDATE customers SET paid_amount = COALESCE(paid_amount, 0) + ? WHERE id = ?',
        [amount, customerId],
      );
      var left = amount;
      final open = await txn.query(
        'invoices',
        where: "customer_id = ? AND remaining_amount > 0 AND COALESCE(status, '') != 'cancelled'",
        whereArgs: [customerId],
        orderBy: 'date ASC, id ASC',
      );
      for (final inv in open) {
        if (left <= 0) break;
        final rem = (inv['remaining_amount'] as num).toDouble();
        final paidNow = left >= rem ? rem : left;
        left -= paidNow;
        final newRem = rem - paidNow;
        await txn.update(
          'invoices',
          {
            'paid_amount': ((inv['paid_amount'] as num?)?.toDouble() ?? 0) + paidNow,
            'remaining_amount': newRem,
            'status': newRem <= 0.0001 ? 'paid' : 'partial',
          },
          where: 'id = ?',
          whereArgs: [inv['id']],
        );
      }
    });
    _changed();
    return id;
  }

  Future<int> addProduct({
    required String name,
    required String unit,
    double minAlert = 0,
    String color = '',
    String size = '',
  }) async {
    if (name.trim().isEmpty) throw const OperationException('اكتب اسم الصنف');
    final existing = await _findProduct(name, color, size);
    if (existing != null) {
      throw OperationException('الصنف "${productLabel(name.trim(), color.trim(), size.trim())}" موجود بالفعل');
    }
    final id = await _insertProduct(name: name, unit: unit, minAlert: minAlert, color: color, size: size);
    _changed();
    return id;
  }

  Future<void> updateProduct({
    required int id,
    required String name,
    required String unit,
    double minAlert = 0,
    String color = '',
    String size = '',
  }) async {
    if (name.trim().isEmpty) throw const OperationException('اكتب اسم الصنف');
    final existing = await _findProduct(name, color, size);
    if (existing != null && existing != id) {
      throw OperationException(
        'الصنف "${productLabel(name.trim(), color.trim(), size.trim())}" موجود بالفعل',
      );
    }
    await _db.update(
      'products',
      {
        'name': name.trim(),
        'color': color.trim(),
        'size': size.trim(),
        'unit': unit.trim().isEmpty ? 'كرتون' : unit.trim(),
        'min_stock_alert': minAlert,
      },
      'id = ?',
      [id],
    );
    _changed();
  }

  Future<void> deleteProduct(int id) async {
    const usedMsg = 'الصنف ده مستخدم في حركات، مش هينفع يتحذف';
    for (final sql in const [
      'SELECT 1 FROM purchase_lines WHERE product_id = ? LIMIT 1',
      'SELECT 1 FROM sale_lines WHERE product_id = ? LIMIT 1',
      'SELECT 1 FROM invoices WHERE product_id = ? LIMIT 1',
      'SELECT 1 FROM inventory_movements WHERE product_id = ? LIMIT 1',
      'SELECT 1 FROM stock_transfers WHERE product_id = ? LIMIT 1',
      'SELECT 1 FROM wac_history WHERE product_id = ? LIMIT 1',
      'SELECT 1 FROM hub_stock WHERE product_id = ? AND quantity != 0 LIMIT 1',
    ]) {
      final rows = await _db.query(sql, [id]);
      if (rows.isNotEmpty) {
        throw const OperationException(usedMsg);
      }
    }
    await _db.runInTransaction((txn) async {
      await txn.delete('hub_stock', where: 'product_id = ?', whereArgs: [id]);
      await txn.delete('product_wac', where: 'product_id = ?', whereArgs: [id]);
      await txn.delete('products', where: 'id = ?', whereArgs: [id]);
    });
    _changed();
  }

  Future<int?> _findProduct(String name, String color, String size) async {
    final r = await _db.query(
      "SELECT id FROM products WHERE is_active = 1 AND TRIM(name) = ? "
      "AND COALESCE(color, '') = ? AND COALESCE(size, '') = ?",
      [name.trim(), color.trim(), size.trim()],
    );
    return r.isEmpty ? null : r.first['id'] as int;
  }

  Future<int> _insertProduct({
    required String name,
    required String unit,
    double minAlert = 0,
    String color = '',
    String size = '',
  }) async {
    final now = _now();
    final id = await _db.insert('products', {
      'name': name.trim(),
      'color': color.trim(),
      'size': size.trim(),
      'unit': unit.trim().isEmpty ? 'كرتون' : unit.trim(),
      'min_stock_alert': minAlert,
      'is_active': 1,
      'created_at': now,
    });
    await _db.insert('product_wac', {
      'product_id': id,
      'current_wac': 0,
      'total_quantity': 0,
      'total_value': 0,
      'updated_at': now,
    });
    return id;
  }

  /// رصيد افتتاحي لصنف: stock in the main warehouse on the opening date.
  Future<void> addOpeningStock({
    required int productId,
    required double quantity,
    required double unitCost,
  }) async {
    _checkPositive(quantity, 'الكمية');
    if (unitCost < 0) throw const OperationException('التكلفة لا يمكن أن تكون سالبة');
    await _inventory.postOpeningStock(
      hubId: AppConfig.mainWarehouseId,
      productId: productId,
      quantity: quantity,
      unitCost: unitCost,
      date: AppConfig.openingDateIso,
    );
    _changed();
  }

  /// Imports opening stock lines (from Excel). Products are matched by name,
  /// color and size, and created when missing. Returns the lines imported.
  Future<int> importOpeningStock(List<OpeningStockLine> lines) async {
    var count = 0;
    for (final l in lines) {
      if (l.name.trim().isEmpty || l.quantity <= 0) continue;
      final id = await _findProduct(l.name, l.color, l.size) ??
          await _insertProduct(name: l.name, unit: l.unit, color: l.color, size: l.size);
      await _inventory.postOpeningStock(
        hubId: AppConfig.mainWarehouseId,
        productId: id,
        quantity: l.quantity,
        unitCost: l.unitCost < 0 ? 0 : l.unitCost,
        date: AppConfig.openingDateIso,
      );
      count++;
    }
    _changed();
    return count;
  }

  Future<int> addExpense({
    required double amount,
    required String category,
    required String description,
    required String date,
    int accountId = 1,
  }) async {
    _checkDate(date);
    await _checkOpen(date);
    _checkPositive(amount, 'المبلغ');
    await _checkAccount(accountId);
    final id = await _db.insert('expenses', {
      'amount': amount,
      'category': category,
      'description': description.trim().isEmpty ? category : description.trim(),
      'date': date,
      'cash_account_id': accountId,
      'created_at': _now(),
    });
    _changed();
    return id;
  }

  Future<int> _treasuryRow({
    required String type,
    required double amount,
    required String date,
    required int accountId,
    int? relatedId,
    String? relatedType,
    String? notes,
  }) async {
    final id = await _treasury.recordTransaction(
      type: type,
      amount: amount,
      date: date,
      relatedId: relatedId,
      relatedType: relatedType,
      notes: notes,
    );
    await _db.update(
      'treasury_transactions',
      {'cash_account_id': accountId},
      'id = ?',
      [id],
    );
    return id;
  }

  /// Deposit or withdrawal on a cash account. An opening cash balance is a
  /// deposit dated on the opening day.
  Future<int> addTreasuryEntry({
    required bool deposit,
    required double amount,
    required String date,
    String? notes,
    int accountId = 1,
  }) async {
    _checkDate(date);
    await _checkOpen(date);
    _checkPositive(amount, 'المبلغ');
    await _checkAccount(accountId);
    final id = await _treasuryRow(
      type: deposit ? 'capital_deposit' : 'withdrawal',
      amount: deposit ? amount : -amount,
      date: date,
      accountId: accountId,
      notes: notes,
    );
    _changed();
    return id;
  }

  /// A new cash account: a person holding custody or a wallet.
  Future<int> addCashAccount({required String name, String kind = 'person'}) async {
    if (name.trim().isEmpty) throw const OperationException('اكتب اسم الحساب');
    final dup = await _db.query(
      'SELECT id FROM cash_accounts WHERE is_active = 1 AND TRIM(name) = ?',
      [name.trim()],
    );
    if (dup.isNotEmpty) throw const OperationException('يوجد حساب بنفس الاسم');
    final id = await _db.insert('cash_accounts', {
      'name': name.trim(),
      'kind': kind == 'wallet' ? 'wallet' : 'person',
      'is_active': 1,
      'created_at': _now(),
    });
    _changed();
    return id;
  }

  /// Moves cash between accounts (e.g. custody from الخزنة to a person, or
  /// a person handing cash back). The treasury total does not change.
  Future<int> transferCash({
    required int fromAccountId,
    required int toAccountId,
    required double amount,
    required String date,
    String? notes,
  }) async {
    _checkDate(date);
    await _checkOpen(date);
    _checkPositive(amount, 'المبلغ');
    if (fromAccountId == toAccountId) {
      throw const OperationException('اختر حسابين مختلفين');
    }
    await _checkAccount(fromAccountId);
    await _checkAccount(toAccountId);
    final id = await _db.insert('cash_transfers', {
      'from_account_id': fromAccountId,
      'to_account_id': toAccountId,
      'amount': amount,
      'date': date,
      'notes': notes,
      'created_at': _now(),
    });
    _changed();
    return id;
  }

  // ════════════════════════════════════════════════════════════════
  // تقفيل الشهر (monthly close)
  //
  // Closing a month records its totals and starts the dashboard's flows from
  // the first day after it. Nothing is moved or copied: stock quantities, cash
  // balances and customer/supplier balances are running figures and carry over
  // by themselves. A closed month refuses new operations dated inside it until
  // it is opened again, so its numbers cannot change after the fact.
  // ════════════════════════════════════════════════════════════════

  static String periodOf(String isoDate) =>
      isoDate.length >= 7 ? isoDate.substring(0, 7) : isoDate;

  Future<List<MonthClose>> monthCloses() async {
    final rows = await _db.query('SELECT * FROM month_closes ORDER BY period DESC');
    return rows.map(MonthClose.fromMap).toList();
  }

  Future<MonthClose?> lastMonthClose() async {
    final rows = await _db.query(
      'SELECT * FROM month_closes ORDER BY period DESC LIMIT 1',
    );
    return rows.isEmpty ? null : MonthClose.fromMap(rows.first);
  }

  Future<MonthClose?> monthClose(String period) async {
    final rows = await _db.query(
      'SELECT * FROM month_closes WHERE period = ?',
      [period],
    );
    return rows.isEmpty ? null : MonthClose.fromMap(rows.first);
  }

  Future<bool> isPeriodClosed(String isoDate) async =>
      await monthClose(periodOf(isoDate)) != null;

  /// Refuses work dated inside a closed month.
  Future<void> _checkOpen(String isoDate) async {
    final closed = await isPeriodClosed(isoDate);
    if (closed) {
      throw OperationException(
        'شهر ${periodOf(isoDate)} مقفول — افتح الشهر من الإعدادات قبل التسجيل فيه',
      );
    }
  }

  /// Closes [period] ('YYYY-MM'): records its totals with who closed it.
  Future<MonthClose> closeMonth({
    required String period,
    int? closedBy,
    String? closedByName,
  }) async {
    if (!RegExp(r'^\d{4}-\d{2}$').hasMatch(period)) {
      throw const OperationException('اختر الشهر اللي هيتقفل');
    }
    final now = DateTime.now();
    final currentPeriod = '${now.year}-${now.month.toString().padLeft(2, '0')}';
    if (period.compareTo(currentPeriod) > 0) {
      throw const OperationException('مينفعش تقفل شهر لسه مجاش');
    }
    if (await monthClose(period) != null) {
      throw const OperationException('الشهر مقفول بالفعل');
    }
    final from = '$period-01';
    final snapshot = await _periodSnapshot(period, from);
    await _db.insert('month_closes', {
      'period': period,
      'closed_at': _now(),
      'closed_by': closedBy,
      'closed_by_name': closedByName,
      'snapshot': jsonEncode(snapshot),
    });
    _changed();
    return MonthClose(
      period: period,
      closedAt: _now(),
      closedByName: closedByName ?? '',
      snapshot: snapshot,
    );
  }

  /// Opens a closed month again. The snapshot is dropped; the month's figures
  /// come back from the data as it is then.
  Future<void> reopenMonth(String period) async {
    await _db.delete('month_closes', 'period = ?', [period]);
    _changed();
  }

  Future<Map<String, dynamic>> _periodSnapshot(String period, String from) async {
    final to = _monthEnd(period);
    double sum(List<Map<String, Object?>> rows) =>
        (rows.first['s'] as num?)?.toDouble() ?? 0.0;
    final sales = await _db.query(
      "SELECT COALESCE(SUM(amount), 0) AS s FROM invoices "
      "WHERE substr(date, 1, 10) BETWEEN ? AND ? "
      "AND COALESCE(status, '') != 'cancelled' AND COALESCE(cancelled_at, '') = ''",
      [from, to],
    );
    final returns = await _db.query(
      'SELECT COALESCE(SUM(total_amount), 0) AS s FROM sale_returns '
      "WHERE substr(return_date, 1, 10) BETWEEN ? AND ? "
      "AND COALESCE(cancelled_at, '') = ''",
      [from, to],
    );
    final purchases = await _db.query(
      'SELECT COALESCE(SUM(total_amount), 0) AS s FROM purchase_documents '
      "WHERE substr(purchase_date, 1, 10) BETWEEN ? AND ? "
      "AND COALESCE(cancelled_at, '') = ''",
      [from, to],
    );
    final expenses = await _db.query(
      'SELECT COALESCE(SUM(amount), 0) AS s FROM expenses '
      "WHERE substr(date, 1, 10) BETWEEN ? AND ? "
      "AND COALESCE(cancelled_at, '') = ''",
      [from, to],
    );
    final ledgerRows = await _db.query(
      'SELECT cash FROM ($ledgerSql) l WHERE substr(l.date, 1, 10) BETWEEN ? AND ?',
      [from, to],
    );
    var cashIn = 0.0;
    var cashOut = 0.0;
    for (final r in ledgerRows) {
      final c = (r['cash'] as num?)?.toDouble() ?? 0.0;
      if (c > 0) cashIn += c;
      if (c < 0) cashOut += -c;
    }
    final customerDebt = await _db.query(
      'SELECT COALESCE(SUM(COALESCE(opening_tomato_debt, 0) + COALESCE(tomato_amount, 0) '
      '- COALESCE(paid_amount, 0)), 0) AS s FROM customers '
      'WHERE COALESCE(is_archived, 0) = 0',
    );
    final stock = await _db.query(
      'SELECT COALESCE(SUM(hs.quantity), 0) AS s, '
      'COALESCE(SUM(hs.quantity * COALESCE(pw.current_wac, 0)), 0) AS v '
      'FROM hub_stock hs LEFT JOIN product_wac pw ON pw.product_id = hs.product_id',
    );
    return {
      'period': period,
      'sales': sum(sales),
      'returns': sum(returns),
      'purchases': sum(purchases),
      'expenses': sum(expenses),
      'cash_in': cashIn,
      'cash_out': cashOut,
      'net_cash': cashIn - cashOut,
      'customer_debt': sum(customerDebt),
      'stock_quantity': (stock.first['s'] as num?)?.toDouble() ?? 0.0,
      'stock_value': (stock.first['v'] as num?)?.toDouble() ?? 0.0,
      'treasury': await cashBalance(),
    };
  }

  static String _monthEnd(String period) {
    final year = int.tryParse(period.split('-').first) ?? 1970;
    final month = int.tryParse(period.split('-').last) ?? 1;
    final lastDay = DateTime(year, month + 1, 0).day;
    return '$period-${lastDay.toString().padLeft(2, '0')}';
  }

  // ════════════════════════════════════════════════════════════════
  // إلغاء عملية مسجّلة (reversal)
  //
  // A wrong operation is not edited, it is cancelled: the row stays in the
  // database marked cancelled, its effect on stock, balances and the treasury
  // is undone, and `reversals` records who cancelled it and why.
  // ════════════════════════════════════════════════════════════════

  static String _str(Object? v) => v?.toString() ?? '';

  Future<void> _recordReversal({
    required String docType,
    required int docId,
    String? docRef,
    String? reason,
    double amount = 0,
    int? reversedBy,
    String? reversedByName,
  }) async {
    await _db.insert('reversals', {
      'doc_type': docType,
      'doc_id': docId,
      'doc_ref': docRef,
      'reason': reason,
      'amount': amount,
      'reversed_by': reversedBy,
      'reversed_by_name': reversedByName,
      'reversed_at': _now(),
    });
  }

  /// Cancels one row of [table] by id, keeping the record.
  Future<void> _cancelRow(String table, int id, int? reversedBy) async {
    await _db.update(
      table,
      {'cancelled_at': _now(), 'cancelled_by': reversedBy},
      'id = ?',
      [id],
    );
  }

  /// The reversals recorded for a document type, newest first. Settings shows
  /// them so every cancellation can be traced to the person who made it.
  Future<List<Map<String, Object?>>> reversals({int limit = 200}) => _db.query(
        'SELECT * FROM reversals ORDER BY reversed_at DESC LIMIT $limit',
      );

  /// Cancels any operation the operations page lists, by its ledger kind.
  Future<void> reverseOperation({
    required String kind,
    required int docId,
    String? reason,
    int? reversedBy,
    String? reversedByName,
  }) async {
    switch (kind) {
      case 'sale':
        return reverseInvoice(docId,
            reason: reason, reversedBy: reversedBy, reversedByName: reversedByName);
      case 'purchase':
        return reversePurchase(docId,
            reason: reason, reversedBy: reversedBy, reversedByName: reversedByName);
      case 'supplier_payment':
        return reverseSupplierPayment(docId,
            reason: reason, reversedBy: reversedBy, reversedByName: reversedByName);
      case 'collection':
        return reverseCollection(docId,
            reason: reason, reversedBy: reversedBy, reversedByName: reversedByName);
      case 'sale_return':
        return reverseSaleReturn(docId,
            reason: reason, reversedBy: reversedBy, reversedByName: reversedByName);
      case 'expense':
        return reverseExpense(docId,
            reason: reason, reversedBy: reversedBy, reversedByName: reversedByName);
      case 'capital_deposit':
      case 'withdrawal':
        return reverseTreasuryEntry(docId,
            reason: reason, reversedBy: reversedBy, reversedByName: reversedByName);
      case 'transfer_out':
      case 'transfer_in':
        return reverseTransfer(docId,
            reason: reason, reversedBy: reversedBy, reversedByName: reversedByName);
      default:
        throw const OperationException('لا يمكن إلغاء هذا النوع من العمليات');
    }
  }

  /// A sale invoice: the goods come back at their frozen cost, the customer's
  /// balance and the cash taken with the invoice go back, and the invoice stays
  /// on record as ملغاة.
  Future<void> reverseInvoice(
    int id, {
    String? reason,
    int? reversedBy,
    String? reversedByName,
  }) async {
    final rows = await _db.query('SELECT * FROM invoices WHERE id = ?', [id]);
    if (rows.isEmpty) throw const OperationException('الفاتورة غير موجودة');
    final inv = rows.first;
    if (_str(inv['status']) == 'cancelled' || _str(inv['cancelled_at']).isNotEmpty) {
      throw const OperationException('الفاتورة ملغاة بالفعل');
    }
    final amount = (inv['amount'] as num?)?.toDouble() ?? 0.0;
    final paid = (inv['paid_amount'] as num?)?.toDouble() ?? 0.0;
    final customerId = inv['customer_id'] as int?;
    final hubId = (inv['hub_id'] as int?) ?? AppConfig.mainWarehouseId;
    final number = _str(inv['invoice_number']);
    await _checkOpen(_str(inv['date']));
    final now = _now();

    final lines = await _db.query('SELECT * FROM sale_lines WHERE invoice_id = ?', [id]);
    final fallbackWac = (inv['cost_snapshot'] as num?)?.toDouble() ??
        (inv['unit_price'] as num?)?.toDouble() ??
        0.0;

    await _db.runInTransaction((txn) async {
      if (lines.isEmpty) {
        // An invoice recorded before sale_lines existed: put its quantity back
        // at the frozen cost it carries.
        final productId = inv['product_id'] as int?;
        final quantity = (inv['quantity'] as num?)?.toDouble() ?? 0.0;
        if (productId != null && quantity > 0) {
          await _restoreStock(
            txn,
            hubId: hubId,
            productId: productId,
            quantity: quantity,
            unitCost: fallbackWac,
            ref: _ref('RVN'),
            docId: id,
            date: _str(inv['date']),
          );
        }
      } else {
        for (final l in lines) {
          await _restoreStock(
            txn,
            hubId: (l['hub_id'] as int?) ?? hubId,
            productId: l['product_id'] as int,
            quantity: (l['quantity'] as num?)?.toDouble() ?? 0.0,
            unitCost: (l['wac_at_sale'] as num?)?.toDouble() ?? fallbackWac,
            ref: _ref('RVN'),
            docId: id,
            date: _str(inv['date']),
          );
        }
      }

      if (customerId != null) {
        await txn.rawUpdate(
          'UPDATE customers SET tomato_amount = COALESCE(tomato_amount, 0) - ?, '
          'paid_amount = COALESCE(paid_amount, 0) - ? WHERE id = ?',
          [amount, paid, customerId],
        );
      }

      await txn.update(
        'invoices',
        {
          'status': 'cancelled',
          'cancelled_at': now,
          'cancelled_by': reversedBy,
          'remaining_amount': 0.0,
        },
        where: 'id = ?',
        whereArgs: [id],
      );

      // The cash taken with this invoice is part of it, not a separate entry.
      await txn.rawUpdate(
        "UPDATE treasury_transactions SET cancelled_at = ?, cancelled_by = ? "
        "WHERE related_type = 'invoice' AND related_id = ? "
        "AND COALESCE(cancelled_at, '') = ''",
        [now, reversedBy, id],
      );
    });

    await _recordReversal(
      docType: 'invoice',
      docId: id,
      docRef: number,
      reason: reason,
      amount: amount,
      reversedBy: reversedBy,
      reversedByName: reversedByName,
    );
    _changed();
  }

  /// Puts [quantity] back into a hub and into the company average cost.
  Future<void> _restoreStock(
    Transaction txn, {
    required int hubId,
    required int productId,
    required double quantity,
    required double unitCost,
    required String ref,
    required int docId,
    required String date,
  }) async {
    if (quantity <= 0) return;
    final currentQty = await _db.getHubStock(hubId, productId, txn);
    await _db.upsertHubStock(txn, hubId, productId, currentQty + quantity);
    final wacRow = await _db.getProductWac(productId, txn);
    final prevQty = (wacRow?['total_quantity'] as num?)?.toDouble() ?? 0.0;
    final prevVal = (wacRow?['total_value'] as num?)?.toDouble() ?? 0.0;
    final newQty = prevQty + quantity;
    final newVal = prevVal + quantity * unitCost;
    final newWac = newQty > 0 ? newVal / newQty : unitCost;
    await _db.updateProductWac(txn, productId, newWac, newQty, newVal);
    await txn.insert('inventory_movements', {
      'movement_ref': ref,
      'movement_type': 'reversal_in',
      'product_id': productId,
      'source_hub_id': null,
      'dest_hub_id': hubId,
      'quantity': quantity,
      'wac_at_movement': unitCost,
      'value_moved': quantity * unitCost,
      'related_doc_id': docId,
      'related_doc_type': 'reversal',
      'posted_date': date,
      'posted_by': null,
      'node_id': 'A',
      'sync_status': 'local',
      'created_at': _now(),
    });
  }

  /// Takes [quantity] back out of a hub and out of the company average cost.
  Future<void> _takeStockBack(
    Transaction txn, {
    required int hubId,
    required int productId,
    required double quantity,
    required double unitCost,
    required String ref,
    required int docId,
    required String date,
  }) async {
    if (quantity <= 0) return;
    final currentQty = await _db.getHubStock(hubId, productId, txn);
    if (currentQty + 0.0001 < quantity) {
      throw OperationException(
        'لا يمكن الإلغاء: الكمية اتصرفت من المخزن. المتاح ${Fmt0.q(currentQty)}',
      );
    }
    await _db.upsertHubStock(txn, hubId, productId, currentQty - quantity);
    final wacRow = await _db.getProductWac(productId, txn);
    final prevQty = (wacRow?['total_quantity'] as num?)?.toDouble() ?? 0.0;
    final prevVal = (wacRow?['total_value'] as num?)?.toDouble() ?? 0.0;
    final newQty = prevQty - quantity < 0 ? 0.0 : prevQty - quantity;
    final newVal = prevVal - quantity * unitCost;
    final newWac = newQty > 0 ? (newVal < 0 ? 0.0 : newVal) / newQty : 0.0;
    await _db.updateProductWac(txn, productId, newWac, newQty, newVal < 0 ? 0.0 : newVal);
    await txn.insert('inventory_movements', {
      'movement_ref': ref,
      'movement_type': 'reversal_out',
      'product_id': productId,
      'source_hub_id': hubId,
      'dest_hub_id': null,
      'quantity': quantity,
      'wac_at_movement': unitCost,
      'value_moved': quantity * unitCost,
      'related_doc_id': docId,
      'related_doc_type': 'reversal',
      'posted_date': date,
      'posted_by': null,
      'node_id': 'A',
      'sync_status': 'local',
      'created_at': _now(),
    });
  }

  /// A purchase invoice: the goods leave the hub again at the cost they came
  /// in at, and the supplier balance drops by the whole invoice.
  Future<void> reversePurchase(
    int id, {
    String? reason,
    int? reversedBy,
    String? reversedByName,
  }) async {
    final rows = await _db.query('SELECT * FROM purchase_documents WHERE id = ?', [id]);
    if (rows.isEmpty) throw const OperationException('فاتورة الشراء غير موجودة');
    final doc = rows.first;
    if (_str(doc['cancelled_at']).isNotEmpty || _str(doc['status']) == 'cancelled') {
      throw const OperationException('فاتورة الشراء ملغاة بالفعل');
    }
    final hubId = (doc['hub_id'] as int?) ?? AppConfig.mainWarehouseId;
    final number = _str(doc['document_number']);
    final total = (doc['total_amount'] as num?)?.toDouble() ?? 0.0;
    final date = _str(doc['purchase_date']);
    final lines = await _db.query(
      'SELECT * FROM purchase_lines WHERE purchase_id = ?',
      [id],
    );
    await _checkOpen(date);

    await _db.runInTransaction((txn) async {
      for (final l in lines) {
        await _takeStockBack(
          txn,
          hubId: hubId,
          productId: l['product_id'] as int,
          quantity: (l['quantity'] as num?)?.toDouble() ?? 0.0,
          unitCost: (l['effective_unit_cost'] as num?)?.toDouble() ??
              (l['unit_cost'] as num?)?.toDouble() ??
              0.0,
          ref: _ref('RVP'),
          docId: id,
          date: date,
        );
      }
      await txn.update(
        'purchase_documents',
        {
          'status': 'cancelled',
          'cancelled_at': _now(),
          'cancelled_by': reversedBy,
        },
        where: 'id = ?',
        whereArgs: [id],
      );
    });

    await _recordReversal(
      docType: 'purchase',
      docId: id,
      docRef: number,
      reason: reason,
      amount: total,
      reversedBy: reversedBy,
      reversedByName: reversedByName,
    );
    _changed();
  }

  Future<void> reverseSupplierPayment(
    int id, {
    String? reason,
    int? reversedBy,
    String? reversedByName,
  }) async {
    final rows = await _db.query('SELECT * FROM supplier_payments WHERE id = ?', [id]);
    if (rows.isEmpty) throw const OperationException('السداد غير موجود');
    final row = rows.first;
    if (_str(row['cancelled_at']).isNotEmpty) {
      throw const OperationException('السداد ملغى بالفعل');
    }
    await _checkOpen(_str(row['payment_date']));
    await _cancelRow('supplier_payments', id, reversedBy);
    await _recordReversal(
      docType: 'supplier_payment',
      docId: id,
      docRef: _str(row['payment_ref']),
      reason: reason,
      amount: (row['amount'] as num?)?.toDouble() ?? 0.0,
      reversedBy: reversedBy,
      reversedByName: reversedByName,
    );
    _changed();
  }

  /// A customer collection: the money goes back out and the invoices it settled
  /// are reopened, newest first, until the amount is used up.
  Future<void> reverseCollection(
    int id, {
    String? reason,
    int? reversedBy,
    String? reversedByName,
  }) async {
    final rows = await _db.query('SELECT * FROM payments WHERE id = ?', [id]);
    if (rows.isEmpty) throw const OperationException('التحصيل غير موجود');
    final row = rows.first;
    if (_str(row['cancelled_at']).isNotEmpty) {
      throw const OperationException('التحصيل ملغى بالفعل');
    }
    final amount = (row['amount'] as num?)?.toDouble() ?? 0.0;
    final customerId = row['customer_id'] as int?;
    await _checkOpen(_str(row['date'] ?? row['created_at']));

    await _db.runInTransaction((txn) async {
      if (customerId != null) {
        await txn.rawUpdate(
          'UPDATE customers SET paid_amount = COALESCE(paid_amount, 0) - ? WHERE id = ?',
          [amount, customerId],
        );
        var left = amount;
        final paid = await txn.query(
          'invoices',
          where: "customer_id = ? AND paid_amount > 0 AND COALESCE(status, '') != 'cancelled'",
          whereArgs: [customerId],
          orderBy: 'date DESC, id DESC',
        );
        for (final inv in paid) {
          if (left <= 0) break;
          final invPaid = (inv['paid_amount'] as num?)?.toDouble() ?? 0.0;
          final take = left >= invPaid ? invPaid : left;
          left -= take;
          final newPaid = invPaid - take;
          final total = (inv['amount'] as num?)?.toDouble() ?? 0.0;
          final newRem = total - newPaid;
          await txn.update(
            'invoices',
            {
              'paid_amount': newPaid,
              'remaining_amount': newRem < 0 ? 0.0 : newRem,
              'status': newRem <= 0.0001 ? 'paid' : (newPaid > 0 ? 'partial' : 'unpaid'),
            },
            where: 'id = ?',
            whereArgs: [inv['id']],
          );
        }
      }
      await txn.update(
        'payments',
        {'cancelled_at': _now(), 'cancelled_by': reversedBy},
        where: 'id = ?',
        whereArgs: [id],
      );
    });

    await _recordReversal(
      docType: 'collection',
      docId: id,
      docRef: _str(row['payment_number']),
      reason: reason,
      amount: amount,
      reversedBy: reversedBy,
      reversedByName: reversedByName,
    );
    _changed();
  }

  /// A customer return: the goods go back out of the hub, the customer's
  /// balance goes back up, and any cash refund is cancelled with it.
  Future<void> reverseSaleReturn(
    int id, {
    String? reason,
    int? reversedBy,
    String? reversedByName,
  }) async {
    final rows = await _db.query('SELECT * FROM sale_returns WHERE id = ?', [id]);
    if (rows.isEmpty) throw const OperationException('المرتجع غير موجود');
    final ret = rows.first;
    if (_str(ret['cancelled_at']).isNotEmpty) {
      throw const OperationException('المرتجع ملغى بالفعل');
    }
    final total = (ret['total_amount'] as num?)?.toDouble() ?? 0.0;
    final refundCash = (ret['refund_cash'] as int?) == 1;
    final customerId = ret['customer_id'] as int?;
    final hubId = (ret['hub_id'] as int?) ?? AppConfig.mainWarehouseId;
    final date = _str(ret['return_date']);
    final lines = await _db.query(
      'SELECT * FROM sale_return_lines WHERE return_id = ?',
      [id],
    );
    await _checkOpen(date);

    await _db.runInTransaction((txn) async {
      for (final l in lines) {
        await _takeStockBack(
          txn,
          hubId: hubId,
          productId: l['product_id'] as int,
          quantity: (l['quantity'] as num?)?.toDouble() ?? 0.0,
          unitCost: (l['wac_at_return'] as num?)?.toDouble() ?? 0.0,
          ref: _ref('RVR'),
          docId: id,
          date: date,
        );
      }
      if (customerId != null) {
        await txn.rawUpdate(
          'UPDATE customers SET tomato_amount = COALESCE(tomato_amount, 0) + ?, '
          'paid_amount = COALESCE(paid_amount, 0) + ? WHERE id = ?',
          [total, refundCash ? total : 0.0, customerId],
        );
      }
      await txn.update(
        'sale_returns',
        {'cancelled_at': _now(), 'cancelled_by': reversedBy},
        where: 'id = ?',
        whereArgs: [id],
      );
      await txn.rawUpdate(
        "UPDATE treasury_transactions SET cancelled_at = ?, cancelled_by = ? "
        "WHERE related_type = 'sale_return' AND related_id = ? "
        "AND COALESCE(cancelled_at, '') = ''",
        [_now(), reversedBy, id],
      );
    });

    await _recordReversal(
      docType: 'sale_return',
      docId: id,
      docRef: _str(ret['return_number']),
      reason: reason,
      amount: total,
      reversedBy: reversedBy,
      reversedByName: reversedByName,
    );
    _changed();
  }

  Future<void> reverseExpense(
    int id, {
    String? reason,
    int? reversedBy,
    String? reversedByName,
  }) async {
    final rows = await _db.query('SELECT * FROM expenses WHERE id = ?', [id]);
    if (rows.isEmpty) throw const OperationException('المصروف غير موجود');
    final row = rows.first;
    if (_str(row['cancelled_at']).isNotEmpty) {
      throw const OperationException('المصروف ملغى بالفعل');
    }
    await _checkOpen(_str(row['date']));
    await _cancelRow('expenses', id, reversedBy);
    await _recordReversal(
      docType: 'expense',
      docId: id,
      docRef: _str(row['category']),
      reason: reason,
      amount: (row['amount'] as num?)?.toDouble() ?? 0.0,
      reversedBy: reversedBy,
      reversedByName: reversedByName,
    );
    _changed();
  }

  Future<void> reverseTreasuryEntry(
    int id, {
    String? reason,
    int? reversedBy,
    String? reversedByName,
  }) async {
    final rows = await _db.query('SELECT * FROM treasury_transactions WHERE id = ?', [id]);
    if (rows.isEmpty) throw const OperationException('العملية غير موجودة');
    final row = rows.first;
    if (_str(row['cancelled_at']).isNotEmpty) {
      throw const OperationException('العملية ملغاة بالفعل');
    }
    await _checkOpen(_str(row['date']));
    await _cancelRow('treasury_transactions', id, reversedBy);
    await _recordReversal(
      docType: 'treasury',
      docId: id,
      docRef: _str(row['transaction_ref']),
      reason: reason,
      amount: (row['amount'] as num?)?.toDouble() ?? 0.0,
      reversedBy: reversedBy,
      reversedByName: reversedByName,
    );
    _changed();
  }

  Future<void> reverseTransfer(
    int id, {
    String? reason,
    int? reversedBy,
    String? reversedByName,
  }) async {
    final rows = await _db.query('SELECT * FROM cash_transfers WHERE id = ?', [id]);
    if (rows.isEmpty) throw const OperationException('التحويل غير موجود');
    final row = rows.first;
    if (_str(row['cancelled_at']).isNotEmpty) {
      throw const OperationException('التحويل ملغى بالفعل');
    }
    await _checkOpen(_str(row['date']));
    await _cancelRow('cash_transfers', id, reversedBy);
    await _recordReversal(
      docType: 'transfer',
      docId: id,
      docRef: _str(row['notes']),
      reason: reason,
      amount: (row['amount'] as num?)?.toDouble() ?? 0.0,
      reversedBy: reversedBy,
      reversedByName: reversedByName,
    );
    _changed();
  }
}
