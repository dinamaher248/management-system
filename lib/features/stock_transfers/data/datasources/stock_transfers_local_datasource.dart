import '../../../../core/database/database_service.dart';
import '../../../../core/services/inventory_service.dart';
import '../../../../core/services/wac_service.dart';

class StockTransfersLocalDataSource {
  final DatabaseService db;
  final WacService wacService;
  final InventoryService inventoryService;

  StockTransfersLocalDataSource(this.db, this.wacService, this.inventoryService);

  Future<List<Map<String, Object?>>> fetchAll() async {
    return db.query('''
      SELECT
        st.*,
        sh.name AS source_hub_name,
        dh.name AS dest_hub_name,
        p.name AS product_name,
        p.unit AS product_unit
      FROM stock_transfers st
      JOIN hubs sh ON st.source_hub_id = sh.id
      JOIN hubs dh ON st.dest_hub_id = dh.id
      JOIN products p ON st.product_id = p.id
      ORDER BY st.transfer_date DESC, st.created_at DESC
    ''');
  }

  Future<Map<String, Object?>?> fetchById(int id) async {
    final rows = await db.query('''
      SELECT st.*, sh.name AS source_hub_name, dh.name AS dest_hub_name,
             p.name AS product_name, p.unit AS product_unit
      FROM stock_transfers st
      JOIN hubs sh ON st.source_hub_id = sh.id
      JOIN hubs dh ON st.dest_hub_id = dh.id
      JOIN products p ON st.product_id = p.id
      WHERE st.id = ?
    ''', [id]);
    return rows.isEmpty ? null : rows.first;
  }

  Future<List<Map<String, Object?>>> fetchForHub(int hubId) async {
    return db.query('''
      SELECT st.*, sh.name AS source_hub_name, dh.name AS dest_hub_name,
             p.name AS product_name, p.unit AS product_unit
      FROM stock_transfers st
      JOIN hubs sh ON st.source_hub_id = sh.id
      JOIN hubs dh ON st.dest_hub_id = dh.id
      JOIN products p ON st.product_id = p.id
      WHERE st.source_hub_id = ? OR st.dest_hub_id = ?
      ORDER BY st.transfer_date DESC
    ''', [hubId, hubId]);
  }

  /// Execute a transfer via InventoryService (atomic, validated).
  Future<StockTransferResult> postTransfer({
    required int sourceHubId,
    required int destHubId,
    required int productId,
    required double quantity,
    required String transferDate,
    required int? createdBy,
    String? notes,
  }) async {
    return inventoryService.postTransfer(
      sourceHubId: sourceHubId,
      destHubId: destHubId,
      productId: productId,
      quantity: quantity,
      transferDate: transferDate,
      createdBy: createdBy,
      notes: notes,
    );
  }

  /// Get available quantity for a product at a hub.
  Future<double> getAvailableStock(int hubId, int productId) =>
      db.getHubStock(hubId, productId);
}

