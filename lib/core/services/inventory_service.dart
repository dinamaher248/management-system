import 'dart:convert';
import 'dart:math' as math;

import 'package:crypto/crypto.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../database/database_service.dart';
import 'wac_service.dart';

/// Generates a short unique reference string.
/// Format: prefix_XXXXXXXXXXXXXXXX (16 hex chars from SHA-256 of timestamp+random)
String _generateRef(String prefix) {
  final input =
      '${prefix}_${DateTime.now().microsecondsSinceEpoch}_${math.Random().nextInt(999999)}';
  final digest = sha256.convert(utf8.encode(input));
  return '${prefix}_${digest.toString().substring(0, 16).toUpperCase()}';
}

/// [InventoryService] handles all stock movements as atomic DB transactions.
///
/// Movement types:
///   purchase_in     — stock received from supplier into a hub
///   sale_out        — stock sold to customer from a hub
///   transfer_out    — stock leaving source hub (internal)
///   transfer_in     — stock entering dest hub (internal)
///   adjustment_in   — positive stock correction
///   adjustment_out  — negative stock correction / write-off
///
/// Every method that changes stock:
///   1. Validates stock sufficiency (for outbound movements)
///   2. Updates hub_stock atomically in one transaction
///   3. Updates product_wac (via WacService) for purchases
///   4. Records an immutable row in inventory_movements
///   5. Writes a sync_outbox event for cross-node replication
class InventoryService {
  final DatabaseService _db;
  final WacService _wac;

  InventoryService(this._db, this._wac);

  // ── Purchase posting ───────────────────────────────────────────

  /// Posts a fully validated purchase document.
  ///
  /// For each line:
  ///   - Increases hub_stock[hubId][productId] by line.quantity
  ///   - Recalculates company WAC via WacService
  ///   - Records inventory_movements row (purchase_in)
  ///   - Writes wac_history entry (via WacService)
  ///   - Writes purchase_line WAC snapshots
  ///
  /// [purchaseId]      — id from purchase_documents
  /// [docNumber]       — document number for refs
  /// [hubId]           — receiving hub
  /// [purchaseDate]    — historical date of purchase
  /// [lines]           — list of {product_id, quantity, unit_cost, transport_cost_allocated, effective_unit_cost}
  /// [postedBy]        — user id
  Future<void> postPurchase({
    required int purchaseId,
    required String docNumber,
    required int hubId,
    required String purchaseDate,
    required List<PurchaseLineInput> lines,
    required int? postedBy,
  }) async {
    await _db.runInTransaction((txn) async {
      final now = DateTime.now().toIso8601String();

      for (final line in lines) {
        // 1. Get WAC before this purchase
        final wacBefore =
            (await _wac.getProductWac(line.productId, txn)).currentWac;

        // 2. Update hub_stock
        final currentQty = await _db.getHubStock(hubId, line.productId, txn);
        await _db.upsertHubStock(txn, hubId, line.productId, currentQty + line.quantity);

        // 3. Update company WAC
        final newWac = await _wac.applyPurchase(
          txn: txn,
          productId: line.productId,
          addedQty: line.quantity,
          effectiveCost: line.effectiveUnitCost,
          triggerRef: docNumber,
        );

        // 4. Update purchase_line WAC snapshots
        await txn.rawUpdate(
          'UPDATE purchase_lines SET wac_before = ?, wac_after = ? WHERE purchase_id = ? AND product_id = ?',
          [wacBefore, newWac, purchaseId, line.productId],
        );

        // 5. Record movement
        final movRef = _generateRef('PIN');
        await txn.insert('inventory_movements', {
          'movement_ref': movRef,
          'movement_type': 'purchase_in',
          'product_id': line.productId,
          'source_hub_id': null,
          'dest_hub_id': hubId,
          'quantity': line.quantity,
          'wac_at_movement': newWac,
          'value_moved': line.quantity * line.effectiveUnitCost,
          'related_doc_id': purchaseId,
          'related_doc_type': 'purchase',
          'posted_date': purchaseDate,
          'posted_by': postedBy,
          'node_id': 'A',
          'sync_status': 'local',
          'created_at': now,
        });

        // 6. Queue sync event
        await _enqueueSyncEvent(
          txn: txn,
          eventType: 'purchase_in',
          payload: {
            'movement_ref': movRef,
            'purchase_id': purchaseId,
            'product_id': line.productId,
            'hub_id': hubId,
            'quantity': line.quantity,
            'effective_unit_cost': line.effectiveUnitCost,
            'wac_after': newWac,
            'posted_date': purchaseDate,
          },
          now: now,
        );
      }
    });
  }

  // ── Internal transfer ──────────────────────────────────────────

  /// Transfers stock from one hub to another atomically.
  ///
  /// Rules enforced:
  ///   - Source hub must have >= [quantity] units available
  ///   - Transfer does NOT change company WAC (value preserved)
  ///   - Two inventory_movements rows created (transfer_out + transfer_in)
  ///   - One stock_transfers row created as the controlling document
  ///   - No revenue, cost, or profit is recognised
  ///
  /// Throws [InsufficientStockException] if source stock is insufficient.
  Future<StockTransferResult> postTransfer({
    required int sourceHubId,
    required int destHubId,
    required int productId,
    required double quantity,
    required String transferDate,
    required int? createdBy,
    String? notes,
  }) async {
    assert(quantity > 0, 'Transfer quantity must be positive');
    assert(sourceHubId != destHubId, 'Source and destination must differ');

    // Validate stock BEFORE entering transaction (read-only check)
    final available = await _db.getHubStock(sourceHubId, productId);
    if (available < quantity) {
      throw InsufficientStockException(
        hubId: sourceHubId,
        productId: productId,
        requested: quantity,
        available: available,
      );
    }

    final wacData = await _wac.getProductWac(productId);
    final wac = wacData.currentWac;
    final valueMoved = quantity * wac;
    final transferRef = _generateRef('TRF');
    late int transferId;

    await _db.runInTransaction((txn) async {
      final now = DateTime.now().toIso8601String();

      // Re-validate inside transaction (prevents TOCTOU race)
      final srcRows = await txn.rawQuery(
        'SELECT quantity FROM hub_stock WHERE hub_id = ? AND product_id = ?',
        [sourceHubId, productId],
      );
      final srcQty = srcRows.isEmpty
          ? 0.0
          : (srcRows.first['quantity'] as num?)?.toDouble() ?? 0.0;

      if (srcQty < quantity) {
        throw InsufficientStockException(
          hubId: sourceHubId,
          productId: productId,
          requested: quantity,
          available: srcQty,
        );
      }

      // 1. Update hub_stock: deduct from source
      await _db.upsertHubStock(txn, sourceHubId, productId, srcQty - quantity);

      // 2. Update hub_stock: add to destination
      final dstRows = await txn.rawQuery(
        'SELECT quantity FROM hub_stock WHERE hub_id = ? AND product_id = ?',
        [destHubId, productId],
      );
      final dstQty = dstRows.isEmpty
          ? 0.0
          : (dstRows.first['quantity'] as num?)?.toDouble() ?? 0.0;
      await _db.upsertHubStock(txn, destHubId, productId, dstQty + quantity);

      // 3. Insert stock_transfers document
      transferId = await txn.insert('stock_transfers', {
        'transfer_ref': transferRef,
        'source_hub_id': sourceHubId,
        'dest_hub_id': destHubId,
        'product_id': productId,
        'quantity': quantity,
        'wac_at_transfer': wac,
        'value_transferred': valueMoved,
        'transfer_date': transferDate,
        'status': 'completed',
        'notes': notes,
        'created_by': createdBy,
        'created_at': now,
      });

      // 4. Movement OUT
      final outRef = _generateRef('TRO');
      await txn.insert('inventory_movements', {
        'movement_ref': outRef,
        'movement_type': 'transfer_out',
        'product_id': productId,
        'source_hub_id': sourceHubId,
        'dest_hub_id': destHubId,
        'quantity': quantity,
        'wac_at_movement': wac,
        'value_moved': valueMoved,
        'related_doc_id': transferId,
        'related_doc_type': 'transfer',
        'posted_date': transferDate,
        'posted_by': createdBy,
        'node_id': 'A',
        'sync_status': 'local',
        'created_at': now,
      });

      // 5. Movement IN
      final inRef = _generateRef('TRI');
      await txn.insert('inventory_movements', {
        'movement_ref': inRef,
        'movement_type': 'transfer_in',
        'product_id': productId,
        'source_hub_id': sourceHubId,
        'dest_hub_id': destHubId,
        'quantity': quantity,
        'wac_at_movement': wac,
        'value_moved': valueMoved,
        'related_doc_id': transferId,
        'related_doc_type': 'transfer',
        'posted_date': transferDate,
        'posted_by': createdBy,
        'node_id': 'A',
        'sync_status': 'local',
        'created_at': now,
      });

      // 6. Sync event (single event covers both movements)
      await _enqueueSyncEvent(
        txn: txn,
        eventType: 'stock_transfer',
        payload: {
          'transfer_ref': transferRef,
          'source_hub_id': sourceHubId,
          'dest_hub_id': destHubId,
          'product_id': productId,
          'quantity': quantity,
          'wac_at_transfer': wac,
          'value_transferred': valueMoved,
          'transfer_date': transferDate,
        },
        now: now,
      );
    });

    return StockTransferResult(
      transferRef: transferRef,
      transferId: transferId,
      wacAtTransfer: wac,
      valueMoved: valueMoved,
    );
  }

  // ── Sale posting ───────────────────────────────────────────────

  /// Posts a sale line, freezing the WAC cost at the moment of posting.
  ///
  /// Rules:
  ///   - Hub must have >= [quantity] units
  ///   - WAC is frozen into sale_lines (historical cost cannot be changed later)
  ///   - company product_wac.total_quantity and total_value are reduced
  ///   - inventory_movements row recorded
  ///
  /// Returns the frozen [SaleCostSnapshot].
  Future<SaleCostSnapshot> postSale({
    required int? invoiceId,
    required int hubId,
    required int productId,
    required double quantity,
    required double salePrice,
    required String saleDate,
    required int? postedBy,
  }) async {
    assert(quantity > 0);
    assert(salePrice >= 0);

    // Validate hub stock
    final available = await _db.getHubStock(hubId, productId);
    if (available < quantity) {
      throw InsufficientStockException(
        hubId: hubId,
        productId: productId,
        requested: quantity,
        available: available,
      );
    }

    late double frozenWac;

    await _db.runInTransaction((txn) async {
      final now = DateTime.now().toIso8601String();

      // Re-validate inside transaction
      final stockRows = await txn.rawQuery(
        'SELECT quantity FROM hub_stock WHERE hub_id = ? AND product_id = ?',
        [hubId, productId],
      );
      final currentQty = stockRows.isEmpty
          ? 0.0
          : (stockRows.first['quantity'] as num?)?.toDouble() ?? 0.0;
      if (currentQty < quantity) {
        throw InsufficientStockException(
          hubId: hubId,
          productId: productId,
          requested: quantity,
          available: currentQty,
        );
      }

      // 1. Apply stock-out to company WAC table (freezes WAC)
      frozenWac = await _wac.applyStockOut(
        txn: txn,
        productId: productId,
        qty: quantity,
        triggerRef: 'INV${invoiceId ?? DateTime.now().millisecondsSinceEpoch}',
        triggerType: 'sale',
      );

      // 2. Deduct from hub
      await _db.upsertHubStock(txn, hubId, productId, currentQty - quantity);

      // 3. Insert sale_line with frozen cost
      final profitPerUnit = salePrice - frozenWac;
      await txn.insert('sale_lines', {
        'invoice_id': invoiceId,
        'product_id': productId,
        'hub_id': hubId,
        'quantity': quantity,
        'sale_price': salePrice,
        'wac_at_sale': frozenWac,
        'profit_per_unit': profitPerUnit,
        'created_at': now,
      });

      // 4. Update invoice cost_snapshot if linked
      if (invoiceId != null) {
        await txn.rawUpdate(
          'UPDATE invoices SET cost_snapshot = ?, product_id = ?, hub_id = ? WHERE id = ?',
          [frozenWac, productId, hubId, invoiceId],
        );
      }

      // 5. Record movement
      final movRef = _generateRef('SAL');
      await txn.insert('inventory_movements', {
        'movement_ref': movRef,
        'movement_type': 'sale_out',
        'product_id': productId,
        'source_hub_id': hubId,
        'dest_hub_id': null,
        'quantity': quantity,
        'wac_at_movement': frozenWac,
        'value_moved': quantity * frozenWac,
        'related_doc_id': invoiceId,
        'related_doc_type': 'invoice',
        'posted_date': saleDate,
        'posted_by': postedBy,
        'node_id': 'A',
        'sync_status': 'local',
        'created_at': now,
      });
    });

    return SaleCostSnapshot(
      wacAtSale: frozenWac,
      profitPerUnit: salePrice - frozenWac,
      totalCost: quantity * frozenWac,
      totalRevenue: quantity * salePrice,
      totalProfit: quantity * (salePrice - frozenWac),
    );
  }

  // ── Inventory summary ──────────────────────────────────────────

  /// Returns all hub_stock rows with hub name and product name.
  Future<List<HubStockSummary>> getAllHubStockSummaries() async {
    final rows = await _db.query('''
      SELECT
        hs.hub_id, h.name AS hub_name, h.hub_type,
        hs.product_id, p.name AS product_name, p.unit,
        hs.quantity,
        pw.current_wac,
        hs.quantity * pw.current_wac AS stock_value,
        hs.updated_at
      FROM hub_stock hs
      JOIN hubs h ON hs.hub_id = h.id
      JOIN products p ON hs.product_id = p.id
      LEFT JOIN product_wac pw ON pw.product_id = hs.product_id
      WHERE h.is_active = 1
      ORDER BY h.hub_type DESC, h.name, p.name
    ''');
    return rows.map(HubStockSummary.fromMap).toList();
  }

  /// Company-wide total inventory value across all hubs.
  Future<double> getTotalInventoryValue() async {
    final rows = await _db.query('''
      SELECT COALESCE(SUM(pw.current_wac * hs.quantity), 0) AS total
      FROM hub_stock hs
      JOIN product_wac pw ON pw.product_id = hs.product_id
    ''');
    return (rows.first['total'] as num?)?.toDouble() ?? 0.0;
  }

  /// Verifies that hub_stock balances are reproducible from inventory_movements.
  /// Returns list of discrepancies (should be empty if data is consistent).
  Future<List<StockDiscrepancy>> verifyBalances() async {
    final hubs = await _db.getHubs(activeOnly: false);
    final products = await _db.getProducts(activeOnly: false);
    final discrepancies = <StockDiscrepancy>[];

    for (final hub in hubs) {
      final hubId = hub['id'] as int;
      for (final product in products) {
        final productId = product['id'] as int;

        // Expected from hub_stock
        final stockQty = await _db.getHubStock(hubId, productId);

        // Computed from movement ledger
        final movRows = await _db.query('''
          SELECT
            COALESCE(SUM(CASE WHEN dest_hub_id = ? THEN quantity ELSE 0 END), 0)
            - COALESCE(SUM(CASE WHEN source_hub_id = ? THEN quantity ELSE 0 END), 0)
            AS net_qty
          FROM inventory_movements
          WHERE product_id = ? AND (source_hub_id = ? OR dest_hub_id = ?)
        ''', [hubId, hubId, productId, hubId, hubId]);

        final ledgerQty =
            (movRows.first['net_qty'] as num?)?.toDouble() ?? 0.0;

        final diff = (stockQty - ledgerQty).abs();
        if (diff > 0.0001) {
          discrepancies.add(StockDiscrepancy(
            hubId: hubId,
            productId: productId,
            hubStockQty: stockQty,
            ledgerQty: ledgerQty,
            diff: diff,
          ));
        }
      }
    }
    return discrepancies;
  }

  // ── Sync inbox processing ──────────────────────────────────────

  /// Processes an imported sync event idempotently.
  /// If event_id already exists in sync_inbox as 'processed', returns immediately.
  Future<void> processSyncEvent({
    required String eventId,
    required String eventType,
    required Map<String, dynamic> payload,
    required String sourceNode,
  }) async {
    // Idempotency check
    final alreadyProcessed = await _db.syncEventAlreadyProcessed(eventId);
    if (alreadyProcessed) return;

    final now = DateTime.now().toIso8601String();

    // 1. Record in sync_inbox
    await _db.runInTransaction((txn) async {
      await txn.rawInsert('''
        INSERT OR IGNORE INTO sync_inbox
          (event_id, event_type, payload, source_node, status, received_at)
        VALUES (?, ?, ?, ?, 'pending', ?)
      ''', [eventId, eventType, jsonEncode(payload), sourceNode, now]);
    });

    // 2. Try applying business event atomically
    try {
      await _db.runInTransaction((txn) async {
        switch (eventType) {
          case 'stock_transfer':
            await _applySyncTransfer(txn, payload, now);
            break;
          case 'purchase_in':
            await _applySyncPurchaseIn(txn, payload, now);
            break;
          default:
            throw Exception('Unknown event type: $eventType');
        }
      });

      // Success: mark processed
      await _db.runInTransaction((txn) async {
        await txn.rawUpdate(
          "UPDATE sync_inbox SET status = 'processed', processed_at = ? WHERE event_id = ?",
          [now, eventId],
        );
      });
    } catch (e) {
      // Failure/Conflict: mark quarantined in separate transaction so audit is kept
      await _db.runInTransaction((txn) async {
        await txn.rawUpdate(
          "UPDATE sync_inbox SET status = 'quarantined', error_message = ? WHERE event_id = ?",
          [e.toString(), eventId],
        );
      });
      rethrow;
    }
  }

  Future<void> _applySyncTransfer(
    Transaction txn,
    Map<String, dynamic> payload,
    String now,
  ) async {
    final srcHubId = payload['source_hub_id'] as int;
    final dstHubId = payload['dest_hub_id'] as int;
    final productId = payload['product_id'] as int;
    final quantity = (payload['quantity'] as num).toDouble();
    final wac = (payload['wac_at_transfer'] as num).toDouble();
    final transferDate = payload['transfer_date'] as String;
    final transferRef = payload['transfer_ref'] as String;

    // Check if already applied (idempotency)
    final existing = await txn.rawQuery(
      'SELECT id FROM stock_transfers WHERE transfer_ref = ?',
      [transferRef],
    );
    if (existing.isNotEmpty) return;

    // Validate source
    final srcRows = await txn.rawQuery(
      'SELECT quantity FROM hub_stock WHERE hub_id = ? AND product_id = ?',
      [srcHubId, productId],
    );
    final srcQty =
        srcRows.isEmpty ? 0.0 : (srcRows.first['quantity'] as num).toDouble();
    if (srcQty < quantity) {
      throw ConflictException(
        'Sync conflict: source hub $srcHubId has $srcQty, transfer needs $quantity',
      );
    }

    // Apply
    await _db.upsertHubStock(txn, srcHubId, productId, srcQty - quantity);
    final dstRows = await txn.rawQuery(
      'SELECT quantity FROM hub_stock WHERE hub_id = ? AND product_id = ?',
      [dstHubId, productId],
    );
    final dstQty =
        dstRows.isEmpty ? 0.0 : (dstRows.first['quantity'] as num).toDouble();
    await _db.upsertHubStock(txn, dstHubId, productId, dstQty + quantity);

    await txn.insert('stock_transfers', {
      'transfer_ref': transferRef,
      'source_hub_id': srcHubId,
      'dest_hub_id': dstHubId,
      'product_id': productId,
      'quantity': quantity,
      'wac_at_transfer': wac,
      'value_transferred': quantity * wac,
      'transfer_date': transferDate,
      'status': 'completed',
      'notes': 'synced from node ${payload['node_id']}',
      'created_by': null,
      'created_at': now,
    });
  }

  Future<void> _applySyncPurchaseIn(
    Transaction txn,
    Map<String, dynamic> payload,
    String now,
  ) async {
    final movRef = payload['movement_ref'] as String;
    // Idempotency by movement_ref
    final existing = await txn.rawQuery(
      'SELECT id FROM inventory_movements WHERE movement_ref = ?',
      [movRef],
    );
    if (existing.isNotEmpty) return;

    final hubId = payload['hub_id'] as int;
    final productId = payload['product_id'] as int;
    final quantity = (payload['quantity'] as num).toDouble();
    final effectiveCost = (payload['effective_unit_cost'] as num).toDouble();
    final wacAfter = (payload['wac_after'] as num).toDouble();
    final postedDate = payload['posted_date'] as String;

    // Update hub stock
    final rows = await txn.rawQuery(
      'SELECT quantity FROM hub_stock WHERE hub_id = ? AND product_id = ?',
      [hubId, productId],
    );
    final currentQty =
        rows.isEmpty ? 0.0 : (rows.first['quantity'] as num).toDouble();
    await _db.upsertHubStock(txn, hubId, productId, currentQty + quantity);

    // Note: WAC is not re-calculated here — the exporting node's WAC is applied
    final currentWacData = await _wac.getProductWac(productId, txn);
    await _db.updateProductWac(
      txn,
      productId,
      wacAfter,
      currentWacData.totalQuantity + quantity,
      currentWacData.totalValue + quantity * effectiveCost,
    );

    await txn.insert('inventory_movements', {
      'movement_ref': movRef,
      'movement_type': 'purchase_in',
      'product_id': productId,
      'source_hub_id': null,
      'dest_hub_id': hubId,
      'quantity': quantity,
      'wac_at_movement': wacAfter,
      'value_moved': quantity * effectiveCost,
      'related_doc_id': payload['purchase_id'],
      'related_doc_type': 'purchase',
      'posted_date': postedDate,
      'posted_by': null,
      'node_id': payload['node_id'] ?? 'B',
      'sync_status': 'synced',
      'created_at': now,
    });
  }

  // ── Private helpers ────────────────────────────────────────────

  Future<void> _enqueueSyncEvent({
    required Transaction txn,
    required String eventType,
    required Map<String, dynamic> payload,
    required String now,
  }) async {
    final eventId = _generateRef('EVT');
    await txn.insert('sync_outbox', {
      'event_id': eventId,
      'event_type': eventType,
      'payload': jsonEncode(payload),
      'node_id': 'A',
      'status': 'pending',
      'created_at': now,
      'exported_at': null,
    });
  }

  // ── Stock Reconciliations & Returns ───────────────────────────

  /// Posts a stock reconciliation / inventory count adjustment.
  Future<StockReconciliationResult> postStockReconciliation({
    required int hubId,
    required int productId,
    required double physicalQuantity,
    required String reason, // 'damaged', 'shortage_loss', 'surplus_gain', 'count_correction'
    required String reconciliationDate,
    required int? createdBy,
    String? notes,
  }) async {
    assert(physicalQuantity >= 0);
    final ref = _generateRef('REC');
    final now = DateTime.now().toIso8601String();
    late StockReconciliationResult result;

    await _db.runInTransaction((txn) async {
      final currentSystemQty = await _db.getHubStock(hubId, productId, txn);
      final diff = physicalQuantity - currentSystemQty;
      final wacData = await _wac.getProductWac(productId, txn);
      final wac = wacData.currentWac;
      final valueImpact = diff.abs() * wac;

      // 1. Update hub stock to match physical quantity
      await _db.upsertHubStock(txn, hubId, productId, physicalQuantity);

      // 2. Insert stock_reconciliation record
      final recId = await txn.insert('stock_reconciliations', {
        'reconciliation_ref': ref,
        'hub_id': hubId,
        'product_id': productId,
        'system_quantity': currentSystemQty,
        'physical_quantity': physicalQuantity,
        'difference_quantity': diff,
        'wac_at_reconciliation': wac,
        'value_impact': valueImpact,
        'reason': reason,
        'reconciliation_date': reconciliationDate,
        'notes': notes,
        'created_by': createdBy,
        'created_at': now,
      });

      // 3. Insert inventory_movement if diff != 0
      if (diff != 0) {
        final movType = diff < 0
            ? (reason == 'damaged' ? 'damage_loss' : 'shortage_loss')
            : 'surplus_gain';

        await txn.insert('inventory_movements', {
          'movement_ref': _generateRef('MOV'),
          'movement_type': movType,
          'product_id': productId,
          'source_hub_id': diff < 0 ? hubId : null,
          'dest_hub_id': diff > 0 ? hubId : null,
          'quantity': diff.abs(),
          'wac_at_movement': wac,
          'value_moved': valueImpact,
          'related_doc_id': recId,
          'related_doc_type': 'reconciliation',
          'posted_date': reconciliationDate,
          'posted_by': createdBy,
          'node_id': 'A',
          'sync_status': 'local',
          'created_at': now,
        });

        // 4. Update company product_wac total_quantity & total_value
        final newTotalQty = math.max(0.0, wacData.totalQuantity + diff);
        final newTotalValue = math.max(0.0, wacData.totalValue + (diff * wac));
        await _db.updateProductWac(
          txn,
          productId,
          wac,
          newTotalQty,
          newTotalValue,
        );
      }

      result = StockReconciliationResult(
        reconciliationRef: ref,
        reconciliationId: recId,
        systemQuantity: currentSystemQty,
        physicalQuantity: physicalQuantity,
        differenceQuantity: diff,
        valueImpact: valueImpact,
      );
    });

    return result;
  }

  /// Posts a customer sales return (stock returned to a hub).
  Future<int> postSaleReturn({
    required int hubId,
    required int productId,
    required double quantity,
    required double returnPrice,
    required String returnDate,
    required int? customerId,
    required int? invoiceId,
    required int? createdBy,
    String? notes,
    bool refundCash = false,
  }) async {
    assert(quantity > 0);
    assert(returnPrice >= 0);
    final ref = _generateRef('RET-S');
    final now = DateTime.now().toIso8601String();
    late int returnId;

    await _db.runInTransaction((txn) async {
      final wacData = await _wac.getProductWac(productId, txn);
      final wac = wacData.currentWac;
      final currentQty = await _db.getHubStock(hubId, productId, txn);
      final totalAmount = quantity * returnPrice;

      // 1. Add returned stock back to hub
      await _db.upsertHubStock(txn, hubId, productId, currentQty + quantity);

      // 2. Insert return record
      returnId = await txn.insert('returns', {
        'return_ref': ref,
        'return_type': 'customer_sale_return',
        'hub_id': hubId,
        'product_id': productId,
        'quantity': quantity,
        'unit_price': returnPrice,
        'wac_at_return': wac,
        'total_amount': totalAmount,
        'customer_id': customerId,
        'supplier_id': null,
        'related_invoice_id': invoiceId,
        'related_purchase_id': null,
        'return_date': returnDate,
        'notes': notes,
        'created_at': now,
      });

      // 3. Movement
      await txn.insert('inventory_movements', {
        'movement_ref': _generateRef('SRI'),
        'movement_type': 'sale_return_in',
        'product_id': productId,
        'source_hub_id': null,
        'dest_hub_id': hubId,
        'quantity': quantity,
        'wac_at_movement': wac,
        'value_moved': quantity * wac,
        'related_doc_id': returnId,
        'related_doc_type': 'sale_return',
        'posted_date': returnDate,
        'posted_by': createdBy,
        'node_id': 'A',
        'sync_status': 'local',
        'created_at': now,
      });

      // 4. Update company product_wac total_quantity & total_value
      await _db.updateProductWac(
        txn,
        productId,
        wac,
        wacData.totalQuantity + quantity,
        wacData.totalValue + (quantity * wac),
      );

      // 5. Update customer balance (credit customer)
      if (customerId != null) {
        await txn.rawUpdate('''
          UPDATE customers
          SET tomato_amount = tomato_amount - ?
          WHERE id = ?
        ''', [totalAmount, customerId]);
      }

      // 6. Treasury transaction if cash was refunded
      if (refundCash) {
        await txn.insert('treasury_transactions', {
          'transaction_ref': _generateRef('TRZ-OUT'),
          'transaction_type': 'sale_return_refund',
          'amount': -totalAmount,
          'related_id': returnId,
          'related_type': 'return',
          'notes': 'استرداد نقدي لمرتجع مبيعات $ref',
          'date': returnDate,
          'created_by': createdBy,
          'created_at': now,
        });
      }
    });

    return returnId;
  }

  /// Posts a supplier purchase return (stock returned to supplier).
  Future<int> postPurchaseReturn({
    required int hubId,
    required int productId,
    required double quantity,
    required double returnPrice,
    required String returnDate,
    required int? supplierId,
    required int? purchaseId,
    required int? createdBy,
    String? notes,
    bool receiveCash = false,
  }) async {
    assert(quantity > 0);
    final ref = _generateRef('RET-P');
    final now = DateTime.now().toIso8601String();
    late int returnId;

    await _db.runInTransaction((txn) async {
      final currentQty = await _db.getHubStock(hubId, productId, txn);
      if (currentQty < quantity) {
        throw InsufficientStockException(
          hubId: hubId,
          productId: productId,
          requested: quantity,
          available: currentQty,
        );
      }

      final wacData = await _wac.getProductWac(productId, txn);
      final wac = wacData.currentWac;
      final totalAmount = quantity * returnPrice;

      // 1. Deduct stock from hub
      await _db.upsertHubStock(txn, hubId, productId, currentQty - quantity);

      // 2. Insert return record
      returnId = await txn.insert('returns', {
        'return_ref': ref,
        'return_type': 'supplier_purchase_return',
        'hub_id': hubId,
        'product_id': productId,
        'quantity': quantity,
        'unit_price': returnPrice,
        'wac_at_return': wac,
        'total_amount': totalAmount,
        'customer_id': null,
        'supplier_id': supplierId,
        'related_invoice_id': null,
        'related_purchase_id': purchaseId,
        'return_date': returnDate,
        'notes': notes,
        'created_at': now,
      });

      // 3. Movement OUT
      await txn.insert('inventory_movements', {
        'movement_ref': _generateRef('PRO'),
        'movement_type': 'purchase_return_out',
        'product_id': productId,
        'source_hub_id': hubId,
        'dest_hub_id': null,
        'quantity': quantity,
        'wac_at_movement': wac,
        'value_moved': quantity * wac,
        'related_doc_id': returnId,
        'related_doc_type': 'purchase_return',
        'posted_date': returnDate,
        'posted_by': createdBy,
        'node_id': 'A',
        'sync_status': 'local',
        'created_at': now,
      });

      // 4. Update company product_wac total_quantity & total_value
      final newQty = math.max(0.0, wacData.totalQuantity - quantity);
      final newVal = math.max(0.0, wacData.totalValue - (quantity * wac));
      await _db.updateProductWac(txn, productId, wac, newQty, newVal);

      // 5. Treasury transaction if cash refund was received
      if (receiveCash) {
        await txn.insert('treasury_transactions', {
          'transaction_ref': _generateRef('TRZ-IN'),
          'transaction_type': 'purchase_return_refund',
          'amount': totalAmount,
          'related_id': returnId,
          'related_type': 'return',
          'notes': 'تحصيل نقدي لمرتجع مشتريات $ref',
          'date': returnDate,
          'created_by': createdBy,
          'created_at': now,
        });
      }
    });

    return returnId;
  }
}

// ── Input / Result DTOs ────────────────────────────────────────────────────

class StockReconciliationResult {
  final String reconciliationRef;
  final int reconciliationId;
  final double systemQuantity;
  final double physicalQuantity;
  final double differenceQuantity;
  final double valueImpact;

  const StockReconciliationResult({
    required this.reconciliationRef,
    required this.reconciliationId,
    required this.systemQuantity,
    required this.physicalQuantity,
    required this.differenceQuantity,
    required this.valueImpact,
  });
}

/// Input for one line of a purchase being posted.
class PurchaseLineInput {
  final int productId;
  final double quantity;
  final double unitCost;
  final double transportCostAllocated;
  final double effectiveUnitCost; // unitCost + transportCostAllocated

  const PurchaseLineInput({
    required this.productId,
    required this.quantity,
    required this.unitCost,
    this.transportCostAllocated = 0,
    required this.effectiveUnitCost,
  });
}

class StockTransferResult {
  final String transferRef;
  final int transferId;
  final double wacAtTransfer;
  final double valueMoved;

  const StockTransferResult({
    required this.transferRef,
    required this.transferId,
    required this.wacAtTransfer,
    required this.valueMoved,
  });
}

class SaleCostSnapshot {
  final double wacAtSale;
  final double profitPerUnit;
  final double totalCost;
  final double totalRevenue;
  final double totalProfit;

  const SaleCostSnapshot({
    required this.wacAtSale,
    required this.profitPerUnit,
    required this.totalCost,
    required this.totalRevenue,
    required this.totalProfit,
  });
}

class HubStockSummary {
  final int hubId;
  final String hubName;
  final String hubType;
  final int productId;
  final String productName;
  final String unit;
  final double quantity;
  final double currentWac;
  final double stockValue;
  final String updatedAt;

  const HubStockSummary({
    required this.hubId,
    required this.hubName,
    required this.hubType,
    required this.productId,
    required this.productName,
    required this.unit,
    required this.quantity,
    required this.currentWac,
    required this.stockValue,
    required this.updatedAt,
  });

  factory HubStockSummary.fromMap(Map<String, Object?> m) => HubStockSummary(
        hubId: m['hub_id'] as int,
        hubName: m['hub_name'] as String? ?? '',
        hubType: m['hub_type'] as String? ?? '',
        productId: m['product_id'] as int,
        productName: m['product_name'] as String? ?? '',
        unit: m['unit'] as String? ?? '',
        quantity: (m['quantity'] as num?)?.toDouble() ?? 0,
        currentWac: (m['current_wac'] as num?)?.toDouble() ?? 0,
        stockValue: (m['stock_value'] as num?)?.toDouble() ?? 0,
        updatedAt: m['updated_at'] as String? ?? '',
      );
}

class StockDiscrepancy {
  final int hubId;
  final int productId;
  final double hubStockQty;
  final double ledgerQty;
  final double diff;

  const StockDiscrepancy({
    required this.hubId,
    required this.productId,
    required this.hubStockQty,
    required this.ledgerQty,
    required this.diff,
  });
}

// ── Exceptions ─────────────────────────────────────────────────────────────

class InsufficientStockException implements Exception {
  final int hubId;
  final int productId;
  final double requested;
  final double available;

  const InsufficientStockException({
    required this.hubId,
    required this.productId,
    required this.requested,
    required this.available,
  });

  @override
  String toString() =>
      'InsufficientStockException: hub=$hubId product=$productId '
      'requested=$requested available=$available';
}

class ConflictException implements Exception {
  final String message;
  const ConflictException(this.message);
  @override
  String toString() => 'ConflictException: $message';
}

