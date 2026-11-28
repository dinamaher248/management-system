import '../../../../core/database/database_service.dart';

class BillInvoicesLocalDataSource {
  final DatabaseService db;
  BillInvoicesLocalDataSource(this.db);

  /// إنشاء جدول bill_invoices إن لم يكن موجوداً
  Future<void> ensureTable() async {
    await db.query('''
      CREATE TABLE IF NOT EXISTS bill_invoices (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        invoice_number TEXT NOT NULL UNIQUE,
        invoice_type TEXT NOT NULL DEFAULT 'outgoing',
        customer_name TEXT NOT NULL DEFAULT '',
        gross_total REAL NOT NULL DEFAULT 0,
        nowlon REAL NOT NULL DEFAULT 0,
        heba REAL NOT NULL DEFAULT 0,
        commission REAL NOT NULL DEFAULT 0,
        workers REAL NOT NULL DEFAULT 0,
        net_total REAL NOT NULL DEFAULT 0,
        invoice_date TEXT NOT NULL,
        items_summary TEXT,
        created_at TEXT NOT NULL
      )
    ''');
  }

  Future<int> insert(Map<String, Object?> values) =>
      db.insert('bill_invoices', values);

  Future<List<Map<String, Object?>>> fetchAll() =>
      db.query('SELECT * FROM bill_invoices ORDER BY created_at DESC');

  Future<List<Map<String, Object?>>> fetchByType(String type) => db.query(
    'SELECT * FROM bill_invoices WHERE invoice_type = ? ORDER BY created_at DESC',
    [type],
  );

  /// حذف الفاتورة + المصروف المرتبط بها في expenses (إن وُجد)
  /// كل العملية داخل transaction واحدة لضمان الاتساق
  Future<void> deleteWithRelatedExpense(int id) async {
    await db.runInTransaction((txn) async {
      // 1. حذف المصاريف المرتبطة بهذه الفاتورة من جدول expenses
      await txn.delete(
        'expenses',
        where: 'related_bill_invoice_id = ?',
        whereArgs: [id],
      );
      // 2. حذف الفاتورة نفسها من bill_invoices
      await txn.delete('bill_invoices', where: 'id = ?', whereArgs: [id]);
    });
  }

  /// حذف الفاتورة فقط بدون المصاريف (احتياطي — نادر الاستخدام)
  Future<int> delete(int id) => db.delete('bill_invoices', 'id = ?', [id]);

  /// KPI: إجمالي الوارد
  Future<double> sumIncoming() async {
    final rows = await db.query(
      "SELECT COALESCE(SUM(net_total),0) AS s FROM bill_invoices WHERE invoice_type='incoming'",
    );
    return (rows.first['s'] as num?)?.toDouble() ?? 0.0;
  }

  /// KPI: إجمالي الصادر
  Future<double> sumOutgoing() async {
    final rows = await db.query(
      "SELECT COALESCE(SUM(net_total),0) AS s FROM bill_invoices WHERE invoice_type='outgoing'",
    );
    return (rows.first['s'] as num?)?.toDouble() ?? 0.0;
  }

  /// KPI: عدد فواتير اليوم
  Future<int> countToday() async {
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final rows = await db.query(
      "SELECT COUNT(*) AS c FROM bill_invoices WHERE invoice_date = ?",
      [today],
    );
    return (rows.first['c'] as int?) ?? 0;
  }

  /// جلب فاتورة واحدة بالـ id
  Future<Map<String, Object?>?> fetchById(int id) async {
    final rows = await db.query('SELECT * FROM bill_invoices WHERE id = ?', [
      id,
    ]);
    return rows.isEmpty ? null : rows.first;
  }

  /// تعديل فاتورة موجودة
  Future<int> update(int id, Map<String, Object?> values) =>
      db.update('bill_invoices', values, 'id = ?', [id]);
}
