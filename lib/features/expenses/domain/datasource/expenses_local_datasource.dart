import '../../../../core/database/database_service.dart';
import '../../data/entity/expense.dart';

class ExpensesLocalDataSource {
  final DatabaseService db;
  ExpensesLocalDataSource(this.db);

  /// جلب كل المصاريف مرتبة من الأحدث للأقدم
  Future<List<Expense>> fetchAll() async {
    final rows = await db.query(
      'SELECT * FROM expenses ORDER BY date DESC, created_at DESC',
    );
    return rows.map(_fromRow).toList();
  }

  /// إضافة مصروف جديد
  Future<int> insert(Map<String, Object?> values) =>
      db.insert('expenses', values);

  /// تعديل مصروف
  Future<int> update(int id, Map<String, Object?> values) =>
      db.update('expenses', values, 'id = ?', [id]);

  /// حذف مصروف
  Future<int> delete(int id) => db.delete('expenses', 'id = ?', [id]);

  /// إجمالي المصاريف الكلي = مجموع كل المبالغ
  Future<double> sumExpenses() async {
    final rows = await db.query(
      'SELECT COALESCE(SUM(amount), 0) AS s FROM expenses',
    );
    if (rows.isEmpty) return 0.0;
    final v = rows.first['s'];
    if (v == null) return 0.0;
    if (v is int) return v.toDouble();
    return (v as num).toDouble();
  }

  /// تحويل صف قاعدة البيانات إلى Expense entity
  Expense _fromRow(Map<String, Object?> r) => Expense(
    id: r['id'] as int,
    amount: (r['amount'] as num).toDouble(),
    description: r['description'] as String,
    date: r['date'] as String,
    category: r['category'] as String?,
    createdAt: r['created_at'] as String,
    relatedBillInvoiceId: r['related_bill_invoice_id'] as int?, // ← جديد
  );
}
