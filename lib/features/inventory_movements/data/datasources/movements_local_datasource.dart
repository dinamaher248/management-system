import '../../../../core/database/database_service.dart';

class MovementsLocalDataSource {
  final DatabaseService db;
  MovementsLocalDataSource(this.db);

  Future<List<Map<String, Object?>>> fetchAll({int limit = 200}) async {
    return db.query('''
      SELECT
        im.*,
        p.name AS product_name,
        p.unit AS product_unit,
        sh.name AS source_hub_name,
        dh.name AS dest_hub_name
      FROM inventory_movements im
      JOIN products p ON im.product_id = p.id
      LEFT JOIN hubs sh ON im.source_hub_id = sh.id
      LEFT JOIN hubs dh ON im.dest_hub_id = dh.id
      ORDER BY im.posted_date DESC, im.created_at DESC
      LIMIT $limit
    ''');
  }

  Future<List<Map<String, Object?>>> fetchForProduct(int productId) async {
    return db.query('''
      SELECT im.*, p.name AS product_name, sh.name AS source_hub_name, dh.name AS dest_hub_name
      FROM inventory_movements im
      JOIN products p ON im.product_id = p.id
      LEFT JOIN hubs sh ON im.source_hub_id = sh.id
      LEFT JOIN hubs dh ON im.dest_hub_id = dh.id
      WHERE im.product_id = ?
      ORDER BY im.posted_date DESC
    ''', [productId]);
  }

  Future<List<Map<String, Object?>>> fetchPendingSyncOutbox() async {
    return db.query(
      "SELECT * FROM sync_outbox WHERE status = 'pending' ORDER BY created_at ASC",
    );
  }

  Future<void> markOutboxExported(int id) async {
    await db.update(
      'sync_outbox',
      {'status': 'exported', 'exported_at': DateTime.now().toIso8601String()},
      'id = ?',
      [id],
    );
  }
}

