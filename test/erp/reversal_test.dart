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
    await ops.addCustomer(name: 'عميل');
  });

  tearDown(() => db.closeDatabase());

  Future<int> stockedProduct() async {
    final supplierId = await ops.addSupplier(name: 'أجياد');
    await ops.addPurchase(
      supplierId: supplierId,
      productId: potatoes,
      quantity: 100,
      unitCost: 300,
      paid: 0,
      date: day,
    );
    return supplierId;
  }

  group('cancelling a sale invoice', () {
    test('puts the stock back and clears the customer balance', () async {
      await stockedProduct();
      final customerId = (await ops.customers()).first.id;
      final invoiceId = await ops.addSale(
        customerId: customerId,
        productId: potatoes,
        quantity: 10,
        unitPrice: 400,
        paid: 1000,
        date: day,
      );
      expect(await db.getHubStock(AppConfig.mainWarehouseId, potatoes), 90);

      await ops.reverseInvoice(invoiceId,
          reason: 'فاتورة بالغلط', reversedBy: 7, reversedByName: 'ممدوح');

      expect(await db.getHubStock(AppConfig.mainWarehouseId, potatoes), 100);
      final customer = (await ops.customers()).first;
      expect(customer.balance, 0);
      expect(await ops.sales(), isEmpty);
      expect(
        (await ops.ledger()).where((l) => l.kind == 'sale'),
        isEmpty,
      );
    });

    test('records who cancelled it and why', () async {
      await stockedProduct();
      final customerId = (await ops.customers()).first.id;
      final invoiceId = await ops.addSale(
        customerId: customerId,
        productId: potatoes,
        quantity: 5,
        unitPrice: 400,
        paid: 0,
        date: day,
      );

      await ops.reverseInvoice(invoiceId,
          reason: 'كمية غلط', reversedBy: 7, reversedByName: 'ممدوح');

      final rows = await ops.reversals();
      expect(rows, hasLength(1));
      expect(rows.first['doc_type'], 'invoice');
      expect(rows.first['doc_id'], invoiceId);
      expect(rows.first['reason'], 'كمية غلط');
      expect(rows.first['reversed_by_name'], 'ممدوح');
    });

    test('cancelling twice is refused', () async {
      await stockedProduct();
      final customerId = (await ops.customers()).first.id;
      final invoiceId = await ops.addSale(
        customerId: customerId,
        productId: potatoes,
        quantity: 5,
        unitPrice: 400,
        paid: 0,
        date: day,
      );
      await ops.reverseInvoice(invoiceId);
      expect(
        () => ops.reverseInvoice(invoiceId),
        throwsA(isA<OperationException>()),
      );
    });
  });

  group('cancelling a purchase', () {
    test('takes the stock back out and drops the supplier balance', () async {
      final supplierId = await stockedProduct();
      final purchase = (await ops.purchases()).first;
      expect((await ops.suppliers()).first.balance, 30000);

      await ops.reversePurchase(purchase.id);

      expect(await db.getHubStock(AppConfig.mainWarehouseId, potatoes), 0);
      expect((await ops.suppliers()).first.balance, 0);
      expect(await ops.purchases(), isEmpty);
      expect(supplierId, isPositive);
    });

    test('refuses when the goods were already sold', () async {
      await stockedProduct();
      final customerId = (await ops.customers()).first.id;
      await ops.addSale(
        customerId: customerId,
        productId: potatoes,
        quantity: 100,
        unitPrice: 400,
        paid: 0,
        date: day,
      );
      final purchase = (await ops.purchases()).first;
      expect(
        () => ops.reversePurchase(purchase.id),
        throwsA(isA<OperationException>()),
      );
    });
  });

  group('cancelling the other operations', () {
    test('an expense disappears from the ledger', () async {
      final id = await ops.addExpense(
        amount: 500,
        category: 'نقل',
        description: 'نقل',
        date: day,
      );
      expect((await ops.ledger()).where((l) => l.kind == 'expense'), hasLength(1));
      await ops.reverseExpense(id, reversedByName: 'ممدوح');
      expect((await ops.ledger()).where((l) => l.kind == 'expense'), isEmpty);
      expect(await ops.expenses(), isEmpty);
    });

    test('a collection reopens the invoice it settled', () async {
      await stockedProduct();
      final customerId = (await ops.customers()).first.id;
      final invoiceId = await ops.addSale(
        customerId: customerId,
        productId: potatoes,
        quantity: 10,
        unitPrice: 400,
        paid: 0,
        date: day,
      );
      final paymentId = await ops.collectFromCustomer(
        customerId: customerId,
        amount: 4000,
        date: day,
      );
      expect((await ops.sales()).first.remaining, 0);

      await ops.reverseCollection(paymentId);

      expect((await ops.sales()).first.remaining, 4000);
      expect((await ops.customers()).first.balance, 4000);
      expect((await ops.ledger()).where((l) => l.kind == 'collection'), isEmpty);
      expect(invoiceId, isPositive);
    });

    test('the ledger rows carry the id of their document', () async {
      await ops.addExpense(
        amount: 100,
        category: 'بند',
        description: 'بند',
        date: day,
      );
      final row = (await ops.ledger()).first;
      expect(row.docId, isPositive);
      expect(row.kindLabel, 'مصروف');
    });
  });
}
