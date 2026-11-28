// Read models for the five pages. Plain immutable values built from SQL rows.

double _d(Object? v) => (v as num?)?.toDouble() ?? 0.0;
String _s(Object? v) => v?.toString() ?? '';

class OptionItem {
  const OptionItem(this.id, this.name);
  final int id;
  final String name;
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
  });

  factory PurchaseRow.fromMap(Map<String, Object?> m) => PurchaseRow(
        id: m['id'] as int,
        number: _s(m['document_number']),
        date: _s(m['purchase_date']),
        supplierName: _s(m['supplier_name']),
        items: _s(m['items']),
        total: _d(m['total_amount']),
        paid: _d(m['paid_amount']),
      );

  final int id;
  final String number;
  final String date;
  final String supplierName;
  final String items;
  final double total;
  final double paid;
  double get remaining => total - paid;
}

class PurchasesPageData {
  const PurchasesPageData({
    required this.purchases,
    required this.suppliers,
    required this.products,
  });
  final List<PurchaseRow> purchases;
  final List<SupplierRow> suppliers;
  final List<OptionItem> products;

  double get totalPurchases => purchases.fold(0, (s, p) => s + p.total);

  /// What we still owe suppliers (only positive balances).
  double get owedToSuppliers =>
      suppliers.fold(0, (s, x) => x.balance > 0 ? s + x.balance : s);

  /// What suppliers owe us (negative balances, shown positive).
  double get owedBySuppliers =>
      suppliers.fold(0, (s, x) => x.balance < 0 ? s - x.balance : s);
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

  bool get isCash => remaining <= 0.0001;
}

class CustomerRow {
  const CustomerRow({
    required this.id,
    required this.name,
    required this.phone,
    required this.openingDebt,
    required this.totalSales,
    required this.totalPaid,
  });

  factory CustomerRow.fromMap(Map<String, Object?> m) => CustomerRow(
        id: m['id'] as int,
        name: _s(m['name']),
        phone: _s(m['phone']),
        openingDebt: _d(m['opening_tomato_debt']),
        totalSales: _d(m['tomato_amount']),
        totalPaid: _d(m['paid_amount']),
      );

  final int id;
  final String name;
  final String phone;
  final double openingDebt;
  final double totalSales;
  final double totalPaid;

  /// Credit (آجل) still owed by the customer.
  double get balance => openingDebt + totalSales - totalPaid;
}

class SalesPageData {
  const SalesPageData({
    required this.sales,
    required this.customers,
    required this.products,
  });
  final List<SaleRow> sales;
  final List<CustomerRow> customers;
  final List<StockRow> products;

  double get totalSales => sales.fold(0, (s, x) => s + x.amount);
  double get totalCollected => sales.fold(0, (s, x) => s + x.paid);
  double get totalCredit => sales.fold(0, (s, x) => s + x.remaining);
}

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
  });

  factory StockRow.fromMap(Map<String, Object?> m) => StockRow(
        productId: m['id'] as int,
        name: _s(m['name']),
        unit: _s(m['unit']),
        quantity: _d(m['quantity']),
        wac: _d(m['current_wac']),
        minAlert: _d(m['min_stock_alert']),
      );

  final int productId;
  final String name;
  final String unit;
  final double quantity;
  final double wac;
  final double minAlert;

  double get value => quantity * wac;
  bool get isLow => minAlert > 0 && quantity <= minAlert;
}

class StockPageData {
  const StockPageData(this.items);
  final List<StockRow> items;
  double get totalValue => items.fold(0, (s, x) => s + x.value);
  int get lowCount => items.where((x) => x.isLow).length;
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
class LedgerRow {
  const LedgerRow({
    required this.kind,
    required this.date,
    required this.ref,
    required this.party,
    required this.total,
    required this.cash,
  });

  factory LedgerRow.fromMap(Map<String, Object?> m) => LedgerRow(
        kind: _s(m['kind']),
        date: _s(m['date']),
        ref: _s(m['ref']),
        party: _s(m['party']),
        total: _d(m['total']),
        cash: _d(m['cash']),
      );

  final String kind;
  final String date;
  final String ref;
  final String party;

  /// Full value of the operation.
  final double total;

  /// Effect on the cash box: positive in, negative out, 0 for pure credit.
  final double cash;

  String get kindLabel => switch (kind) {
        'purchase' => 'شراء',
        'supplier_payment' => 'سداد مورد',
        'sale' => 'بيع',
        'collection' => 'تحصيل عميل',
        'expense' => 'مصروف',
        'capital_deposit' => 'إيداع',
        'withdrawal' => 'سحب',
        'driver_advance' => 'عهدة',
        'driver_settlement' => 'تسوية عهدة',
        _ => kind,
      };
}

class CustodyRow {
  const CustodyRow({
    required this.id,
    required this.holder,
    required this.amount,
    required this.date,
    required this.notes,
  });

  final int id;
  final String holder;
  final double amount;
  final String date;
  final String notes;
}

class ExpensesPageData {
  const ExpensesPageData({
    required this.expenses,
    required this.ledger,
    required this.custodies,
    required this.cashBalance,
    required this.revenue,
    required this.cogs,
    required this.totalExpenses,
  });

  final List<ExpenseRow> expenses;
  final List<LedgerRow> ledger;
  final List<CustodyRow> custodies;
  final double cashBalance;
  final double revenue;
  final double cogs;
  final double totalExpenses;

  double get grossProfit => revenue - cogs;
  double get netProfit => grossProfit - totalExpenses;
  double get openCustody => custodies.fold(0, (s, c) => s + c.amount);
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
      );

  final bool isSale;
  final int id;
  final String number;
  final String date;
  final String party;
  final String items;
  final double total;
  final double paid;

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
  });

  final List<InvoiceRow> invoices;
  final List<CustomerRow> customers;
  final List<SupplierRow> suppliers;
}
