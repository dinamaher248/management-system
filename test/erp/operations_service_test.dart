import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:crates_management_system/core/config/app_config.dart';
import 'package:crates_management_system/core/database/database_service.dart';
import 'package:crates_management_system/core/services/inventory_service.dart';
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

  test('custody stays inside the treasury; the unreturned part becomes an expense', () async {
    await ops.addTreasuryEntry(deposit: true, amount: 5000, date: day);
    final id = await ops.giveCustody(holder: 'أحمد', amount: 1000, date: day);
    expect(await ops.cashBalance(), 4000);
    expect((await ops.openCustodies()).single.amount, 1000);

    await ops.settleCustody(custodyId: id, returned: 700, date: day);
    expect(await ops.cashBalance(), 4700);
    expect(await ops.openCustodies(), isEmpty);
    expect((await ops.expenses()).single.amount, 300);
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
