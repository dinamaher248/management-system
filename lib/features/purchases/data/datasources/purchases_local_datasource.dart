import '../../../../core/database/database_service.dart';
import '../../../../core/services/inventory_service.dart';
import '../../../../core/services/wac_service.dart';

class PurchasesLocalDataSource {
  final DatabaseService db;
  final WacService wacService;
  final InventoryService inventoryService;

  PurchasesLocalDataSource(this.db, this.wacService, this.inventoryService);

  Future<List<Map<String, Object?>>> fetchAll() async {
    return db.query('''
      SELECT
        pd.*,
        s.name AS supplier_name,
        h.name AS hub_name
      FROM purchase_documents pd
      LEFT JOIN suppliers s ON pd.supplier_id = s.id
      JOIN hubs h ON pd.hub_id = h.id
      ORDER BY pd.purchase_date DESC, pd.created_at DESC
    ''');
  }

  Future<Map<String, Object?>?> fetchById(int id) async {
    final rows = await db.query('''
      SELECT pd.*, s.name AS supplier_name, h.name AS hub_name
      FROM purchase_documents pd
      LEFT JOIN suppliers s ON pd.supplier_id = s.id
      JOIN hubs h ON pd.hub_id = h.id
      WHERE pd.id = ?
    ''', [id]);
    return rows.isEmpty ? null : rows.first;
  }

  Future<List<Map<String, Object?>>> fetchLines(int purchaseId) async {
    return db.query('''
      SELECT pl.*, p.name AS product_name, p.unit AS product_unit
      FROM purchase_lines pl
      JOIN products p ON pl.product_id = p.id
      WHERE pl.purchase_id = ?
      ORDER BY pl.id
    ''', [purchaseId]);
  }

  /// Creates a purchase document and all its lines, then posts stock via InventoryService.
  Future<int> createAndPost({
    required Map<String, Object?> header,
    required List<Map<String, Object?>> lines,
  }) async {
    late int purchaseId;
    final now = DateTime.now().toIso8601String();
    final docNumber =
        header['document_number'] as String? ?? 'PO${now.replaceAll(RegExp(r'[^0-9]'), '')}';

    // 1. Insert header
    purchaseId = await db.insert('purchase_documents', {
      ...header,
      'document_number': docNumber,
      'created_at': now,
    });

    // 2. Insert lines
    double totalAmount = 0;
    final lineInputs = <PurchaseLineInput>[];
    for (final line in lines) {
      final qty = (line['quantity'] as num).toDouble();
      final unitCost = (line['unit_cost'] as num).toDouble();
      final transport = (line['transport_cost_allocated'] as num?)?.toDouble() ?? 0.0;
      final effective = unitCost + transport;
      final lineTotal = qty * effective;
      totalAmount += lineTotal;

      await db.insert('purchase_lines', {
        'purchase_id': purchaseId,
        'product_id': line['product_id'],
        'quantity': qty,
        'unit_cost': unitCost,
        'transport_cost_allocated': transport,
        'effective_unit_cost': effective,
        'wac_before': 0, // will be updated by InventoryService.postPurchase
        'wac_after': 0,
      });

      lineInputs.add(PurchaseLineInput(
        productId: line['product_id'] as int,
        quantity: qty,
        unitCost: unitCost,
        transportCostAllocated: transport,
        effectiveUnitCost: effective,
      ));
    }

    // 3. Update total_amount on header
    await db.update(
      'purchase_documents',
      {'total_amount': totalAmount},
      'id = ?',
      [purchaseId],
    );

    // 4. Post stock through InventoryService (atomic, WAC calculated)
    await inventoryService.postPurchase(
      purchaseId: purchaseId,
      docNumber: docNumber,
      hubId: header['hub_id'] as int? ?? 1,
      purchaseDate: header['purchase_date'] as String,
      lines: lineInputs,
      postedBy: header['created_by'] as int?,
    );

    return purchaseId;
  }

  Future<void> addPayment(int purchaseId, double amount) async {
    final rows = await db.query(
      'SELECT paid_amount, total_amount FROM purchase_documents WHERE id = ?',
      [purchaseId],
    );
    if (rows.isEmpty) return;
    final prev = (rows.first['paid_amount'] as num?)?.toDouble() ?? 0.0;
    final total = (rows.first['total_amount'] as num?)?.toDouble() ?? 0.0;
    final newPaid = prev + amount;
    await db.update(
      'purchase_documents',
      {'paid_amount': newPaid > total ? total : newPaid},
      'id = ?',
      [purchaseId],
    );
  }

  Future<int> deletePurchase(int id) => db.delete('purchase_documents', 'id = ?', [id]);

  Future<List<Map<String, Object?>>> fetchWacHistory(int productId) async {
    return db.query(
      'SELECT * FROM wac_history WHERE product_id = ? ORDER BY recorded_at DESC',
      [productId],
    );
  }
}

