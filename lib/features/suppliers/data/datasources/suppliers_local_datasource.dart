import '../../../../core/database/database_service.dart';

class SuppliersLocalDataSource {
  final DatabaseService db;
  SuppliersLocalDataSource(this.db);

  Future<List<Map<String, Object?>>> fetchAll({bool activeOnly = true}) async {
    final where = activeOnly ? 'WHERE s.is_active = 1' : '';
    return db.query('''
      SELECT
        s.*,
        COALESCE((SELECT SUM(pd.total_amount) FROM purchase_documents pd WHERE pd.supplier_id = s.id), 0) AS total_purchases,
        COALESCE((SELECT SUM(sp.amount) FROM supplier_payments sp WHERE sp.supplier_id = s.id), 0) AS total_paid
      FROM suppliers s
      $where
      ORDER BY s.name
    ''');
  }

  Future<Map<String, Object?>?> fetchById(int id) async {
    final rows = await db.query('SELECT * FROM suppliers WHERE id = ?', [id]);
    return rows.isEmpty ? null : rows.first;
  }

  Future<int> insert(Map<String, Object?> values) =>
      db.insert('suppliers', values);

  Future<int> update(int id, Map<String, Object?> values) =>
      db.update('suppliers', values, 'id = ?', [id]);

  Future<int> deactivate(int id) =>
      db.update('suppliers', {'is_active': 0}, 'id = ?', [id]);

  /// Total amount owed to a supplier =
  ///   opening_balance + SUM(purchase_documents.total_amount) - SUM(supplier_payments.amount)
  Future<double> getTotalOwed(int supplierId) async {
    final rows = await db.query('''
      SELECT
        s.opening_balance,
        COALESCE((SELECT SUM(pd.total_amount) FROM purchase_documents pd WHERE pd.supplier_id = s.id), 0) AS total_purchases,
        COALESCE((SELECT SUM(sp.amount) FROM supplier_payments sp WHERE sp.supplier_id = s.id), 0) AS total_paid
      FROM suppliers s
      WHERE s.id = ?
    ''', [supplierId]);
    if (rows.isEmpty) return 0.0;
    final r = rows.first;
    final opening = (r['opening_balance'] as num?)?.toDouble() ?? 0.0;
    final purchases = (r['total_purchases'] as num?)?.toDouble() ?? 0.0;
    final paid = (r['total_paid'] as num?)?.toDouble() ?? 0.0;
    return opening + purchases - paid;
  }
}

