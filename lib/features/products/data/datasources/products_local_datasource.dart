import '../../../../core/database/database_service.dart';

class ProductsLocalDataSource {
  final DatabaseService db;
  ProductsLocalDataSource(this.db);

  Future<List<Map<String, Object?>>> fetchAll({bool activeOnly = true}) async {
    final where = activeOnly ? 'WHERE is_active = 1' : '';
    return db.query('SELECT * FROM products $where ORDER BY name');
  }

  Future<Map<String, Object?>?> fetchById(int id) async {
    final rows = await db.query('SELECT * FROM products WHERE id = ?', [id]);
    return rows.isEmpty ? null : rows.first;
  }

  Future<int> insert(Map<String, Object?> values) =>
      db.insert('products', values);

  Future<int> update(int id, Map<String, Object?> values) =>
      db.update('products', values, 'id = ?', [id]);

  Future<int> deactivate(int id) =>
      db.update('products', {'is_active': 0}, 'id = ?', [id]);
}

