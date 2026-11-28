import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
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

  group('ERP V18 — Two Independent Real Database File Synchronization', () {
    late Directory tempDir;
    late String dbPathA;
    late String dbPathB;

    late DatabaseService dbServiceA;
    late DatabaseService dbServiceB;
    late WacService wacServiceA;
    late WacService wacServiceB;
    late InventoryService inventoryServiceA;
    late InventoryService inventoryServiceB;
    late SyncService syncServiceA;
    late SyncService syncServiceB;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('erp_sync_real_');
      dbPathA = p.join(tempDir.path, 'real_node_a.db');
      dbPathB = p.join(tempDir.path, 'real_node_b.db');

      // Initialize Node A on real disk DB
      dbServiceA = DatabaseService();
      await dbServiceA.initForTesting(null, dbPathA);
      wacServiceA = WacService(dbServiceA);
      inventoryServiceA = InventoryService(dbServiceA, wacServiceA);
      syncServiceA = SyncService(dbServiceA, inventoryServiceA, nodeId: 'A');

      // Initialize Node B on separate real disk DB
      dbServiceB = DatabaseService();
      await dbServiceB.initForTesting(null, dbPathB);
      wacServiceB = WacService(dbServiceB);
      inventoryServiceB = InventoryService(dbServiceB, wacServiceB);
      syncServiceB = SyncService(dbServiceB, inventoryServiceB, nodeId: 'B');

      // Master data setup: add Vehicle 1 (hub 2) and Vehicle 2 (hub 3) on both nodes
      for (final s in [dbServiceA, dbServiceB]) {
        await s.insert('hubs', {
          'id': 2,
          'name': 'Vehicle 1 (Car Hub A)',
          'hub_type': 'vehicle',
          'is_active': 1,
          'created_at': '2026-03-01T00:00:00Z',
        });
        await s.insert('hubs', {
          'id': 3,
          'name': 'Vehicle 2 (Car Hub B)',
          'hub_type': 'vehicle',
          'is_active': 1,
          'created_at': '2026-03-01T00:00:00Z',
        });
        await s.insert('suppliers', {
          'id': 1,
          'name': 'Main Supplier',
          'is_active': 1,
          'created_at': '2026-03-01T00:00:00Z',
        });
        await s.insert('users', {
          'id': 2,
          'username': 'operator_b',
          'password_hash': 'dummy_hash',
          'role': 'user',
          'created_at': '2026-03-01T00:00:00Z',
        });
      }
    });

    tearDown(() async {
      await dbServiceA.closeDatabase();
      await dbServiceB.closeDatabase();
      if (await tempDir.exists()) {
        try {
          await tempDir.delete(recursive: true);
        } catch (_) {}
      }
    });

    test('Real Two-Node Bidirectional Sync: A -> B and B -> A with idempotency and zero duplicates', () async {
      // ─────────────────────────────────────────────────────────────
      // Step 1: Node A creates a purchase
      // ─────────────────────────────────────────────────────────────
      // Purchase 200 cartons of Potato (productId=1) to Central Warehouse (hubId=1) @ 25 EGP
      await inventoryServiceA.postPurchase(
        purchaseId: 501,
        docNumber: 'PO-REAL-001',
        hubId: 1,
        lines: const [
          PurchaseLineInput(
            productId: 1,
            quantity: 200.0,
            unitCost: 25.0,
            transportCostAllocated: 0.0,
            effectiveUnitCost: 25.0,
          ),
        ],
        purchaseDate: '2026-03-01',
        postedBy: 1,
      );

      expect(await dbServiceA.getHubStock(1, 1), 200.0);

      // ─────────────────────────────────────────────────────────────
      // Step 2: Node A transfers stock to Vehicle 1 (hubId=2)
      // ─────────────────────────────────────────────────────────────
      // 80 cartons from Central Warehouse to Vehicle 1
      await inventoryServiceA.postTransfer(
        sourceHubId: 1,
        destHubId: 2,
        productId: 1,
        quantity: 80.0,
        transferDate: '2026-03-02',
        createdBy: 1,
      );

      // Node A balances
      expect(await dbServiceA.getHubStock(1, 1), 120.0);
      expect(await dbServiceA.getHubStock(2, 1), 80.0);

      // Node B initially has zero stock
      expect(await dbServiceB.getHubStock(1, 1), 0.0);
      expect(await dbServiceB.getHubStock(2, 1), 0.0);

      // ─────────────────────────────────────────────────────────────
      // Step 3: Node A exports package and Node B imports it
      // ─────────────────────────────────────────────────────────────
      final pkgA = await syncServiceA.exportPendingPackage();
      expect(pkgA.sourceNodeId, 'A');
      expect(pkgA.eventCount, greaterThanOrEqualTo(2));

      // Serialize to JSON string to simulate real physical transport/file export
      final jsonPayloadA = pkgA.toJson();
      final deserializedPkgA = SyncPackage.fromJson(jsonPayloadA);

      final importResultB = await syncServiceB.importPackage(deserializedPkgA);
      expect(importResultB.isSuccessful, isTrue);
      expect(importResultB.appliedCount, pkgA.eventCount);
      expect(importResultB.quarantinedConflictCount, 0);

      // ─────────────────────────────────────────────────────────────
      // Step 4: Verify Node B resulting stock matches Node A exactly
      // ─────────────────────────────────────────────────────────────
      expect(await dbServiceB.getHubStock(1, 1), 120.0);
      expect(await dbServiceB.getHubStock(2, 1), 80.0);
      expect((await wacServiceB.getProductWac(1)).currentWac, 25.0);

      // ─────────────────────────────────────────────────────────────
      // Step 5: Node B exports a NEW change (transfers 30 units Vehicle 1 -> Vehicle 2)
      // ─────────────────────────────────────────────────────────────
      await inventoryServiceB.postTransfer(
        sourceHubId: 2,
        destHubId: 3,
        productId: 1,
        quantity: 30.0,
        transferDate: '2026-03-03',
        createdBy: 2,
      );

      // Node B balances now: Warehouse=120, Vehicle 1=50, Vehicle 2=30
      expect(await dbServiceB.getHubStock(1, 1), 120.0);
      expect(await dbServiceB.getHubStock(2, 1), 50.0);
      expect(await dbServiceB.getHubStock(3, 1), 30.0);

      // Node B exports package
      final pkgB = await syncServiceB.exportPendingPackage();
      expect(pkgB.sourceNodeId, 'B');
      expect(pkgB.eventCount, greaterThanOrEqualTo(1));

      final jsonPayloadB = pkgB.toJson();
      final deserializedPkgB = SyncPackage.fromJson(jsonPayloadB);

      // ─────────────────────────────────────────────────────────────
      // Step 6: Node A imports Node B's package
      // ─────────────────────────────────────────────────────────────
      final importResultA = await syncServiceA.importPackage(deserializedPkgB);
      expect(importResultA.isSuccessful, isTrue);
      expect(importResultA.appliedCount, pkgB.eventCount);

      // Node A balances now match Node B exactly!
      expect(await dbServiceA.getHubStock(1, 1), 120.0);
      expect(await dbServiceA.getHubStock(2, 1), 50.0);
      expect(await dbServiceA.getHubStock(3, 1), 30.0);

      // ─────────────────────────────────────────────────────────────
      // Step 7: Idempotency check — import the same package twice
      // ─────────────────────────────────────────────────────────────
      final duplicateImportA = await syncServiceA.importPackage(deserializedPkgB);
      expect(duplicateImportA.appliedCount, 0);
      expect(duplicateImportA.skippedDuplicateCount, pkgB.eventCount);
      expect(duplicateImportA.quarantinedConflictCount, 0);

      final duplicateImportB = await syncServiceB.importPackage(deserializedPkgA);
      expect(duplicateImportB.appliedCount, 0);
      expect(duplicateImportB.skippedDuplicateCount, pkgA.eventCount);

      // ─────────────────────────────────────────────────────────────
      // Step 8: Verify NO duplicate stock or financial movements occurred
      // ─────────────────────────────────────────────────────────────
      expect(await dbServiceA.getHubStock(1, 1), 120.0);
      expect(await dbServiceA.getHubStock(2, 1), 50.0);
      expect(await dbServiceA.getHubStock(3, 1), 30.0);

      expect(await dbServiceB.getHubStock(1, 1), 120.0);
      expect(await dbServiceB.getHubStock(2, 1), 50.0);
      expect(await dbServiceB.getHubStock(3, 1), 30.0);

      // Total company-wide quantity on both nodes must be exactly 200.0
      final totalQtyA = (await dbServiceA.query('SELECT SUM(quantity) as total FROM hub_stock WHERE product_id = 1')).first['total'];
      final totalQtyB = (await dbServiceB.query('SELECT SUM(quantity) as total FROM hub_stock WHERE product_id = 1')).first['total'];
      expect(totalQtyA, 200.0);
      expect(totalQtyB, 200.0);
    });
  });
}
