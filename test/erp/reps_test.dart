import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:crates_management_system/core/database/database_service.dart';
import 'package:crates_management_system/core/services/inventory_service.dart';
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
    // Stock for the sales below.
    final supplierId = await ops.addSupplier(name: 'أجياد');
    await ops.addPurchase(
      supplierId: supplierId,
      productId: potatoes,
      quantity: 100,
      unitCost: 200,
      paid: 0,
      date: day,
    );
  });

  Future<int> customer(String name) => ops.addCustomer(name: name);

  test('a sale carries its rep and the rep totals stay separate', () async {
    final ahmed = await ops.addRep(name: 'أحمد', phone: '01000000000');
    final mahmoud = await ops.addRep(name: 'محمود');
    final c1 = await customer('مطعم النور');
    final c2 = await customer('سوبر ماركت الأمانة');

    await ops.addSale(
      customerId: c1,
      productId: potatoes,
      quantity: 10,
      unitPrice: 300,
      paid: 1000,
      date: day,
      repId: ahmed,
    );
    await ops.addSale(
      customerId: c2,
      productId: potatoes,
      quantity: 5,
      unitPrice: 300,
      paid: 1500,
      date: day,
      repId: ahmed,
    );
    await ops.addSale(
      customerId: c1,
      productId: potatoes,
      quantity: 2,
      unitPrice: 300,
      paid: 0,
      date: day,
      repId: mahmoud,
    );

    final reps = {for (final r in await ops.reps()) r.name: r};
    expect(reps['أحمد']!.invoiceCount, 2);
    expect(reps['أحمد']!.totalSales, 4500); // 10x300 + 5x300
    expect(reps['أحمد']!.totalPaid, 2500);
    expect(reps['أحمد']!.totalRemaining, 2000);

    expect(reps['محمود']!.invoiceCount, 1);
    expect(reps['محمود']!.totalSales, 600);
    expect(reps['محمود']!.totalRemaining, 600);

    // The invoice keeps the rep name for the table, the panel and the print.
    final sales = await ops.sales();
    expect(sales.where((s) => s.repName == 'أحمد').length, 2);
    final ahmedSales = await ops.repSales(ahmed);
    expect(ahmedSales.length, 2);
    expect(ahmedSales.fold<double>(0, (s, r) => s + r.amount), 4500);
  });

  test('a sale without a rep leaves every rep total untouched', () async {
    final rep = await ops.addRep(name: 'أحمد');
    final c = await customer('مطعم النور');
    await ops.addSale(
      customerId: c,
      productId: potatoes,
      quantity: 1,
      unitPrice: 300,
      paid: 300,
      date: day,
    );
    final rows = await ops.reps();
    expect(rows.single.id, rep);
    expect(rows.single.invoiceCount, 0);
    expect((await ops.sales()).single.repId, isNull);
  });

  test('reps: no duplicate active name, and an archived rep leaves the pickers',
      () async {
    final id = await ops.addRep(name: 'أحمد');
    expect(() => ops.addRep(name: ' أحمد '), throwsA(isA<OperationException>()));
    expect((await ops.repOptions()).length, 1);

    await ops.updateRep(id, name: 'أحمد سمير', phone: '011');
    expect((await ops.repOptions()).single.name, 'أحمد سمير');

    await ops.archiveRep(id);
    expect(await ops.repOptions(), isEmpty);
    // Still listed in the report, with his history.
    expect((await ops.reps()).single.isActive, isFalse);

    // A sale cannot be assigned to an archived rep.
    final c = await customer('مطعم النور');
    expect(
      () => ops.addSale(
        customerId: c,
        productId: potatoes,
        quantity: 1,
        unitPrice: 300,
        paid: 0,
        date: day,
        repId: id,
      ),
      throwsA(isA<OperationException>()),
    );
  });

  test('the accounts page carries the reps with their sales', () async {
    final rep = await ops.addRep(name: 'أحمد');
    final c = await customer('مطعم النور');
    await ops.addSale(
      customerId: c,
      productId: potatoes,
      quantity: 4,
      unitPrice: 300,
      paid: 0,
      date: day,
      repId: rep,
    );
    final page = await ops.accountsPage();
    expect(page.reps.single.totalSales, 1200);
    expect(page.repSalesTotal, 1200);
    expect(page.invoices.where((i) => i.isSale).single.repName, 'أحمد');
  });

  test('date filters: a null bound is open, both bounds are inclusive', () {
    expect(inIsoRange('2026-11-20'), isTrue);
    expect(inIsoRange('2026-11-20', from: '2026-11-20'), isTrue);
    expect(inIsoRange('2026-11-20', to: '2026-11-20'), isTrue);
    expect(inIsoRange('2026-11-19', from: '2026-11-20'), isFalse);
    expect(inIsoRange('2026-11-21', to: '2026-11-20'), isFalse);
    expect(inIsoRange('2026-11-20T10:00:00', from: '2026-11-20', to: '2026-11-20'), isTrue);
  });

  test('a purchase knows its supplier and items, for the filters', () async {
    final rows = await ops.purchases();
    expect(rows.single.supplierId, isNotNull);
    expect(rows.single.productIds, contains(potatoes));
  });
}
