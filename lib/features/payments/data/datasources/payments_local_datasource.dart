import '../../../../core/database/database_service.dart';

class PaymentsLocalDataSource {
  final DatabaseService db;
  PaymentsLocalDataSource(this.db);

  Future<int> insertPayment(Map<String, Object?> values) =>
      db.insert('payments', values);

  Future<int> updatePayment(int id, Map<String, Object?> values) =>
      db.update('payments', values, 'id = ?', [id]);

  Future<int> deletePayment(int id) => db.delete('payments', 'id = ?', [id]);

  // FIX: أضف JOIN مع customers عشان تجيب customer_name
  Future<List<Map<String, Object?>>> fetchPayments(
    int? limit,
    int? offset,
  ) async {
    final q = StringBuffer('''
      SELECT 
        p.*,
        c.name as customer_name
      FROM payments p
      LEFT JOIN customers c ON p.customer_id = c.id
      ORDER BY p.created_at DESC
    ''');
    if (limit != null) q.write(' LIMIT $limit');
    if (offset != null) q.write(' OFFSET $offset');
    return db.query(q.toString());
  }

  // جلب payments حسب النوع
  Future<List<Map<String, Object?>>> fetchPaymentsByType(
    String type, {
    int? limit,
    int? offset,
  }) async {
    final q = StringBuffer('''
      SELECT 
        p.*,
        c.name as customer_name
      FROM payments p
      LEFT JOIN customers c ON p.customer_id = c.id
      WHERE p.type = ?
      ORDER BY p.created_at DESC
    ''');
    if (limit != null) q.write(' LIMIT $limit');
    if (offset != null) q.write(' OFFSET $offset');
    return db.query(q.toString(), [type]);
  }

  Future<double> sumPayments() async {
    final rows = await db.query(
      "SELECT SUM(amount) as s FROM payments WHERE type = 'collect'",
    );
    if (rows.isEmpty) return 0.0;
    final v = rows.first['s'];
    if (v == null) return 0.0;
    if (v is int) return v.toDouble();
    return v as double;
  }
}
