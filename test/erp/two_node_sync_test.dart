import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:crates_management_system/core/database/database_service.dart';
import 'package:crates_management_system/core/services/inventory_service.dart';
import 'package:crates_management_system/core/services/sync_service.dart';
import 'package:crates_management_system/core/services/wac_service.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('ERP V17 — Two-Node Offline Sync Engine', () {
    late DatabaseService dbServiceA;
    late DatabaseService dbServiceB;
    late WacService wacServiceA;
    late WacService wacServiceB;
    late InventoryService inventoryServiceA;
    late InventoryService inventoryServiceB;
    late SyncService syncServiceA;
    late SyncService syncServiceB;

    setUp(() async {
      // ── Initialize Node A ──
      dbServiceA = DatabaseService();
      await dbServiceA.initForTesting();
      wacServiceA = WacService(dbServiceA);
      inventoryServiceA = InventoryService(dbServiceA, wacServiceA);
      syncServiceA = SyncService(dbServiceA, inventoryServiceA, nodeId: 'A');

      // ── Initialize Node B ──
      dbServiceB = DatabaseService();
      await dbServiceB.initForTesting();
      wacServiceB = WacService(dbServiceB);
      inventoryServiceB = InventoryService(dbServiceB, wacServiceB);
      syncServiceB = SyncService(dbServiceB, inventoryServiceB, nodeId: 'B');

      // ── Seed additional Master Data on both nodes ──
      for (final s in [dbServiceA, dbServiceB]) {
        // Hub 2: Vehicle 1
        await s.insert('hubs', {
          'id': 2,
          'name': 'Vehicle 1',
          'hub_type': 'vehicle',
          'is_active': 1,
          'created_at': '2026-03-01T00:00:00Z',
        });
        // Supplier 1
        await s.insert('suppliers', {
          'id': 1,
          'name': 'Supplier A',
          'is_active': 1,
          'created_at': '2026-03-01T00:00:00Z',
        });
      }
    });

    tearDown(() async {
      await dbServiceA.closeDatabase();
      await dbServiceB.closeDatabase();
    });

    test('Full End-to-End Sync: Node A purchase + transfer replicated to Node B', () async {
      // 1. Node A records a purchase of 300 Potato cartons @ 10 EGP
      await inventoryServiceA.postPurchase(
        purchaseId: 101,
        docNumber: 'PUR-001',
        hubId: 1,
        lines: const [
          PurchaseLineInput(
            productId: 1,
            quantity: 300.0,
            unitCost: 10.0,
            transportCostAllocated: 0.0,
            effectiveUnitCost: 10.0,
          ),
        ],
        purchaseDate: '2026-03-01',
        postedBy: 1,
      );

      // Verify Node A stock
      expect(await dbServiceA.getHubStock(1, 1), 300.0);

      // 2. Node A transfers 120 cartons from Central Warehouse (1) to Vehicle 1 (2)
      await inventoryServiceA.postTransfer(
        sourceHubId: 1,
        destHubId: 2,
        productId: 1,
        quantity: 120.0,
        transferDate: '2026-03-02',
        createdBy: 1,
      );

      // Node A balances: Warehouse has 180, Vehicle has 120
      expect(await dbServiceA.getHubStock(1, 1), 180.0);
      expect(await dbServiceA.getHubStock(2, 1), 120.0);

      // 3. Node A exports pending sync package
      final outboxCountA = await syncServiceA.getPendingOutboxCount();
      expect(outboxCountA, greaterThanOrEqualTo(2)); // Purchase + Transfer

      final pkg = await syncServiceA.exportPendingPackage();
      expect(pkg.sourceNodeId, 'A');
      expect(pkg.eventCount, outboxCountA);

      // Outbox on Node A should now have 0 pending
      expect(await syncServiceA.getPendingOutboxCount(), 0);

      // 4. Node B imports the sync package
      final result = await syncServiceB.importPackage(pkg);
      expect(result.isSuccessful, isTrue);
      expect(result.appliedCount, pkg.eventCount);
      expect(result.skippedDuplicateCount, 0);
      expect(result.quarantinedConflictCount, 0);

      // 5. Verify Node B's stock balances match Node A exactly!
      final stockWarehouseB = await dbServiceB.getHubStock(1, 1);
      final stockVehicleB = await dbServiceB.getHubStock(2, 1);
      expect(stockWarehouseB, 180.0);
      expect(stockVehicleB, 120.0);

      // 6. Verify Node B's WAC matches Node A (10.0 EGP)
      final wacB = await wacServiceB.getProductWac(1);
      expect(wacB.currentWac, 10.0);
    });

    test('Idempotency: Re-importing identical sync package applies 0 changes and causes 0 duplicates', () async {
      // 1. Node A purchase
      await inventoryServiceA.postPurchase(
        purchaseId: 201,
        docNumber: 'PUR-002',
        hubId: 1,
        lines: const [
          PurchaseLineInput(
            productId: 1,
            quantity: 100.0,
            unitCost: 15.0,
            transportCostAllocated: 0.0,
            effectiveUnitCost: 15.0,
          ),
        ],
        purchaseDate: '2026-03-01',
        postedBy: 1,
      );

      final pkg = await syncServiceA.exportPendingPackage();

      // First import on Node B
      final firstImport = await syncServiceB.importPackage(pkg);
      expect(firstImport.appliedCount, 1);
      expect(await dbServiceB.getHubStock(1, 1), 100.0);

      // Second import of EXACT SAME package
      final secondImport = await syncServiceB.importPackage(pkg);
      expect(secondImport.appliedCount, 0);
      expect(secondImport.skippedDuplicateCount, 1);
      expect(secondImport.quarantinedConflictCount, 0);

      // Stock must remain strictly 100.0 (NOT 200.0)
      expect(await dbServiceB.getHubStock(1, 1), 100.0);
    });

    test('Conflict Quarantine: Transfer exceeding destination stock is quarantined without negative stock', () async {
      // Create a conflicting event manually: Transfer 500 units from Warehouse (1) when balance is 0
      final conflictPayload = {
        'source_hub_id': 1,
        'dest_hub_id': 2,
        'product_id': 1,
        'quantity': 500.0,
        'transfer_date': '2026-03-03',
        'transfer_ref': 'TRF-CONFLICT-TEST',
      };

      final conflictPackage = SyncPackage(
        packageId: 'PKG_CONFLICT_1',
        sourceNodeId: 'A',
        exportedAt: DateTime.now().toIso8601String(),
        eventCount: 1,
        events: [
          {
            'event_id': 'EVT_CONFLICT_999',
            'event_type': 'stock_transfer',
            'source_node_id': 'A',
            'payload': conflictPayload,
            'created_at': DateTime.now().toIso8601String(),
          },
        ],
      );

      final importResult = await syncServiceB.importPackage(conflictPackage);
      expect(importResult.quarantinedConflictCount, 1);
      expect(importResult.appliedCount, 0);

      // Hub balance must stay 0.0 (no overdraft!)
      expect(await dbServiceB.getHubStock(1, 1), 0.0);

      // Quarantine record must exist in sync_inbox
      final quarantinedCount = await syncServiceB.getQuarantinedInboxCount();
      expect(quarantinedCount, 1);
    });
  });
}
