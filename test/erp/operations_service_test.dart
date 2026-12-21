import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:crates_management_system/core/config/app_config.dart';
import 'package:crates_management_system/core/database/database_service.dart';
import 'package:crates_management_system/core/services/inventory_service.dart';
import 'package:crates_management_system/core/services/opening_stock_import.dart';
import 'package:crates_management_system/core/services/operations_models.dart';
import 'package:crates_management_system/core/services/operations_service.dart';
import 'package:crates_management_system/core/services/reporting_service.dart';
import 'package:crates_management_system/core/services/treasury_service.dart';
import 'package:crates_management_system/core/services/wac_service.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  late DatabaseService db;
  late OperationsService ops;

  // Seeded by the schema: product 1 = كراتين بطاطس, customer 1, hub 1.
  const potatoes = 1;
  const day = '2026-11-20';

  setUp(() async {
    db = DatabaseService();
    await db.initForTesting();
    // The schema no longer seeds a customer; these tests use customer 1.
    await OperationsService(
      db,
      InventoryService(db, WacService(db)),
      TreasuryService(db),
      ReportingService(db),
    ).addCustomer(name: 'عميل افتتاحي');
    final wac = WacService(db);
    ops = OperationsService(
      db,
      InventoryService(db, wac),
      TreasuryService(db),
      ReportingService(db),
    );
  });

  tearDown(() => db.closeDatabase());

  test('purchase raises stock in the main warehouse and the supplier balance', () async {
    final supplierId = await ops.addSupplier(name: 'أجياد');
    await ops.addPurchase(
      supplierId: supplierId,
      productId: potatoes,
      quantity: 100,
      unitCost: 300,
      paid: 10000,
      date: day,
    );

    expect(await db.getHubStock(AppConfig.mainWarehouseId, potatoes), 100);
    final stock = await ops.stock();
    final row = stock.firstWhere((s) => s.productId == potatoes);
    expect(row.quantity, 100);
    expect(row.wac, 300);

    final supplier = (await ops.suppliers()).single;
    expect(supplier.totalPurchases, 30000);
    expect(supplier.balance, 20000); // we owe the rest

    expect(await ops.cashBalance(), -10000);
  });

  test('a supplier with a negative balance owes us money', () async {
    final supplierId = await ops.addSupplier(name: 'الطازج');
    await ops.addPurchase(
      supplierId: supplierId,
      productId: potatoes,
      quantity: 10,
      unitCost: 100,
      paid: 0,
      date: day,
    );
    await ops.paySupplier(supplierId: supplierId, amount: 1500, date: day);

    final s = (await ops.suppliers()).single;
    expect(s.balance, -500);
    expect(s.owesUs, isTrue);
    final page = await ops.purchasesPage();
    expect(page.owedBySuppliers, 500);
    expect(page.owedToSuppliers, 0);
  });

  test('sale lowers stock, adds credit to the customer and cash to the treasury', () async {
    final supplierId = await ops.addSupplier(name: 'أجياد');
    await ops.addPurchase(
      supplierId: supplierId,
      productId: potatoes,
      quantity: 50,
      unitCost: 200,
      paid: 10000,
      date: day,
    );
    final customerId = await ops.addCustomer(name: 'مطعم النور');

    await ops.addSale(
      customerId: customerId,
      productId: potatoes,
      quantity: 10,
      unitPrice: 250,
      paid: 1000,
      date: day,
    );

    expect(await db.getHubStock(AppConfig.mainWarehouseId, potatoes), 40);

    final card = await ops.customerCard(customerId);
    expect(card.customer.balance, 1500);
    expect(card.creditSales.single.remaining, 1500);

    // -10000 purchase + 1000 cash with the sale
    expect(await ops.cashBalance(), -9000);

    // Collection settles the credit and is counted once in the treasury.
    await ops.collectFromCustomer(customerId: customerId, amount: 1500, date: day);
    final after = await ops.customerCard(customerId);
    expect(after.customer.balance, 0);
    expect(after.creditSales, isEmpty);
    expect(await ops.cashBalance(), -7500);

    final kinds = (await ops.ledger()).map((l) => l.kind).toSet();
    expect(kinds, containsAll(['purchase', 'sale', 'collection']));
  });

  test('net profit = sales - cost of goods - expenses', () async {
    final supplierId = await ops.addSupplier(name: 'أجياد');
    await ops.addPurchase(
      supplierId: supplierId,
      productId: potatoes,
      quantity: 20,
      unitCost: 100,
      paid: 2000,
      date: day,
    );
    await ops.addSale(
      customerId: 1,
      productId: potatoes,
      quantity: 10,
      unitPrice: 150,
      paid: 1500,
      date: day,
    );
    await ops.addExpense(amount: 200, category: 'وقود', description: '', date: day);

    final page = await ops.expensesPage();
    expect(page.revenue, 1500);
    expect(page.cogs, 1000);
    expect(page.totalExpenses, 200);
    expect(page.netProfit, 300);
    expect(page.cashBalance, -2000 + 1500 - 200);
  });

  test('cash accounts: custody holders count inside the treasury total', () async {
    await ops.addTreasuryEntry(deposit: true, amount: 5000, date: day, notes: 'رصيد افتتاحي');
    final ahmed = await ops.addCashAccount(name: 'أحمد');
    final wallet = await ops.addCashAccount(name: 'المحفظة', kind: 'wallet');

    // Custody = transfer from الخزنة to أحمد: the total does not change.
    await ops.transferCash(fromAccountId: 1, toAccountId: ahmed, amount: 1000, date: day);
    expect(await ops.cashBalance(), 5000);

    // أحمد pays an expense from his custody; a customer pays into the wallet.
    await ops.addExpense(amount: 300, category: 'وقود', description: '', date: day, accountId: ahmed);
    await ops.collectFromCustomer(customerId: 1, amount: 200, date: day, accountId: wallet);

    final accounts = {for (final a in await ops.cashAccounts()) a.name: a.balance};
    expect(accounts['الخزنة'], 4000);
    expect(accounts['أحمد'], 700);
    expect(accounts['المحفظة'], 200);
    expect(await ops.cashBalance(), 4900);

    expect(
      () => ops.transferCash(fromAccountId: ahmed, toAccountId: ahmed, amount: 1, date: day),
      throwsA(isA<OperationException>()),
    );
    expect(() => ops.addCashAccount(name: 'أحمد'), throwsA(isA<OperationException>()));
  });

  test('daily treasury sheet: running balance and a closing line per day', () async {
    await ops.addTreasuryEntry(deposit: true, amount: 1000, date: day);
    await ops.addExpense(amount: 100, category: 'أخرى', description: '', date: day);
    await ops.addExpense(amount: 50, category: 'أخرى', description: '', date: '2026-11-21');
    final ahmed = await ops.addCashAccount(name: 'أحمد');
    await ops.transferCash(fromAccountId: 1, toAccountId: ahmed, amount: 200, date: '2026-11-21');

    final lines = buildTreasuryLines(await ops.ledger());
    // all accounts: transfers are hidden (they do not change the total)
    expect(lines.map((l) => l.isClosing).toList(), [false, false, true, false, true]);
    expect(lines[1].balance, 900);
    expect(lines[2].inAmount, 1000);
    expect(lines[2].outAmount, 100);
    expect(lines[2].balance, 900);
    expect(lines.last.balance, 850);

    final box = buildTreasuryLines(await ops.ledger(), accountId: 1);
    expect(box.last.balance, 650);
    final his = buildTreasuryLines(await ops.ledger(), accountId: ahmed);
    expect(his.first.inAmount, 200);
    expect(his.last.balance, 200);
  });

  test('opening stock, color and size', () async {
    final red = await ops.addProduct(name: 'تيشيرت', unit: 'قطعة', color: 'أحمر', size: 'XL');
    expect(
      () => ops.addProduct(name: 'تيشيرت', unit: 'قطعة', color: 'أحمر', size: 'XL'),
      throwsA(isA<OperationException>()),
    );
    await ops.addOpeningStock(productId: red, quantity: 10, unitCost: 50);

    final n = await ops.importOpeningStock(const [
      OpeningStockLine(name: 'تيشيرت', color: 'أحمر', size: 'XL', quantity: 5, unitCost: 80),
      OpeningStockLine(name: 'تيشيرت', color: 'أزرق', size: 'L', quantity: 4, unitCost: 60),
    ]);
    expect(n, 2);

    final stock = await ops.stock();
    final r = stock.firstWhere((s) => s.productId == red);
    expect(r.quantity, 15);
    expect(r.wac, closeTo(60, 0.001)); // (10×50 + 5×80) / 15
    expect(r.label, 'تيشيرت - أحمر - XL');
    final blue = stock.firstWhere((s) => s.color == 'أزرق');
    expect(blue.quantity, 4);
    expect(await ops.cashBalance(), 0); // opening stock moves no cash

    expect((await ops.productOptions()).map((o) => o.name), contains('تيشيرت - أزرق - L'));
  });

  test('cards: credit vs collected and net supplier debt', () async {
    final c = await ops.addCustomer(name: 'محل', openingDebt: 1000);
    await ops.collectFromCustomer(customerId: c, amount: 400, date: day);
    final sales = await ops.salesPage();
    expect(sales.creditVsCollected, 600);

    final a = await ops.addSupplier(name: 'أ', openingBalance: 500);
    final b = await ops.addSupplier(name: 'ب');
    await ops.paySupplier(supplierId: b, amount: 200, date: day);
    final page = await ops.purchasesPage();
    expect(page.netSupplierDebt, 300);
    expect(a, isNot(b));
  });

  test('rules: no date before 19/11/2026, no sale beyond stock', () async {
    expect(
      () => ops.addExpense(amount: 10, category: 'أخرى', description: '', date: '2026-11-18'),
      throwsA(isA<OperationException>()),
    );
    expect(
      () => ops.addSale(
        customerId: 1,
        productId: potatoes,
        quantity: 1,
        unitPrice: 10,
        paid: 0,
        date: day,
      ),
      throwsA(isA<OperationException>()),
    );
    expect(await ops.sales(), isEmpty);
  });

  test('returns, reconciliations and sync tables no longer exist', () async {
    final rows = await db.query(
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name IN "
      "('returns', 'stock_reconciliations', 'sync_outbox', 'sync_inbox')",
    );
    expect(rows, isEmpty);
  });

  test('moveAllStockToMainWarehouse gathers every stock line in hub 1', () async {
    final now = DateTime.now().toIso8601String();
    await db.insert('hubs', {'id': 2, 'name': 'سيارة', 'hub_type': 'vehicle', 'is_active': 1, 'created_at': now});
    await db.insert('hub_stock', {'hub_id': 1, 'product_id': potatoes, 'quantity': 5.0, 'updated_at': now});
    await db.insert('hub_stock', {'hub_id': 2, 'product_id': potatoes, 'quantity': 7.0, 'updated_at': now});

    await db.runInTransaction((txn) => db.moveAllStockToMainWarehouse(txn));

    expect(await db.getHubStock(1, potatoes), 12);
    expect(await db.getHubStock(2, potatoes), 0);
  });

  test('statements: running balance matches the customer and supplier balances', () async {
    final supplierId = await ops.addSupplier(name: 'أجياد', openingBalance: 500);
    await ops.addPurchase(
      supplierId: supplierId,
      productId: potatoes,
      quantity: 10,
      unitCost: 100,
      paid: 300,
      date: day,
    );
    await ops.paySupplier(supplierId: supplierId, amount: 1500, date: '2026-11-21');

    final ss = await ops.supplierStatement(supplierId);
    expect(ss.lines.first.balance, 500);
    expect(ss.balance, (await ops.suppliers()).single.balance);
    expect(ss.balance, -300); // supplier owes us

    final customerId = await ops.addCustomer(name: 'مطعم', openingDebt: 100);
    await ops.addSale(
      customerId: customerId,
      productId: potatoes,
      quantity: 2,
      unitPrice: 200,
      paid: 150,
      date: day,
    );
    await ops.collectFromCustomer(customerId: customerId, amount: 50, date: '2026-11-22');

    final cs = await ops.customerStatement(customerId);
    expect(cs.balance, 300); // 100 + 400 - 150 - 50
    expect(cs.balance, (await ops.customerCard(customerId)).customer.balance);

    final invoices = await ops.invoices();
    expect(invoices.where((i) => i.isSale).length, 1);
    expect(invoices.where((i) => !i.isSale).length, 1);
  });
}
