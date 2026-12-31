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
  const nextDay = '2026-12-02';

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

  Future<void> seedNovember() async {
    final supplierId = await ops.addSupplier(name: 'أجياد');
    await ops.addPurchase(
      supplierId: supplierId,
      productId: potatoes,
      quantity: 100,
      unitCost: 300,
      paid: 0,
      date: day,
    );
    final customerId = (await ops.customers()).first.id;
    await ops.addSale(
      customerId: customerId,
      productId: potatoes,
      quantity: 10,
      unitPrice: 400,
      paid: 1000,
      date: day,
    );
    await ops.addExpense(
      amount: 250,
      category: 'نقل',
      description: 'نقل',
      date: day,
    );
  }

  group('monthly close', () {
    test('records the month with who closed it and its totals', () async {
      await seedNovember();

      final close = await ops.closeMonth(
        period: '2026-11',
        closedBy: 3,
        closedByName: 'ممدوح',
      );

      expect(close.period, '2026-11');
      expect(close.label, 'نوفمبر 2026');
      expect(close.snapshot['sales'], 4000);
      expect(close.snapshot['purchases'], 30000);
      expect(close.snapshot['expenses'], 250);
      expect(close.snapshot['net_cash'], 750);
      final saved = await ops.monthClose('2026-11');
      expect(saved?.closedByName, 'ممدوح');
      expect(await ops.isPeriodClosed(day), isTrue);
    });

    test('a closed month refuses new operations dated inside it', () async {
      await seedNovember();
      await ops.closeMonth(period: '2026-11');

      expect(
        () => ops.addExpense(
          amount: 100,
          category: 'بند',
          description: 'بند',
          date: day,
        ),
        throwsA(isA<OperationException>()),
      );
      final customerId = (await ops.customers()).first.id;
      expect(
        () => ops.addSale(
          customerId: customerId,
          productId: potatoes,
          quantity: 1,
          unitPrice: 400,
          paid: 0,
          date: day,
        ),
        throwsA(isA<OperationException>()),
      );
    });

    test('the month after the close accepts operations again', () async {
      await seedNovember();
      await ops.closeMonth(period: '2026-11');
      final customerId = (await ops.customers()).first.id;

      await ops.addSale(
        customerId: customerId,
        productId: potatoes,
        quantity: 5,
        unitPrice: 400,
        paid: 0,
        date: nextDay,
      );

      expect(await ops.isPeriodClosed(nextDay), isFalse);
      expect((await ops.sales()).first.date, nextDay);
    });

    test('stock, cash and credit carry over untouched', () async {
      await seedNovember();
      final stockBefore = await db.getHubStock(AppConfig.mainWarehouseId, potatoes);
      final cashBefore = await ops.cashBalance();
      final creditBefore = (await ops.customers()).first.balance;

      await ops.closeMonth(period: '2026-11');

      expect(
        await db.getHubStock(AppConfig.mainWarehouseId, potatoes),
        stockBefore,
      );
      expect(await ops.cashBalance(), cashBefore);
      expect((await ops.customers()).first.balance, creditBefore);
      expect(stockBefore, 90);
      expect(creditBefore, 3000);
    });

    test('closing twice, or a month that has not come, is refused', () async {
      await seedNovember();
      await ops.closeMonth(period: '2026-11');
      expect(
        () => ops.closeMonth(period: '2026-11'),
        throwsA(isA<OperationException>()),
      );
      expect(
        () => ops.closeMonth(period: '2099-01'),
        throwsA(isA<OperationException>()),
      );
    });

    test('opening the month again lets it be recorded in', () async {
      await seedNovember();
      await ops.closeMonth(period: '2026-11');
      await ops.reopenMonth('2026-11');

      expect(await ops.isPeriodClosed(day), isFalse);
      await ops.addExpense(
        amount: 100,
        category: 'بند',
        description: 'بند',
        date: day,
      );
      expect(await ops.monthCloses(), isEmpty);
    });

    test('a reversal is refused inside a closed month', () async {
      await seedNovember();
      final sale = (await ops.sales()).first;
      await ops.closeMonth(period: '2026-11');
      expect(
        () => ops.reverseInvoice(sale.id),
        throwsA(isA<OperationException>()),
      );
    });
  });
}
