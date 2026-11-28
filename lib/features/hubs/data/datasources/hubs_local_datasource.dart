import '../../../../core/database/database_service.dart';

class HubsLocalDataSource {
  final DatabaseService db;
  HubsLocalDataSource(this.db);

  Future<List<Map<String, Object?>>> fetchAll({bool activeOnly = true}) async {
    final where = activeOnly ? 'WHERE h.is_active = 1' : '';
    return db.query('SELECT * FROM hubs h $where ORDER BY hub_type, name');
  }

  Future<Map<String, Object?>?> fetchById(int id) async {
    final rows = await db.query('SELECT * FROM hubs WHERE id = ?', [id]);
    return rows.isEmpty ? null : rows.first;
  }

  Future<int> insert(Map<String, Object?> values) =>
      db.insert('hubs', values);

  Future<int> update(int id, Map<String, Object?> values) =>
      db.update('hubs', values, 'id = ?', [id]);

  Future<int> deactivate(int id) =>
      db.update('hubs', {'is_active': 0}, 'id = ?', [id]);

  /// All hub_stock rows for a specific hub with product + WAC info.
  Future<List<Map<String, Object?>>> fetchHubStockForHub(int hubId) async {
    return db.query('''
      SELECT
        hs.*,
        p.name AS product_name,
        p.unit AS product_unit,
        h.name AS hub_name,
        pw.current_wac
      FROM hub_stock hs
      JOIN products p ON hs.product_id = p.id
      JOIN hubs h ON hs.hub_id = h.id
      LEFT JOIN product_wac pw ON pw.product_id = hs.product_id
      WHERE hs.hub_id = ?
      ORDER BY p.name
    ''', [hubId]);
  }

  /// All hub_stock rows across all hubs.
  Future<List<Map<String, Object?>>> fetchAllHubStock() async {
    return db.query('''
      SELECT
        hs.*,
        p.name AS product_name,
        p.unit AS product_unit,
        h.name AS hub_name,
        h.hub_type,
        pw.current_wac
      FROM hub_stock hs
      JOIN products p ON hs.product_id = p.id
      JOIN hubs h ON hs.hub_id = h.id
      LEFT JOIN product_wac pw ON pw.product_id = hs.product_id
      WHERE h.is_active = 1
      ORDER BY h.hub_type DESC, h.name, p.name
    ''');
  }
}

