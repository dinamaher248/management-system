import '../../../../core/database/database_service.dart';

class InvoicesLocalDataSource {
  final DatabaseService db;
  InvoicesLocalDataSource(this.db);

  Future<int> insertInvoice(Map<String, Object?> values) =>
      db.insertWithConflict('invoices', values);

  Future<List<Map<String, Object?>>> fetchInvoices(
    int? limit,
    int? offset,
  ) async {
    final q = StringBuffer(
      'SELECT i.*, c.name as c_name FROM invoices i '
      'LEFT JOIN customers c ON i.customer_id = c.id '
      'ORDER BY i.created_at DESC',
    );
    if (limit != null) q.write(' LIMIT $limit');
    if (offset != null) q.write(' OFFSET $offset');
    return db.query(q.toString());
  }

  /// جلب فواتير عميل محدد
  Future<List<Map<String, Object?>>> fetchByCustomer(int customerId) async {
    return db.query(
      'SELECT * FROM invoices WHERE customer_id = ? ORDER BY created_at DESC',
      [customerId],
    );
  }

  /// جلب الفواتير غير المدفوعة أو الجزئية
  Future<List<Map<String, Object?>>> fetchUnpaidInvoices() async {
    return db.query(
      "SELECT i.*, c.name as c_name FROM invoices i "
      "LEFT JOIN customers c ON i.customer_id = c.id "
      "WHERE i.status != 'paid' ORDER BY i.created_at DESC",
    );
  }
}
