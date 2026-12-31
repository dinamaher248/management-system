import 'dart:convert';

// Read models for the five pages. Plain immutable values built from SQL rows.

double _d(Object? v) => (v as num?)?.toDouble() ?? 0.0;
String _s(Object? v) => v?.toString() ?? '';

/// True when an ISO date (yyyy-mm-dd...) falls inside a filter range.
/// A null bound is open: only the bounds the user set are applied.
bool inIsoRange(String date, {String? from, String? to}) {
  final day = date.length >= 10 ? date.substring(0, 10) : date;
  if (from != null && day.compareTo(from) < 0) return false;
  if (to != null && day.compareTo(to) > 0) return false;
  return true;
}

/// Sales filter on payment state: 1 = paid (nothing left), 2 = credit (still
/// owed), null = every sale. Used by the filter bar on the sales page.
bool matchesPayStatus(double remaining, int? status) => switch (status) {
      1 => remaining <= 0.0001,
      2 => remaining > 0.0001,
      _ => true,
    };

class OptionItem {
  const OptionItem(this.id, this.name);
  final int id;
  final String name;
}

/// Product name with its color and size, e.g. "تيشيرت - أحمر - XL".
String productLabel(String name, [String color = '', String size = '']) =>
    [name, color, size].where((x) => x.trim().isNotEmpty).join(' - ');

/// A cash account: الخزنة، a person holding custody, or a wallet.
class CashAccountRow {
  const CashAccountRow({
    required this.id,
    required this.name,
    required this.kind,
    required this.balance,
  });

  factory CashAccountRow.fromMap(Map<String, Object?> m) => CashAccountRow(
        id: m['id'] as int,
        name: _s(m['name']),
        kind: _s(m['kind']),
        balance: _d(m['balance']),
      );

  final int id;
  final String name;

  /// box | person | wallet
  final String kind;
  final double balance;

  String get kindLabel => switch (kind) {
        'box' => 'خزنة',
        'wallet' => 'محفظة',
        _ => 'عهدة شخص',
      };

  OptionItem get option => OptionItem(id, name);
}

// ── Purchases & suppliers ─────────────────────────────────────────

class SupplierRow {
  const SupplierRow({
    required this.id,
    required this.name,
    required this.phone,
    required this.openingBalance,
    required this.totalPurchases,
    required this.totalPaid,
  });

  factory SupplierRow.fromMap(Map<String, Object?> m) => SupplierRow(
        id: m['id'] as int,
        name: _s(m['name']),
        phone: _s(m['phone']),
        openingBalance: _d(m['opening_balance']),
        totalPurchases: _d(m['total_purchases']),
        totalPaid: _d(m['total_paid']),
      );

  final int id;
  final String name;
  final String phone;
  final double openingBalance;
  final double totalPurchases;

  /// Paid with the purchase + every later payment to the supplier.
  final double totalPaid;

  /// Positive: we owe the supplier. Negative: the supplier owes us.
  double get balance => openingBalance + totalPurchases - totalPaid;
  bool get owesUs => balance < 0;
}

class PurchaseRow {
  const PurchaseRow({
    required this.id,
    required this.number,
    required this.date,
    required this.supplierName,
    required this.items,
    required this.total,
    required this.paid,
    this.supplierId,
    this.productIds = const [],
    this.paymentMethod,
  });

  factory PurchaseRow.fromMap(Map<String, Object?> m) => PurchaseRow(
        id: m['id'] as int,
        number: _s(m['document_number']),
        date: _s(m['purchase_date']),
        supplierName: _s(m['supplier_name']),
        items: _s(m['items']),
        total: _d(m['total_amount']),
        paid: _d(m['paid_amount']),
        supplierId: m['supplier_id'] as int?,
        productIds: _ids(m['product_ids']),
        paymentMethod: m['payment_method']?.toString(),
      );

  final int id;
  final String number;
  final String date;
  final String supplierName;
  final String items;
  final double total;
  final double paid;
  final int? supplierId;

  /// The products on the invoice, so the page can filter by item.
  final List<int> productIds;

  /// كاش / تحويل / آجل, when the purchase was recorded with a method.
  final String? paymentMethod;

  double get remaining => total - paid;
  bool get isCash => remaining <= 0.0001;

  String get paymentMethodLabel =>
      (paymentMethod != null && paymentMethod!.trim().isNotEmpty)
          ? paymentMethod!.trim()
          : (isCash ? 'كاش' : 'آجل');
}

/// Parses GROUP_CONCAT of ids ("3,7,7") into a distinct list.
List<int> _ids(Object? v) {
  final text = _s(v).trim();
  if (text.isEmpty) return const [];
  final out = <int>{};
  for (final part in text.split(',')) {
    final id = int.tryParse(part.trim());
    if (id != null) out.add(id);
  }
  return out.toList();
}

class PurchasesPageData {
  const PurchasesPageData({
    required this.purchases,
    required this.suppliers,
    required this.products,
    this.accounts = const [],
    this.hubs = const [],
  });
  final List<PurchaseRow> purchases;
  final List<SupplierRow> suppliers;
  final List<OptionItem> products;
  final List<OptionItem> accounts;
  final List<OptionItem> hubs;

  double get totalPurchases => purchases.fold(0, (s, p) => s + p.total);

  /// What we still owe suppliers (only positive balances).
  double get owedToSuppliers =>
      suppliers.fold(0, (s, x) => x.balance > 0 ? s + x.balance : s);

  /// What suppliers owe us (negative balances, shown positive).
  double get owedBySuppliers =>
      suppliers.fold(0, (s, x) => x.balance < 0 ? s - x.balance : s);

  /// صافي مديونية الموردين: what we owe minus what they owe us.
  double get netSupplierDebt => suppliers.fold(0, (s, x) => s + x.balance);
}

// ── Sales & customers ─────────────────────────────────────────────

class SaleRow {
  const SaleRow({
    required this.id,
    required this.number,
    required this.date,
    required this.customerId,
    required this.customerName,
    required this.productName,
    required this.quantity,
    required this.unitPrice,
    required this.amount,
    required this.paid,
    required this.remaining,
    this.paymentMethod,
    this.repId,
    this.repName = '',
    this.hubId = 1,
    this.productId,
    this.returnedQuantity = 0,
    this.returnedAmount = 0,
  });

  factory SaleRow.fromMap(Map<String, Object?> m) => SaleRow(
        id: m['id'] as int,
        number: _s(m['invoice_number']),
        date: _s(m['date']).length >= 10 ? _s(m['date']).substring(0, 10) : _s(m['date']),
        customerId: m['customer_id'] as int?,
        customerName: _s(m['customer_name']),
        productName: _s(m['product_name']),
        quantity: _d(m['quantity']),
        unitPrice: _d(m['unit_price']),
        amount: _d(m['amount']),
        paid: _d(m['paid_amount']),
        remaining: _d(m['remaining_amount']),
        paymentMethod: m['payment_method']?.toString(),
        repId: m['rep_id'] as int?,
        repName: _s(m['rep_name']),
        hubId: (m['hub_id'] as int?) ?? 1,
        productId: m['product_id'] as int?,
        returnedQuantity: _d(m['returned_quantity']),
        returnedAmount: _d(m['returned_amount']),
      );

  final int id;
  final String number;
  final String date;
  final int? customerId;
  final String customerName;
  final String productName;
  final double quantity;
  final double unitPrice;
  final double amount;
  final double paid;
  final double remaining;
  final String? paymentMethod;

  /// The sales rep (المندوب) the invoice belongs to, when one was picked.
  final int? repId;
  final String repName;

  /// The hub the sale was taken from.
  final int hubId;

  /// The product sold, so a return can point back at this invoice.
  final int? productId;

  /// What was already returned from this invoice (مرتجع من عميل).
  final double returnedQuantity;
  final double returnedAmount;

  bool get hasReturns => returnedQuantity > 0.0001;

  bool get isCash => remaining <= 0.0001;

  String get paymentMethodLabel =>
      (paymentMethod != null && paymentMethod!.trim().isNotEmpty)
          ? paymentMethod!.trim()
          : (isCash ? 'كاش' : 'آجل');
}

class SaleReturnRow {
  const SaleReturnRow({
    required this.id,
    required this.number,
    required this.date,
    required this.customerId,
    required this.customerName,
    required this.hubId,
    required this.hubName,
    required this.productName,
    required this.quantity,
    required this.unitPrice,
    required this.totalAmount,
    required this.refundCash,
    this.invoiceId,
    this.invoiceNumber = '',
  });

  factory SaleReturnRow.fromMap(Map<String, Object?> m) => SaleReturnRow(
        id: m['id'] as int,
        number: _s(m['return_number']),
        date: _s(m['return_date']).length >= 10
            ? _s(m['return_date']).substring(0, 10)
            : _s(m['return_date']),
        customerId: m['customer_id'] as int?,
        customerName: _s(m['customer_name']),
        hubId: (m['hub_id'] as int?) ?? 1,
        hubName: _s(m['hub_name']),
        productName: _s(m['product_name']),
        quantity: _d(m['quantity']),
        unitPrice: _d(m['unit_price']),
        totalAmount: _d(m['total_amount']),
        refundCash: ((m['refund_cash'] as num?)?.toInt() ?? 0) == 1,
        invoiceId: m['invoice_id'] as int?,
        invoiceNumber: _s(m['invoice_number']),
      );

  final int id;
  final String number;
  final String date;
  final int? customerId;
  final String customerName;
  final int hubId;
  final String hubName;
  final String productName;
  final double quantity;
  final double unitPrice;
  final double totalAmount;
  final bool refundCash;

  /// The sale invoice the return came from, when one was picked.
  final int? invoiceId;
  final String invoiceNumber;
}

class CustomerRow {
  const CustomerRow({
    required this.id,
    required this.name,
    required this.phone,
    required this.openingDebt,
    required this.totalSales,
    required this.totalPaid,
    this.lastActivity = '',
  });

  factory CustomerRow.fromMap(Map<String, Object?> m) {
    final invoice = _s(m['last_invoice']);
    final payment = _s(m['last_payment']);
    return CustomerRow(
      id: m['id'] as int,
      name: _s(m['name']),
      phone: _s(m['phone']),
      openingDebt: _d(m['opening_tomato_debt']),
      totalSales: _d(m['tomato_amount']),
      totalPaid: _d(m['paid_amount']),
      lastActivity: invoice.compareTo(payment) >= 0 ? invoice : payment,
    );
  }

  final int id;
  final String name;
  final String phone;
  final double openingDebt;
  final double totalSales;
  final double totalPaid;

  /// Credit (آجل) still owed by the customer.
  double get balance => openingDebt + totalSales - totalPaid;

  /// The date of the last invoice or collection, or '' when there is none.
  final String lastActivity;
}

/// The customer page filter: a name or phone search, the state of the credit,
/// and a date range over the last invoice or collection. Every part is
/// optional, so leaving them all empty shows everyone.
bool customerMatchesFilter(
  CustomerRow c, {
  String query = '',
  int? creditState,
  String? from,
  String? to,
}) {
  final q = query.trim();
  if (q.isNotEmpty) {
    final hit = c.name.toLowerCase().contains(q.toLowerCase()) ||
        c.phone.contains(q);
    if (!hit) return false;
  }
  switch (creditState) {
    case 1:
      if (c.balance <= 0.0001) return false;
    case 2:
      if (c.balance > 0.0001) return false;
    case 3:
      if (c.balance >= -0.0001) return false;
  }
  if (from != null || to != null) {
    if (c.lastActivity.isEmpty) return false;
    if (!inIsoRange(c.lastActivity, from: from, to: to)) return false;
  }
  return true;
}

class SalesPageData {
  const SalesPageData({
    required this.sales,
    required this.customers,
    required this.products,
    this.accounts = const [],
    this.hubs = const [],
    this.returns = const [],
    this.reps = const [],
  });
  final List<SaleRow> sales;
  final List<CustomerRow> customers;
  final List<StockRow> products;
  final List<OptionItem> accounts;
  final List<OptionItem> hubs;
  final List<SaleReturnRow> returns;

  /// تيم: the reps a new invoice can be assigned to.
  final List<OptionItem> reps;

  double get totalReturns => returns.fold(0, (s, r) => s + r.totalAmount);
  double get totalSales => sales.fold<double>(0, (s, x) => s + x.amount) - totalReturns;
  double get totalCollected =>
      sales.fold<double>(0, (s, x) => s + x.paid) -
      returns.where((r) => r.refundCash).fold<double>(0, (s, r) => s + r.totalAmount);
  double get totalCredit => sales.fold(0, (s, x) => s + x.remaining);

  /// الفرق بين الآجل والتحصيل: everything customers still owe, including
  /// their opening balances and after every collection.
  double get creditVsCollected => customersCreditTotal(customers);
}

/// Sum of every customer's remaining credit (opening + sales − paid).
double customersCreditTotal(List<CustomerRow> customers) =>
    customers.fold(0, (s, c) => s + c.balance);

class CollectionRow {
  const CollectionRow({
    required this.id,
    required this.date,
    required this.amount,
    required this.notes,
  });

  factory CollectionRow.fromMap(Map<String, Object?> m) => CollectionRow(
        id: m['id'] as int,
        date: _s(m['date']).length >= 10 ? _s(m['date']).substring(0, 10) : _s(m['date']),
        amount: _d(m['amount']),
        notes: _s(m['notes']),
      );

  final int id;
  final String date;
  final double amount;
  final String notes;
}

class CustomerCardData {
  const CustomerCardData({
    required this.customer,
    required this.sales,
    required this.collections,
  });
  final CustomerRow customer;
  final List<SaleRow> sales;
  final List<CollectionRow> collections;

  /// Sales not fully paid yet: the customer's credit (آجل) details.
  List<SaleRow> get creditSales => sales.where((s) => !s.isCash).toList();
}

// ── Stock ─────────────────────────────────────────────────────────

class StockRow {
  const StockRow({
    required this.productId,
    required this.name,
    required this.unit,
    required this.quantity,
    required this.wac,
    required this.minAlert,
    this.color = '',
    this.size = '',
  });

  factory StockRow.fromMap(Map<String, Object?> m) => StockRow(
        productId: m['id'] as int,
        name: _s(m['name']),
        color: _s(m['color']),
        size: _s(m['size']),
        unit: _s(m['unit']),
        quantity: _d(m['quantity']),
        wac: _d(m['current_wac']),
        minAlert: _d(m['min_stock_alert']),
      );

  final int productId;
  final String name;
  final String color;
  final String size;
  final String unit;
  final double quantity;
  final double wac;
  final double minAlert;

  String get label => productLabel(name, color, size);
  double get value => quantity * wac;
  bool get isLow => minAlert > 0 && quantity <= minAlert;
}

class StockPageData {
  const StockPageData(
    this.items, {
    this.hubs = const [],
    this.selectedHubId,
  });
  final List<StockRow> items;
  final List<OptionItem> hubs;

  /// The hub whose stock is shown; null = every hub together.
  final int? selectedHubId;
  double get totalValue => items.fold(0, (s, x) => s + x.value);
  double get totalQuantity => items.fold(0, (s, x) => s + x.quantity);
  int get lowCount => items.where((x) => x.isLow).length;
}

/// A stock movement between two hubs (تحويل بين المخازن).
class TransferRow {
  const TransferRow({
    required this.id,
    required this.ref,
    required this.date,
    required this.sourceName,
    required this.destName,
    required this.productName,
    required this.quantity,
    required this.value,
    this.notes = '',
  });

  factory TransferRow.fromMap(Map<String, Object?> m) => TransferRow(
        id: m['id'] as int,
        ref: _s(m['transfer_ref']),
        date: _s(m['transfer_date']).length >= 10
            ? _s(m['transfer_date']).substring(0, 10)
            : _s(m['transfer_date']),
        sourceName: _s(m['source_name']),
        destName: _s(m['dest_name']),
        productName: _s(m['product_name']),
        quantity: _d(m['quantity']),
        value: _d(m['value_transferred']),
        notes: _s(m['notes']),
      );

  final int id;
  final String ref;
  final String date;
  final String sourceName;
  final String destName;
  final String productName;
  final double quantity;
  final double value;
  final String notes;
}

// ── Expenses, treasury, profit ────────────────────────────────────

class ExpenseRow {
  const ExpenseRow({
    required this.id,
    required this.date,
    required this.category,
    required this.description,
    required this.amount,
  });

  factory ExpenseRow.fromMap(Map<String, Object?> m) => ExpenseRow(
        id: m['id'] as int,
        date: _s(m['date']).length >= 10 ? _s(m['date']).substring(0, 10) : _s(m['date']),
        category: _s(m['category']),
        description: _s(m['description']),
        amount: _d(m['amount']),
      );

  final int id;
  final String date;
  final String category;
  final String description;
  final double amount;
}

/// One line on the treasury page. Every operation entered on another page
/// (purchase, supplier payment, sale, collection, expense) appears here, plus
/// the treasury's own entries (deposit, withdrawal, custody).
/// The operation types on the operations page, in the order the filter lists
/// them: the five the client named first, then the rest.
const List<String> ledgerKindOrder = [
  'withdrawal',
  'capital_deposit',
  'sale',
  'purchase',
  'transfer_in',
  'transfer_out',
  'supplier_payment',
  'collection',
  'expense',
  'sale_return',
  'driver_advance',
  'driver_settlement',
];

/// The Arabic name of an operation type.
String ledgerKindLabel(String kind) => switch (kind) {
      'purchase' => 'شراء',
      'supplier_payment' => 'سداد مورد',
      'sale' => 'بيع',
      'sale_return' => 'مرتجع مبيعات',
      'collection' => 'تحصيل عميل',
      'expense' => 'مصروف',
      'capital_deposit' => 'إيداع',
      'withdrawal' => 'سحب',
      'driver_advance' => 'عهدة',
      'driver_settlement' => 'تسوية عهدة',
      'transfer_out' => 'تحويل إلى',
      'transfer_in' => 'تحويل من',
      _ => kind,
    };

/// The operation types actually present in [rows], in [ledgerKindOrder] order,
/// so the filter only offers what the data has. Unknown types come last.
List<String> ledgerKindsIn(Iterable<LedgerRow> rows) {
  final present = {for (final r in rows) r.kind};
  final ordered = <String>[
    for (final k in ledgerKindOrder)
      if (present.remove(k)) k,
  ];
  final rest = present.toList()..sort();
  ordered.addAll(rest);
  return ordered;
}

/// The operations page filter: a date range and one type, either or both.
/// A null bound or type means that filter is off.
List<LedgerRow> filterLedgerRows(
  Iterable<LedgerRow> rows, {
  String? from,
  String? to,
  String? kind,
}) =>
    [
      for (final r in rows)
        if (inIsoRange(r.date, from: from, to: to) &&
            (kind == null || r.kind == kind))
          r,
    ];

/// The totals shown above the operations table, over the filtered rows only.
class LedgerTotals {
  const LedgerTotals({
    required this.count,
    required this.cashIn,
    required this.cashOut,
  });

  factory LedgerTotals.of(Iterable<LedgerRow> rows) {
    var count = 0;
    var cashIn = 0.0;
    var cashOut = 0.0;
    for (final r in rows) {
      count++;
      if (r.cash > 0) cashIn += r.cash;
      if (r.cash < 0) cashOut += -r.cash;
    }
    return LedgerTotals(count: count, cashIn: cashIn, cashOut: cashOut);
  }

  final int count;
  final double cashIn;
  final double cashOut;

  double get net => cashIn - cashOut;
}

class LedgerRow {
  const LedgerRow({
    required this.kind,
    this.docId = 0,
    required this.date,
    required this.ref,
    required this.party,
    required this.total,
    required this.cash,
    this.accountId = 1,
    this.accountName = '',
    this.createdAt = '',
  });

  factory LedgerRow.fromMap(Map<String, Object?> m) => LedgerRow(
        kind: _s(m['kind']),
        docId: (m['doc_id'] as num?)?.toInt() ?? 0,
        date: _s(m['date']),
        ref: _s(m['ref']),
        party: _s(m['party']),
        total: _d(m['total']),
        cash: _d(m['cash']),
        accountId: (m['account_id'] as int?) ?? 1,
        accountName: _s(m['account_name']),
        createdAt: _s(m['created_at']),
      );

  final String kind;

  /// The id of the document behind this line, so it can be cancelled.
  final int docId;
  final String date;
  final String ref;
  final String party;

  /// Full value of the operation.
  final double total;

  /// Effect on the cash account: positive in, negative out, 0 for credit.
  final double cash;

  /// The cash account the money went through (الخزنة، شخص، محفظة).
  final int accountId;
  final String accountName;
  final String createdAt;

  String get kindLabel => ledgerKindLabel(kind);
}

/// One line of the daily treasury sheet: a cash movement with the balance
/// after it, or the closing line (تقفيل يوم) at the end of each day.
class TreasuryLine {
  const TreasuryLine({
    required this.date,
    required this.label,
    required this.party,
    required this.accountName,
    required this.inAmount,
    required this.outAmount,
    required this.balance,
    this.isClosing = false,
  });

  final String date;
  final String label;
  final String party;
  final String accountName;

  /// وارد
  final double inAmount;

  /// منصرف
  final double outAmount;

  /// الرصيد after this line.
  final double balance;
  final bool isClosing;
}

/// Builds the daily treasury sheet from the ledger: only lines that moved
/// cash, oldest first, with a running balance and a closing line per day.
/// With [accountId] only that account's lines (and its balance) are shown.
List<TreasuryLine> buildTreasuryLines(List<LedgerRow> ledger, {int? accountId}) {
  final rows = ledger
      .where((r) => r.cash.abs() > 0.0001)
      .where((r) => accountId == null || r.accountId == accountId)
      .where((r) => accountId != null || !r.kind.startsWith('transfer_'))
      .toList()
    ..sort((a, b) {
      final d = a.date.compareTo(b.date);
      return d != 0 ? d : a.createdAt.compareTo(b.createdAt);
    });
  final out = <TreasuryLine>[];
  var balance = 0.0;
  var dayIn = 0.0;
  var dayOut = 0.0;
  for (var i = 0; i < rows.length; i++) {
    final r = rows[i];
    balance += r.cash;
    if (r.cash > 0) {
      dayIn += r.cash;
    } else {
      dayOut -= r.cash;
    }
    out.add(TreasuryLine(
      date: r.date,
      label: r.ref.isEmpty || r.kind == 'expense' ? r.kindLabel : '${r.kindLabel} ${r.ref}',
      party: r.party,
      accountName: r.accountName,
      inAmount: r.cash > 0 ? r.cash : 0,
      outAmount: r.cash < 0 ? -r.cash : 0,
      balance: balance,
    ));
    final lastOfDay = i == rows.length - 1 || rows[i + 1].date != r.date;
    if (lastOfDay) {
      out.add(TreasuryLine(
        date: r.date,
        label: 'تقفيل يوم',
        party: '',
        accountName: '',
        inAmount: dayIn,
        outAmount: dayOut,
        balance: balance,
        isClosing: true,
      ));
      dayIn = 0;
      dayOut = 0;
    }
  }
  return out;
}

class ExpensesPageData {
  const ExpensesPageData({
    required this.expenses,
    required this.ledger,
    required this.accounts,
    required this.cashBalance,
    required this.revenue,
    required this.cogs,
    required this.totalExpenses,
  });

  final List<ExpenseRow> expenses;
  final List<LedgerRow> ledger;
  final List<CashAccountRow> accounts;

  /// Total of every cash account (box + custody holders + wallet).
  final double cashBalance;
  final double revenue;
  final double cogs;
  final double totalExpenses;

  double get grossProfit => revenue - cogs;
  double get netProfit => grossProfit - totalExpenses;

  /// Money held by people and wallets (outside the main box).
  double get outsideBox =>
      accounts.where((a) => a.kind != 'box').fold(0, (s, a) => s + a.balance);
}

// ── Invoices & accounts ───────────────────────────────────────────

/// A sale or purchase invoice on the Invoices & Accounts page.
class InvoiceRow {
  const InvoiceRow({
    required this.isSale,
    required this.id,
    required this.number,
    required this.date,
    required this.party,
    required this.items,
    required this.total,
    required this.paid,
    this.repName = '',
    this.paymentMethod = '',
    this.returnedQuantity = 0,
    this.returnedAmount = 0,
  });

  factory InvoiceRow.sale(SaleRow s) => InvoiceRow(
        isSale: true,
        id: s.id,
        number: s.number,
        date: s.date,
        party: s.customerName,
        items: '${s.productName} × ${_qtyText(s.quantity)} @ ${_qtyText(s.unitPrice)}',
        total: s.amount,
        paid: s.paid,
        repName: s.repName,
        paymentMethod: s.paymentMethodLabel,
        returnedQuantity: s.returnedQuantity,
        returnedAmount: s.returnedAmount,
      );

  factory InvoiceRow.purchase(PurchaseRow p) => InvoiceRow(
        isSale: false,
        id: p.id,
        number: p.number,
        date: p.date,
        party: p.supplierName,
        items: p.items,
        total: p.total,
        paid: p.paid,
        paymentMethod: p.paymentMethodLabel,
      );

  final bool isSale;
  final int id;
  final String number;
  final String date;
  final String party;
  final String items;
  final double total;
  final double paid;

  /// المندوب on a sale invoice; empty for purchases.
  final String repName;

  /// كاش / تحويل / آجل.
  final String paymentMethod;

  /// What was returned from this invoice (sale returns).
  final double returnedQuantity;
  final double returnedAmount;

  bool get hasReturns => returnedQuantity > 0.0001;

  double get remaining => total - paid;
  String get kindLabel => isSale ? 'فاتورة بيع' : 'فاتورة شراء';
}

String _qtyText(double v) =>
    v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);

/// One line of an account statement (كشف حساب) with the running balance.
class StatementLine {
  const StatementLine({
    required this.date,
    required this.description,
    required this.debit,
    required this.credit,
    required this.balance,
  });

  final String date;
  final String description;

  /// Raises the balance (customer: a sale; supplier: a purchase).
  final double debit;

  /// Lowers the balance (customer: a payment; supplier: what we paid).
  final double credit;
  final double balance;
}

class AccountStatement {
  const AccountStatement({
    required this.isCustomer,
    required this.id,
    required this.name,
    required this.lines,
  });

  final bool isCustomer;
  final int id;
  final String name;
  final List<StatementLine> lines;

  double get totalDebit => lines.fold(0, (s, l) => s + l.debit);
  double get totalCredit => lines.fold(0, (s, l) => s + l.credit);
  double get balance => lines.isEmpty ? 0 : lines.last.balance;
}

class AccountsPageData {
  const AccountsPageData({
    required this.invoices,
    required this.customers,
    required this.suppliers,
    this.reps = const [],
  });

  final List<InvoiceRow> invoices;
  final List<CustomerRow> customers;
  final List<SupplierRow> suppliers;

  /// حسابات التيم: each rep with his sales.
  final List<RepRow> reps;

  double get repSalesTotal => reps.fold(0, (s, r) => s + r.totalSales);
}

// ── Sales reps (تيم المناديب) ─────────────────────────────────────

/// A sales rep (مندوب) with his own sales, so the client can settle each one.
class RepRow {
  const RepRow({
    required this.id,
    required this.name,
    required this.phone,
    required this.invoiceCount,
    required this.totalSales,
    required this.totalPaid,
    required this.totalRemaining,
    required this.isActive,
  });

  factory RepRow.fromMap(Map<String, Object?> m) => RepRow(
        id: m['id'] as int,
        name: _s(m['name']),
        phone: _s(m['phone']),
        invoiceCount: (m['invoice_count'] as num?)?.toInt() ?? 0,
        totalSales: _d(m['total_sales']),
        totalPaid: _d(m['total_paid']),
        totalRemaining: _d(m['total_remaining']),
        isActive: ((m['is_active'] as num?)?.toInt() ?? 1) == 1,
      );

  final int id;
  final String name;
  final String phone;

  /// عدد فواتير البيع المسجلة باسمه.
  final int invoiceCount;
  final double totalSales;

  /// What was paid on his invoices.
  final double totalPaid;

  /// الآجل المتبقي على عملائه من فواتيره.
  final double totalRemaining;
  final bool isActive;

  OptionItem get option => OptionItem(id, name);
}


/// A month that was closed (تقفيل شهر): its period 'YYYY-MM', who closed it,
/// and the totals it carried at that moment.
class MonthClose {
  const MonthClose({
    required this.period,
    required this.closedAt,
    this.closedByName = '',
    this.snapshot = const {},
  });

  factory MonthClose.fromMap(Map<String, Object?> m) {
    Map<String, dynamic> snap = const {};
    final raw = m['snapshot']?.toString() ?? '';
    if (raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) snap = Map<String, dynamic>.from(decoded);
      } catch (_) {
        snap = const {};
      }
    }
    return MonthClose(
      period: _s(m['period']),
      closedAt: _s(m['closed_at']),
      closedByName: _s(m['closed_by_name']),
      snapshot: snap,
    );
  }

  final String period;
  final String closedAt;
  final String closedByName;
  final Map<String, dynamic> snapshot;

  int get year => int.tryParse(period.split('-').first) ?? 0;
  int get month => int.tryParse(period.split('-').last) ?? 0;

  static const _names = [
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

  /// 'ديسمبر 2026'
  String get label =>
      '${month >= 1 && month <= 12 ? _names[month] : period} $year';

  /// The first day of the month after this one: where the next period starts.
  String get nextPeriodStart {
    final nextMonth = month == 12 ? 1 : month + 1;
    final nextYear = month == 12 ? year + 1 : year;
    return '$nextYear-${nextMonth.toString().padLeft(2, '0')}-01';
  }
}
