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
  });

  tearDown(() => db.closeDatabase());

  Future<int> supplierOwed() async {
    final id = await ops.addSupplier(name: 'أجياد');
    await ops.addPurchase(
      supplierId: id,
      productId: potatoes,
      quantity: 100,
      unitCost: 300,
      paid: 0,
      date: day,
    );
    return id;
  }

  group('supplier reconciliation', () {
    test('when we owe him the settlement is a payment', () async {
      final id = await supplierOwed();
      await ops.addTreasuryEntry(deposit: true, amount: 50000, date: day);
      expect((await ops.suppliers()).first.balance, 30000);

      await ops.settleSupplier(
        supplierId: id,
        amount: 30000,
        date: day,
        notes: 'تسوية',
      );

      expect((await ops.suppliers()).first.balance, 0);
      final payments =
          (await ops.ledger()).where((l) => l.kind == 'supplier_payment');
      expect(payments, hasLength(1));
      expect(payments.first.cash, -30000);
      expect(await ops.cashBalance(), 20000);
    });

    test('when he owes us the settlement is recorded as a purchase', () async {
      final id = await supplierOwed();
      await ops.addTreasuryEntry(deposit: true, amount: 50000, date: day);
      // Overpay, so the supplier ends up owing us 5000.
      await ops.paySupplier(supplierId: id, amount: 35000, date: day);
      expect((await ops.suppliers()).first.balance, -5000);
      final stockBefore = await db.getHubStock(AppConfig.mainWarehouseId, potatoes);

      await ops.settleSupplier(
        supplierId: id,
        amount: 5000,
        date: day,
        notes: 'بضاعة عن رصيد',
      );

      expect((await ops.suppliers()).first.balance, 0);
      // No product was picked: the balance settled without moving stock.
      expect(
        await db.getHubStock(AppConfig.mainWarehouseId, potatoes),
        stockBefore,
      );
      final purchases = (await ops.ledger()).where((l) => l.kind == 'purchase');
      expect(purchases, hasLength(2));
      expect(purchases.first.cash, 0);
    });

    test('a settlement purchase can bring the goods in', () async {
      final id = await supplierOwed();
      await ops.addTreasuryEntry(deposit: true, amount: 50000, date: day);
      await ops.paySupplier(supplierId: id, amount: 35000, date: day);
      final stockBefore = await db.getHubStock(AppConfig.mainWarehouseId, potatoes);

      await ops.settleSupplier(
        supplierId: id,
        amount: 5000,
        date: day,
        productId: potatoes,
        quantity: 10,
      );

      expect((await ops.suppliers()).first.balance, 0);
      expect(
        await db.getHubStock(AppConfig.mainWarehouseId, potatoes),
        stockBefore + 10,
      );
      final row = (await ops.stock()).firstWhere((r) => r.productId == potatoes);
      expect(row.wac, greaterThan(0));
    });

    test('a zero amount is refused', () async {
      final id = await supplierOwed();
      expect(
        () => ops.settleSupplier(supplierId: id, amount: 0, date: day),
        throwsA(isA<OperationException>()),
      );
    });

    test('a supplier with nothing between us needs no settlement', () async {
      final id = await ops.addSupplier(name: 'مورد جديد');
      expect(
        () => ops.settleSupplier(supplierId: id, amount: 1000, date: day),
        throwsA(isA<OperationException>()),
      );
    });
  });
}
