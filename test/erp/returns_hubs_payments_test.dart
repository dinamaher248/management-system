import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:crates_management_system/core/config/app_config.dart';
import 'package:crates_management_system/core/database/database_service.dart';
import 'package:crates_management_system/core/services/inventory_service.dart';
import 'package:crates_management_system/core/services/operations_service.dart';
import 'package:crates_management_system/core/services/reporting_service.dart';
import 'package:crates_management_system/core/services/treasury_service.dart';
import 'package:crates_management_system/core/services/wac_service.dart';

/// مرتجع من عميل، المخازن المتعددة والتحويل بينها، وطريقة الدفع على الفاتورة.
void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  late DatabaseService db;
  late OperationsService ops;

  const potatoes = 1;
  const day = '2026-11-20';

  setUp(() async {
    db = DatabaseService();
    await db.initForTesting();
    ops = OperationsService(
      db,
      InventoryService(db, WacService(db)),
      TreasuryService(db),
      ReportingService(db),
    );
  });

  tearDown(() => db.closeDatabase());

  /// 50 cartons at cost 200 in hub 1, and a customer.
  Future<int> seed() async {
    final supplierId = await ops.addSupplier(name: 'أجياد');
    await ops.addPurchase(
      supplierId: supplierId,
      productId: potatoes,
      quantity: 50,
      unitCost: 200,
      paid: 10000,
      date: day,
    );
    return ops.addCustomer(name: 'مطعم النور');
  }

  test('a return against an invoice puts stock back and lowers the balance', () async {
    final customerId = await seed();
    final invoiceId = await ops.addSale(
      customerId: customerId,
      productId: potatoes,
      quantity: 10,
      unitPrice: 250,
      paid: 0,
      date: day,
    );

    await ops.addSaleReturn(
      customerId: customerId,
      productId: potatoes,
      quantity: 4,
      unitPrice: 250,
      refundCash: false,
      date: day,
      invoiceId: invoiceId,
    );

    // 50 bought - 10 sold + 4 back
    expect(await db.getHubStock(AppConfig.mainWarehouseId, potatoes), 44);

    final sale = (await ops.sales()).single;
    expect(sale.returnedQuantity, 4);
    expect(sale.returnedAmount, 1000);
    expect(sale.hasReturns, isTrue);

    final card = await ops.customerCard(customerId);
    expect(card.customer.balance, 1500); // 2500 - 1000

    final statement = await ops.customerStatement(customerId);
    expect(
      statement.lines.any((l) => l.description.contains('مرتجع مبيعات')),
      isTrue,
    );
    expect(statement.balance, card.customer.balance);

    final page = await ops.salesPage();
    expect(page.returns.single.invoiceNumber, sale.number);
    expect(page.totalReturns, 1000);
  });

  test('the return may not pass what is still out on the invoice', () async {
    final customerId = await seed();
    final invoiceId = await ops.addSale(
      customerId: customerId,
      productId: potatoes,
      quantity: 5,
      unitPrice: 250,
      paid: 0,
      date: day,
    );

    await ops.addSaleReturn(
      customerId: customerId,
      productId: potatoes,
      quantity: 5,
      unitPrice: 250,
      refundCash: false,
      date: day,
      invoiceId: invoiceId,
    );

    expect(
      () => ops.addSaleReturn(
        customerId: customerId,
        productId: potatoes,
        quantity: 1,
        unitPrice: 250,
        refundCash: false,
        date: day,
        invoiceId: invoiceId,
      ),
      throwsA(isA<OperationException>()),
    );
  });

  test('a cash refund leaves the treasury and the credit untouched', () async {
    final customerId = await seed();
    final invoiceId = await ops.addSale(
      customerId: customerId,
      productId: potatoes,
      quantity: 4,
      unitPrice: 250,
      paid: 1000,
      date: day,
    );
    final before = await ops.cashBalance();

    await ops.addSaleReturn(
      customerId: customerId,
      productId: potatoes,
      quantity: 1,
      unitPrice: 250,
      refundCash: true,
      date: day,
      invoiceId: invoiceId,
    );

    expect(await ops.cashBalance(), before - 250);
    final card = await ops.customerCard(customerId);
    expect(card.customer.balance, 0); // 1000 - 1000, the refund is cash
    expect(await db.getHubStock(AppConfig.mainWarehouseId, potatoes), 47);
  });

  test('a return without an invoice still works and names its hub', () async {
    final customerId = await seed();
    await ops.addSaleReturn(
      customerId: customerId,
      productId: potatoes,
      quantity: 2,
      unitPrice: 240,
      refundCash: false,
      date: day,
    );
    final row = (await ops.saleReturns()).single;
    expect(row.invoiceNumber, '');
    expect(row.hubName, 'المخزن الرئيسي');
    expect((await ops.customerCard(customerId)).customer.balance, -480);
  });

  test('a transfer moves stock between hubs and keeps the company total', () async {
    await seed();
    final cairo = await ops.addHub(name: 'مخزن القاهرة');
    await ops.addHub(name: 'مخزن الجيزة');

    await ops.transferStock(
      sourceHubId: AppConfig.mainWarehouseId,
      destHubId: cairo,
      productId: potatoes,
      quantity: 20,
      date: day,
    );

    expect(await db.getHubStock(AppConfig.mainWarehouseId, potatoes), 30);
    expect(await db.getHubStock(cairo, potatoes), 20);

    final all = await ops.stockPage();
    expect(all.selectedHubId, isNull);
    expect(all.items.firstWhere((r) => r.productId == potatoes).quantity, 50);

    final onlyCairo = await ops.stockPage(hubId: cairo);
    expect(onlyCairo.items.firstWhere((r) => r.productId == potatoes).quantity, 20);
    expect(onlyCairo.hubs.length, 3);

    final moves = await ops.stockTransfers();
    expect(moves.single.sourceName, 'المخزن الرئيسي');
    expect(moves.single.destName, 'مخزن القاهرة');
    expect(moves.single.quantity, 20);
  });

  test('a transfer cannot pass the stock of the source hub', () async {
    await seed();
    final cairo = await ops.addHub(name: 'مخزن القاهرة');
    expect(
      () => ops.transferStock(
        sourceHubId: cairo,
        destHubId: AppConfig.mainWarehouseId,
        productId: potatoes,
        quantity: 1,
        date: day,
      ),
      throwsA(isA<OperationException>()),
    );
  });

  test('the sale carries its hub and payment method, and prints them', () async {
    final customerId = await seed();
    final giza = await ops.addHub(name: 'مخزن الجيزة');
    await ops.transferStock(
      sourceHubId: AppConfig.mainWarehouseId,
      destHubId: giza,
      productId: potatoes,
      quantity: 10,
      date: day,
    );

    final invoiceId = await ops.addSale(
      customerId: customerId,
      productId: potatoes,
      quantity: 3,
      unitPrice: 300,
      paid: 900,
      date: day,
      hubId: giza,
      paymentMethod: 'تحويل',
    );

    expect(await db.getHubStock(giza, potatoes), 7);
    expect(await db.getHubStock(AppConfig.mainWarehouseId, potatoes), 40);

    final sale = (await ops.sales()).singleWhere((s) => s.id == invoiceId);
    expect(sale.hubId, giza);
    expect(sale.paymentMethodLabel, 'تحويل');
    expect(sale.remaining, 0);

    final invoice = (await ops.invoices()).firstWhere((i) => i.isSale);
    expect(invoice.paymentMethod, 'تحويل');

    // A credit sale keeps the old behaviour: nothing paid, all of it آجل.
    await ops.addSale(
      customerId: customerId,
      productId: potatoes,
      quantity: 1,
      unitPrice: 300,
      paid: 0,
      date: day,
      paymentMethod: 'آجل',
    );
    final credit = (await ops.sales()).firstWhere((s) => s.remaining > 0);
    expect(credit.paymentMethodLabel, 'آجل');
    expect(credit.remaining, 300);
  });

  test('the purchase carries its hub and payment method', () async {
    final supplierId = await ops.addSupplier(name: 'الطازج');
    final giza = await ops.addHub(name: 'مخزن الجيزة');
    await ops.addPurchase(
      supplierId: supplierId,
      productId: potatoes,
      quantity: 8,
      unitCost: 100,
      paid: 800,
      date: day,
      hubId: giza,
      paymentMethod: 'كاش',
    );

    expect(await db.getHubStock(giza, potatoes), 8);
    final row = (await ops.purchases()).single;
    expect(row.paymentMethodLabel, 'كاش');
  });

  test('an unknown payment method is refused', () async {
    final customerId = await seed();
    expect(
      () => ops.addSale(
        customerId: customerId,
        productId: potatoes,
        quantity: 1,
        unitPrice: 100,
        paid: 0,
        date: day,
        paymentMethod: 'شيك',
      ),
      throwsA(isA<OperationException>()),
    );
  });
}
