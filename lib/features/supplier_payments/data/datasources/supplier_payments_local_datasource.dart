import '../../../../core/database/database_service.dart';

class SupplierPaymentsLocalDataSource {
  final DatabaseService db;
  SupplierPaymentsLocalDataSource(this.db);

  Future<List<Map<String, Object?>>> fetchAll() async {
    return db.query('''
      SELECT sp.*, s.name AS supplier_name, pd.document_number AS purchase_number
      FROM supplier_payments sp
      JOIN suppliers s ON sp.supplier_id = s.id
      LEFT JOIN purchase_documents pd ON sp.purchase_id = pd.id
      ORDER BY sp.payment_date DESC, sp.created_at DESC
    ''');
  }

  Future<List<Map<String, Object?>>> fetchForSupplier(int supplierId) async {
    return db.query('''
      SELECT sp.*, s.name AS supplier_name, pd.document_number AS purchase_number
      FROM supplier_payments sp
      JOIN suppliers s ON sp.supplier_id = s.id
      LEFT JOIN purchase_documents pd ON sp.purchase_id = pd.id
      WHERE sp.supplier_id = ?
      ORDER BY sp.payment_date DESC
    ''', [supplierId]);
  }

  Future<int> insert(Map<String, Object?> values) =>
      db.insert('supplier_payments', values);

  Future<int> delete(int id) =>
      db.delete('supplier_payments', 'id = ?', [id]);

  Future<double> totalPaidToSupplier(int supplierId) async {
    final rows = await db.query(
      'SELECT COALESCE(SUM(amount), 0) AS s FROM supplier_payments WHERE supplier_id = ?',
      [supplierId],
    );
    return (rows.first['s'] as num?)?.toDouble() ?? 0.0;
  }
}

