import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:crates_management_system/core/database/database_service.dart';
import 'package:crates_management_system/core/services/inventory_service.dart';
import 'package:crates_management_system/core/services/wac_service.dart';
import 'package:crates_management_system/features/purchases/data/datasources/purchases_local_datasource.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('ERP V17 — WAC & Inventory Specifications (Scenarios A–H)', () {
    late DatabaseService dbService;
    late WacService wacService;
    late InventoryService inventoryService;
    late PurchasesLocalDataSource purchasesDs;

    setUp(() async {
      dbService = DatabaseService();
      await dbService.initForTesting();
      wacService = WacService(dbService);
      inventoryService = InventoryService(dbService, wacService);
      purchasesDs = PurchasesLocalDataSource(dbService, wacService, inventoryService);
    });

    tearDown(() async {
      await dbService.closeDatabase();
    });

    test('Scenario A & B: Aggregate transfer without batch selection & WAC calculation', () async {
      // Setup: 3 purchases of Potato cartons (productId=1) to Central Warehouse (hubId=1)
      // Purchase 1: 100 @ 10
      await purchasesDs.createAndPost(
        header: {
          'document_number': 'PO-001',
          'hub_id': 1,
          'purchase_date': '2026-01-01',
          'transport_cost': 0.0,
        },
        lines: [
          {'product_id': 1, 'quantity': 100.0, 'unit_cost': 10.0},
        ],
      );

      // Purchase 2: 150 @ 12
      await purchasesDs.createAndPost(
        header: {
          'document_number': 'PO-002',
          'hub_id': 1,
          'purchase_date': '2026-01-02',
          'transport_cost': 0.0,
        },
        lines: [
          {'product_id': 1, 'quantity': 150.0, 'unit_cost': 12.0},
        ],
      );

      // Purchase 3: 50 @ 14
      await purchasesDs.createAndPost(
        header: {
          'document_number': 'PO-003',
          'hub_id': 1,
          'purchase_date': '2026-01-03',
          'transport_cost': 0.0,
        },
        lines: [
          {'product_id': 1, 'quantity': 50.0, 'unit_cost': 14.0},
        ],
      );

      // Verify central warehouse stock is aggregate 300
      final initialHub1Stock = await dbService.getHubStock(1, 1);
      expect(initialHub1Stock, 300.0);

      // Scenario B verification:
      // Total value = 100*10 + 150*12 + 50*14 = 1000 + 1800 + 700 = 3500
      // WAC = 3500 / 300 = 11.666667
      final wacRow = await dbService.getProductWac(1);
      expect(wacRow, isNotNull);
      final currentWac = (wacRow!['current_wac'] as num).toDouble();
      expect(currentWac, closeTo(3500 / 300, 0.0001));
      expect((wacRow['total_quantity'] as num).toDouble(), 300.0);
      expect((wacRow['total_value'] as num).toDouble(), closeTo(3500.0, 0.01));

      // Scenario A: Create vehicle hub (hubId=2) and transfer 120 cartons
      await dbService.insert('hubs', {
        'id': 2,
        'name': 'سيارة 1',
        'hub_type': 'vehicle',
        'is_active': 1,
        'created_at': DateTime.now().toIso8601String(),
      });

      // Transfer 120 cartons from central warehouse (1) to vehicle (2) without batch selection
      final transferResult = await inventoryService.postTransfer(
        sourceHubId: 1,
        destHubId: 2,
        productId: 1,
        quantity: 120.0,
        transferDate: '2026-01-04',
        createdBy: 1,
        notes: 'Transfer to vehicle 1',
      );

      expect(transferResult.transferRef, isNotEmpty);
      expect(transferResult.wacAtTransfer, closeTo(11.666667, 0.0001));
      expect(transferResult.valueMoved, closeTo(120 * (3500 / 300), 0.01));

      // Verify stock balances
      final hub1StockAfter = await dbService.getHubStock(1, 1);
      final hub2StockAfter = await dbService.getHubStock(2, 1);
      expect(hub1StockAfter, 180.0);
      expect(hub2StockAfter, 120.0);

      // Verify stock_transfers record exists
      final transfers = await dbService.query(
        'SELECT * FROM stock_transfers WHERE transfer_ref = ?',
        [transferResult.transferRef],
      );
      expect(transfers.length, 1);
      expect(transfers.first['status'], 'completed');
      expect((transfers.first['quantity'] as num).toDouble(), 120.0);
    });

    test('Scenario C: Internal transfer preserves company total quantity and carrying value', () async {
      // Setup purchase of 300 units total value 3500
      await purchasesDs.createAndPost(
        header: {'document_number': 'PO-C1', 'hub_id': 1, 'purchase_date': '2026-01-01', 'transport_cost': 0.0},
        lines: [{'product_id': 1, 'quantity': 300.0, 'unit_cost': 11.666667}],
      );

      await dbService.insert('hubs', {
        'id': 2,
        'name': 'سيارة 1',
        'hub_type': 'vehicle',
        'is_active': 1,
        'created_at': DateTime.now().toIso8601String(),
      });

      // Transfer 120 units
      await inventoryService.postTransfer(
        sourceHubId: 1,
        destHubId: 2,
        productId: 1,
        quantity: 120.0,
        transferDate: '2026-01-02',
        createdBy: 1,
      );

      // Company-wide check
      final hub1Qty = await dbService.getHubStock(1, 1);
      final hub2Qty = await dbService.getHubStock(2, 1);
      final totalQty = hub1Qty + hub2Qty;
      expect(totalQty, 300.0);

      final wacRow = await dbService.getProductWac(1);
      final wac = (wacRow!['current_wac'] as num).toDouble();
      final totalCarryingValue = totalQty * wac;
      expect(totalCarryingValue, closeTo(3500.0, 0.05));

      // Verify no sale_lines created and no revenue movements
      final saleLines = await dbService.query('SELECT * FROM sale_lines');
      expect(saleLines, isEmpty);

      final movements = await dbService.query(
        "SELECT * FROM inventory_movements WHERE movement_type = 'sale_out'",
      );
      expect(movements, isEmpty);
    });

    test('Scenario D: Sale uses applicable average cost snapshot at time of posting', () async {
      // 1. Initial purchase: 100 @ 10 -> WAC = 10.0
      await purchasesDs.createAndPost(
        header: {'document_number': 'PO-D1', 'hub_id': 1, 'purchase_date': '2026-01-01', 'transport_cost': 0.0},
        lines: [{'product_id': 1, 'quantity': 100.0, 'unit_cost': 10.0}],
      );

      await dbService.insert('hubs', {
        'id': 2,
        'name': 'سيارة 1',
        'hub_type': 'vehicle',
        'is_active': 1,
        'created_at': DateTime.now().toIso8601String(),
      });

      // Transfer 50 to vehicle
      await inventoryService.postTransfer(
        sourceHubId: 1,
        destHubId: 2,
        productId: 1,
        quantity: 50.0,
        transferDate: '2026-01-02',
        createdBy: 1,
      );

      // Insert dummy invoice
      await dbService.insert('invoices', {
        'id': 101,
        'invoice_number': 'INV-001',
        'date': '2026-01-03',
        'transaction_type': 'sale',
        'quantity': 20,
        'previous_balance': 0,
        'current_balance': 0,
        'amount': 300.0,
        'created_at': '2026-01-03',
      });

      // 2. Post sale of 20 units at 15.0 each from vehicle
      final saleSnapshot = await inventoryService.postSale(
        hubId: 2,
        productId: 1,
        quantity: 20.0,
        salePrice: 15.0,
        saleDate: '2026-01-03',
        invoiceId: 101,
        postedBy: 1,
      );

      expect(saleSnapshot.wacAtSale, 10.0);
      expect(saleSnapshot.totalCost, 200.0); // 20 * 10.0

      // 3. Receive new purchase at much higher price: 100 @ 25.0
      await purchasesDs.createAndPost(
        header: {'document_number': 'PO-D2', 'hub_id': 1, 'purchase_date': '2026-01-04', 'transport_cost': 0.0},
        lines: [{'product_id': 1, 'quantity': 100.0, 'unit_cost': 25.0}],
      );

      // Verify new WAC changed
      final newWacRow = await dbService.getProductWac(1);
      final updatedWac = (newWacRow!['current_wac'] as num).toDouble();
      expect(updatedWac, greaterThan(10.0));

      // 4. Verify historical sale record was NOT rewritten
      final recordedSale = await dbService.query(
        'SELECT wac_at_sale, profit_per_unit FROM sale_lines WHERE invoice_id = 101',
      );
      expect(recordedSale.length, 1);
      expect((recordedSale.first['wac_at_sale'] as num).toDouble(), 10.0);
      expect((recordedSale.first['profit_per_unit'] as num).toDouble(), 5.0); // 15.0 - 10.0
    });

    test('Scenario E: Overdraft rejection / Insufficient stock', () async {
      // Warehouse has 50 units
      await purchasesDs.createAndPost(
        header: {'document_number': 'PO-E1', 'hub_id': 1, 'purchase_date': '2026-01-01', 'transport_cost': 0.0},
        lines: [{'product_id': 1, 'quantity': 50.0, 'unit_cost': 10.0}],
      );

      await dbService.insert('hubs', {
        'id': 2,
        'name': 'سيارة 1',
        'hub_type': 'vehicle',
        'is_active': 1,
        'created_at': DateTime.now().toIso8601String(),
      });

      // Attempt to transfer 999 units (exceeding 50)
      expect(
        () async => await inventoryService.postTransfer(
          sourceHubId: 1,
          destHubId: 2,
          productId: 1,
          quantity: 999.0,
          transferDate: '2026-01-02',
          createdBy: 1,
        ),
        throwsA(isA<InsufficientStockException>()),
      );

      // Verify stock was untouched atomically
      final hub1Stock = await dbService.getHubStock(1, 1);
      final hub2Stock = await dbService.getHubStock(2, 1);
      expect(hub1Stock, 50.0);
      expect(hub2Stock, 0.0);
    });

    test('Scenario F: Sync idempotency prevents duplicate processing', () async {
      // Initial stock
      await purchasesDs.createAndPost(
        header: {'document_number': 'PO-F1', 'hub_id': 1, 'purchase_date': '2026-01-01', 'transport_cost': 0.0},
        lines: [{'product_id': 1, 'quantity': 100.0, 'unit_cost': 10.0}],
      );

      await dbService.insert('hubs', {
        'id': 2,
        'name': 'سيارة 1',
        'hub_type': 'vehicle',
        'is_active': 1,
        'created_at': DateTime.now().toIso8601String(),
      });

      final payload = {
        'transfer_ref': 'TR-SYNC-001',
        'source_hub_id': 1,
        'dest_hub_id': 2,
        'product_id': 1,
        'quantity': 30.0,
        'transfer_date': '2026-01-02',
        'wac_at_transfer': 10.0,
        'value_transferred': 300.0,
      };

      // First processing: should succeed
      await inventoryService.processSyncEvent(
        eventId: 'evt-unique-001',
        eventType: 'stock_transfer',
        sourceNode: 'B',
        payload: payload,
      );

      final hub1StockAfterFirst = await dbService.getHubStock(1, 1);
      final hub2StockAfterFirst = await dbService.getHubStock(2, 1);
      expect(hub1StockAfterFirst, 70.0);
      expect(hub2StockAfterFirst, 30.0);

      // Second processing with exact same event_id: should be safely ignored
      await inventoryService.processSyncEvent(
        eventId: 'evt-unique-001',
        eventType: 'stock_transfer',
        sourceNode: 'B',
        payload: payload,
      );

      // Stock must NOT be deducted again
      final hub1StockAfterSecond = await dbService.getHubStock(1, 1);
      final hub2StockAfterSecond = await dbService.getHubStock(2, 1);
      expect(hub1StockAfterSecond, 70.0);
      expect(hub2StockAfterSecond, 30.0);

      // Inbox must only contain 1 processed row for this event
      final inboxRows = await dbService.query(
        'SELECT * FROM sync_inbox WHERE event_id = ?',
        ['evt-unique-001'],
      );
      expect(inboxRows.length, 1);
    });

    test('Scenario G: Sync conflict handling rejects overdrawing sync event', () async {
      // Hub 1 has only 10 units
      await purchasesDs.createAndPost(
        header: {'document_number': 'PO-G1', 'hub_id': 1, 'purchase_date': '2026-01-01', 'transport_cost': 0.0},
        lines: [{'product_id': 1, 'quantity': 10.0, 'unit_cost': 10.0}],
      );

      await dbService.insert('hubs', {
        'id': 2,
        'name': 'سيارة 1',
        'hub_type': 'vehicle',
        'is_active': 1,
        'created_at': DateTime.now().toIso8601String(),
      });

      // Conflicting event requesting 50 units (only 10 available)
      final payload = {
        'transfer_ref': 'TR-CONFLICT-001',
        'source_hub_id': 1,
        'dest_hub_id': 2,
        'product_id': 1,
        'quantity': 50.0,
        'transfer_date': '2026-01-02',
        'wac_at_transfer': 10.0,
        'value_transferred': 500.0,
      };

      // Expect ConflictException
      try {
        await inventoryService.processSyncEvent(
          eventId: 'evt-conflict-001',
          eventType: 'stock_transfer',
          sourceNode: 'B',
          payload: payload,
        );
      } catch (e) {
        expect(e, isA<ConflictException>());
      }

      // Verify balances were not corrupted or taken negative
      final hub1Stock = await dbService.getHubStock(1, 1);
      final hub2Stock = await dbService.getHubStock(2, 1);
      expect(hub1Stock, 10.0);
      expect(hub2Stock, 0.0);
    });

    test('Scenario H: Vehicle-to-vehicle transfer atomic update and movement audit', () async {
      // 1. Initial stock at warehouse
      await purchasesDs.createAndPost(
        header: {'document_number': 'PO-H1', 'hub_id': 1, 'purchase_date': '2026-01-01', 'transport_cost': 0.0},
        lines: [{'product_id': 1, 'quantity': 100.0, 'unit_cost': 10.0}],
      );

      // Create Vehicle A (id=2) and Vehicle B (id=3)
      await dbService.insert('hubs', {
        'id': 2,
        'name': 'سيارة أ',
        'hub_type': 'vehicle',
        'is_active': 1,
        'created_at': DateTime.now().toIso8601String(),
      });
      await dbService.insert('hubs', {
        'id': 3,
        'name': 'سيارة ب',
        'hub_type': 'vehicle',
        'is_active': 1,
        'created_at': DateTime.now().toIso8601String(),
      });

      // Transfer 70 units from Warehouse to Vehicle A
      await inventoryService.postTransfer(
        sourceHubId: 1,
        destHubId: 2,
        productId: 1,
        quantity: 70.0,
        transferDate: '2026-01-02',
        createdBy: 1,
      );

      expect(await dbService.getHubStock(2, 1), 70.0);
      expect(await dbService.getHubStock(3, 1), 0.0);

      // 2. Transfer 30 units directly from Vehicle A (hub 2) to Vehicle B (hub 3)
      final v2vResult = await inventoryService.postTransfer(
        sourceHubId: 2,
        destHubId: 3,
        productId: 1,
        quantity: 30.0,
        transferDate: '2026-01-03',
        createdBy: 1,
        notes: 'Inter-vehicle transfer',
      );

      // 3. Verify balances
      final vAStock = await dbService.getHubStock(2, 1);
      final vBStock = await dbService.getHubStock(3, 1);
      final warehouseStock = await dbService.getHubStock(1, 1);

      expect(vAStock, 40.0); // 70 - 30
      expect(vBStock, 30.0); // 0 + 30
      expect(warehouseStock, 30.0); // 100 - 70

      // Total company stock remains 100
      expect(vAStock + vBStock + warehouseStock, 100.0);

      // 4. Verify exactly 2 inventory movement rows generated for this transfer (out and in)
      final movements = await dbService.query(
        "SELECT * FROM inventory_movements WHERE related_doc_id = ? AND related_doc_type = 'transfer' ORDER BY id ASC",
        [v2vResult.transferId],
      );
      expect(movements.length, 2);

      final outMove = movements.firstWhere((m) => m['movement_type'] == 'transfer_out');
      final inMove = movements.firstWhere((m) => m['movement_type'] == 'transfer_in');

      expect(outMove['source_hub_id'], 2);
      expect(outMove['dest_hub_id'], 3);
      expect((outMove['quantity'] as num).toDouble(), 30.0);

      expect(inMove['source_hub_id'], 2);
      expect(inMove['dest_hub_id'], 3);
      expect((inMove['quantity'] as num).toDouble(), 30.0);
    });
  });
}
