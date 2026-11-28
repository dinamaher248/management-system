import '../../../../core/database/database_service.dart';
import '../../domain/entities/customer.dart';

class CustomersLocalDataSource {
  final DatabaseService db;
  CustomersLocalDataSource(this.db);

  Future<List<Customer>> getAll() async {
    final res = await db.query(
      'SELECT * FROM customers WHERE is_archived = 0 ORDER BY created_at DESC',
    );

    final cratePrice = await db.getEmptyCratePrice();
    return res
        .map(
          (r) => Customer(
            id: r['id'] as int,
            name: r['name'] as String,
            phone: r['phone'] as String?,
            address: r['address'] as String?,
            notes: r['notes'] as String?,
            createdAt: r['created_at'] as String,
            tomatoQuantity: (r['tomato_quantity'] as num?)?.toDouble() ?? 0.0,
            tomatoAmount: (r['tomato_amount'] as num?)?.toDouble() ?? 0.0,
            cratesTaken: r['crates_taken'] as int? ?? 0,
            cratesReturned: r['crates_returned'] as int? ?? 0,
            paidAmount: (r['paid_amount'] as num?)?.toDouble() ?? 0.0,
            openingTomatoDebt:
                (r['opening_tomato_debt'] as num?)?.toDouble() ?? 0,
            openingCrates: r['opening_crates'] as int? ?? 0,
            openingDepositPaid:
                (r['opening_deposit_paid'] as num?)?.toDouble() ?? 0,
            // إجمالي رهون الأقفاص المصروفة للعميل
            depositPaid: (r['deposit_paid'] as num?)?.toDouble() ?? 0.0,
            depositReceived: (r['deposit_received'] as num?)?.toDouble() ?? 0,
            cratePrice: cratePrice,
          ),
        )
        .toList();
  }

  Future<Customer?> getById(int id) async {
    final res = await db.query('SELECT * FROM customers WHERE id = ?', [id]);
    if (res.isEmpty) return null;
    final cratePrice = await db.getEmptyCratePrice();
    final r = res.first;
    return Customer(
      id: r['id'] as int,
      name: r['name'] as String,
      phone: r['phone'] as String?,
      address: r['address'] as String?,
      notes: r['notes'] as String?,
      createdAt: r['created_at'] as String,
      openingTomatoDebt: (r['opening_tomato_debt'] as num?)?.toDouble() ?? 0,
      openingCrates: r['opening_crates'] as int? ?? 0,
      openingDepositPaid: (r['opening_deposit_paid'] as num?)?.toDouble() ?? 0,
      tomatoQuantity: (r['tomato_quantity'] as num?)?.toDouble() ?? 0.0,
      tomatoAmount: (r['tomato_amount'] as num?)?.toDouble() ?? 0.0,
      cratesTaken: r['crates_taken'] as int? ?? 0,
      cratesReturned: r['crates_returned'] as int? ?? 0,
      paidAmount: (r['paid_amount'] as num?)?.toDouble() ?? 0.0,
      depositPaid: (r['deposit_paid'] as num?)?.toDouble() ?? 0.0,
      depositReceived: (r['deposit_received'] as num?)?.toDouble() ?? 0.0,
      cratePrice: cratePrice,
    );
  }

  Future<int> insert(Map<String, Object?> values) =>
      db.insert('customers', values);

  Future<List<Map<String, Object?>>> fetchIdNamePairs() async {
    final rows = await db.query('SELECT id, name FROM customers ORDER BY name');
    return rows;
  }

  /// حساب إجمالي الأقفاص المتبقية عند جميع العملاء
  /// = مجموع (crates_taken - crates_returned) لكل العملاء
  Future<int> getTotalRemainingCrates() async {
    final result = await db.query('''
    SELECT
      COALESCE(SUM(crates_taken - crates_returned), 0) as total
    FROM customers
  ''');
    return (result.first['total'] as int?) ?? 0;
  }

  /// جلب كل العمليات المرتبطة بعميل معين مرتبة من الأحدث للأقدم
  /// بيجمع من: audit_logs + payments + invoices
  Future<List<Map<String, Object?>>> getCustomerActivity(int customerId) async {
    // ── بيانات الافتتاح من جدول customers نفسه ──
    final customerRow = await db.query('SELECT * FROM customers WHERE id = ?', [
      customerId,
    ]);

    final List<Map<String, Object?>> openingRows = [];
    if (customerRow.isNotEmpty) {
      final c = customerRow.first;
      final openingDebt = (c['opening_tomato_debt'] as num?)?.toDouble() ?? 0;
      final openingCrates = (c['opening_crates'] as num?)?.toInt() ?? 0;
      final openingDepositPaid =
          (c['opening_deposit_paid'] as num?)?.toDouble() ?? 0;
      final createdAt = c['created_at'] as String? ?? '';
      final name = c['name'] as String? ?? '';
      final phone = c['phone'] as String? ?? '';
      final address = c['address'] as String? ?? '';

      // سطر إضافة العميل دايماً بيظهر
      openingRows.add({
        'source': 'opening',
        'action': 'create_customer',
        'created_at': createdAt,
        'customer_name': name,
        'customer_phone': phone,
        'customer_address': address,
        'opening_debt': openingDebt,
        'opening_crates': openingCrates,
        'opening_deposit_paid': openingDepositPaid,
        // التفاصيل كاملة
        'new_value': [
          if (openingDebt > 0)
            'مديونية سابقة: ${openingDebt.toStringAsFixed(0)} ج',
          if (openingCrates > 0) 'أقفاص سابقة: $openingCrates قفص',
          if (openingDepositPaid > 0)
            'رهن سابق مصروف: ${openingDepositPaid.toStringAsFixed(0)} ج',
          if (openingDebt == 0 && openingCrates == 0)
            'عميل جديد بدون رصيد سابق',
        ].join(' | '),
        'old_value': null,
      });
    }
    //     // ── العمليات من audit_logs (إضافة عميل + تعديل + وجبات) ──
    //     final auditRows = await db.query('''
    //   SELECT
    //     'audit' as source,
    //     action,
    //     new_value,
    //     old_value,
    //     timestamp as created_at
    //   FROM audit_logs
    //   WHERE new_value LIKE '%customer_id: $customerId%'
    //      OR new_value LIKE '%id: $customerId%'
    //      OR (action = 'create_customer' AND new_value LIKE '%$customerId%')
    //   ORDER BY timestamp DESC
    // ''');

    // ── المدفوعات والعمليات من جدول payments ──
    final paymentRows = await db.query(
      '''
    SELECT
      'payment' as source,
      type as action,
      amount as new_value,
      notes as old_value,
      created_at
    FROM payments
    WHERE customer_id = ?
    ORDER BY created_at DESC
  ''',
      [customerId],
    );

    // ── الوجبات من جدول invoices ──
    final invoiceRows = await db.query(
      '''
    SELECT
      'invoice' as source,
      transaction_type as action,
      amount as new_value,
      notes as old_value,
      created_at,
      quantity,
      unit_price,
      crates_delivered
    FROM invoices
    WHERE customer_id = ?
    ORDER BY created_at DESC
  ''',
      [customerId],
    );

    // دمج الكل وترتيب بالتاريخ
    final all = [...openingRows, ...paymentRows, ...invoiceRows];

    all.sort((a, b) {
      final ta =
          DateTime.tryParse(a['created_at'] as String? ?? '') ?? DateTime(2000);
      final tb =
          DateTime.tryParse(b['created_at'] as String? ?? '') ?? DateTime(2000);
      return tb.compareTo(ta); // الأحدث أولاً
    });

    return all;
  }
}
