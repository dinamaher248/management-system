import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:crates_management_system/core/database/database_service.dart';
import 'package:crates_management_system/core/services/inventory_service.dart';
import 'package:crates_management_system/core/services/operations_models.dart';
import 'package:crates_management_system/core/services/operations_service.dart';
import 'package:crates_management_system/core/services/reporting_service.dart';
import 'package:crates_management_system/core/services/treasury_service.dart';
import 'package:crates_management_system/core/services/wac_service.dart';

CustomerRow _customer({
  String name = 'شركة النور',
  String phone = '01000000000',
  double opening = 0,
  double sales = 0,
  double paid = 0,
  String lastActivity = '',
}) =>
    CustomerRow(
      id: 1,
      name: name,
      phone: phone,
      openingDebt: opening,
      totalSales: sales,
      totalPaid: paid,
      lastActivity: lastActivity,
    );

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('the customer page filter', () {
    test('no filter keeps everyone', () {
      expect(customerMatchesFilter(_customer()), isTrue);
    });

    test('searches the name and the phone', () {
      final c = _customer(name: 'شركة النور', phone: '01234567890');
      expect(customerMatchesFilter(c, query: 'النور'), isTrue);
      expect(customerMatchesFilter(c, query: '3456'), isTrue);
      expect(customerMatchesFilter(c, query: 'الظلام'), isFalse);
    });

    test('filters by the state of the credit', () {
      final owes = _customer(sales: 500);
      final clear = _customer(sales: 500, paid: 500);
      final credit = _customer(paid: 200);
      expect(customerMatchesFilter(owes, creditState: 1), isTrue);
      expect(customerMatchesFilter(clear, creditState: 1), isFalse);
      expect(customerMatchesFilter(clear, creditState: 2), isTrue);
      expect(customerMatchesFilter(credit, creditState: 3), isTrue);
      expect(customerMatchesFilter(owes, creditState: 3), isFalse);
    });

    test('a date range uses the last invoice or collection', () {
      final c = _customer(lastActivity: '2026-11-20');
      expect(
        customerMatchesFilter(c, from: '2026-11-01', to: '2026-11-30'),
        isTrue,
      );
      expect(
        customerMatchesFilter(c, from: '2026-12-01', to: '2026-12-31'),
        isFalse,
      );
      final never = _customer();
      expect(customerMatchesFilter(never, from: '2026-11-01'), isFalse);
    });
  });

  group('the customer rows carry their last activity', () {
    late DatabaseService db;
    late OperationsService ops;
    const potatoes = 1;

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

    test('a collection moves the last activity forward', () async {
      await ops.addCustomer(name: 'شركة النور');
      final supplierId = await ops.addSupplier(name: 'أجياد');
      await ops.addPurchase(
        supplierId: supplierId,
        productId: potatoes,
        quantity: 100,
        unitCost: 300,
        paid: 0,
        date: '2026-11-20',
      );
      final customerId = (await ops.customers()).first.id;
      await ops.addSale(
        customerId: customerId,
        productId: potatoes,
        quantity: 10,
        unitPrice: 400,
        paid: 0,
        date: '2026-11-20',
      );
      expect((await ops.customers()).first.lastActivity, '2026-11-20');

      await ops.collectFromCustomer(
        customerId: customerId,
        amount: 1000,
        date: '2026-12-05',
      );

      final after = (await ops.customers()).first;
      expect(after.lastActivity, '2026-12-05');
      expect(
        customerMatchesFilter(after, from: '2026-12-01', to: '2026-12-31'),
        isTrue,
      );
      expect(
        customerMatchesFilter(after, from: '2026-11-01', to: '2026-11-30'),
        isFalse,
      );
    });
  });
}
