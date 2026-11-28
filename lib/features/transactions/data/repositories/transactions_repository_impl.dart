// import '../../../../core/database/database_service.dart';
// import '../../domain/entities/transaction_model.dart';
// import '../../domain/repositories/transactions_repository.dart';
// import '../datasources/transactions_local_datasource.dart';

// class TransactionsRepositoryImpl implements TransactionsRepository {
//   final TransactionsLocalDataSource datasource;
//   final DatabaseService dbService;

//   TransactionsRepositoryImpl(this.datasource, this.dbService);

//   @override
//   Future<void> createTransaction(Map<String, Object?> values) async {
//     final quantity = (values['quantity'] as int?) ?? 0;
//     final type = values['type'] as String;
//     final customerId = values['customer_id'] as int?;

//     if (quantity <= 0) throw Exception('الكمية يجب أن تكون أكبر من صفر');
//     if (customerId == null) throw Exception('يجب تحديد العميل');

//     await dbService.runInTransaction((txn) async {
//       // جلب بيانات المخزون
//       final invRes = await txn.rawQuery('SELECT * FROM inventory LIMIT 1');
//       if (invRes.isEmpty) throw Exception('سجل المخزون غير موجود');
//       final inv = invRes.first;

//       // جلب بيانات العميل
//       final customerRows = await txn.query(
//         'customers',
//         where: 'id = ?',
//         whereArgs: [customerId],
//       );
//       if (customerRows.isEmpty) throw Exception('العميل غير موجود');
//       final customerData = customerRows.first;

//       // تهيئة أرصدة المخزون
//       var warehouse = (inv['warehouse_crates'] as int?) ?? 0;
//       var customerCrates = (inv['customer_crates'] as int?) ?? 0;
//       var damaged = (inv['damaged_crates'] as int?) ?? 0;
//       var lost = (inv['lost_crates'] as int?) ?? 0;

//       // تهيئة أرصدة الأقفاص للعميل
//       int taken = (customerData['crates_taken'] as int?) ?? 0;
//       int returned = (customerData['crates_returned'] as int?) ?? 0;

//       // رصيد الأقفاص الحالي للعميل = الخارج - المرتجع
//       final currentBalance = taken - returned;

//       // تحديث الأرصدة حسب نوع العملية
//       switch (type) {
//         case 'delivery':
//           // صرف أقفاص للعميل: تخرج من المخزن وتُسجّل على العميل
//           if (warehouse < quantity) {
//             throw Exception('المخزن لا يكفي: متاح $warehouse قفص فقط');
//           }
//           warehouse -= quantity; // تنقص من المخزن
//           customerCrates += quantity; // تُضاف لرصيد العملاء
//           taken += quantity; // تُسجّل على العميل كـ "خارجة"
//           break;

//         case 'return':
//           // استرداد أقفاص من العميل: ترجع للمخزن
//           if (quantity > currentBalance) {
//             throw Exception('العميل لديه $currentBalance قفص فقط');
//           }
//           warehouse += quantity; // ترجع للمخزن
//           customerCrates -= quantity; // تُحذف من رصيد العملاء
//           returned += quantity; // تُسجّل على العميل كـ "مرتجعة"
//           break;

//         case 'damaged':
//           // أقفاص تالفة: تُحذف من رصيد العميل وتُضاف للتالف
//           // لا تُضاف لـ returned لأنها لم ترجع سليمة
//           if (quantity > currentBalance) {
//             throw Exception('العميل لديه $currentBalance قفص فقط');
//           }
//           damaged += quantity; // تُضاف للتالف
//           customerCrates -= quantity; // تُحذف من رصيد العملاء
//           // ملاحظة: taken يبقى كما هو لأن الأقفاص التالفة لا "ترجع"
//           // نزيد returned بمقدار الكمية التالفة لتسوية رصيد العميل
//           returned += quantity;
//           break;

//         case 'lost':
//           // أقفاص مفقودة: تُحذف من رصيد العميل وتُضاف للمفقود
//           if (quantity > currentBalance) {
//             throw Exception('العميل لديه $currentBalance قفص فقط');
//           }
//           lost += quantity; // تُضاف للمفقود
//           customerCrates -= quantity; // تُحذف من رصيد العملاء
//           // تسوية رصيد العميل
//           returned += quantity;
//           break;
//       }

//       // تحديث بيانات العميل
//       await txn.update(
//         'customers',
//         {'crates_taken': taken, 'crates_returned': returned},
//         where: 'id = ?',
//         whereArgs: [customerId],
//       );

//       // تحديث المخزون
//       await txn.update(
//         'inventory',
//         {
//           'warehouse_crates': warehouse < 0 ? 0 : warehouse,
//           'customer_crates': customerCrates < 0 ? 0 : customerCrates,
//           'damaged_crates': damaged,
//           'lost_crates': lost,
//           'updated_at': DateTime.now().toIso8601String(),
//         },
//         where: 'id = ?',
//         whereArgs: [inv['id']],
//       );

//       // تسجيل المعاملة
//       await txn.insert('transactions', {
//         ...values,
//         'previous_balance': currentBalance,
//         'new_balance': taken - returned,
//       });

//       // سجل التدقيق
//       await txn.insert('audit_logs', {
//         'user_id': values['created_by'],
//         'action': 'create_transaction',
//         'new_value': values.toString(),
//         'timestamp': DateTime.now().toIso8601String(),
//       });
//     });
//   }

//   @override
//   Future<List<TransactionModel>> getTransactions({
//     int? limit,
//     int? offset,
//   }) async {
//     final rows = await datasource.fetchTransactions(limit, offset);
//     return rows
//         .map(
//           (r) => TransactionModel(
//             id: r['id'] as int,
//             transactionNumber: r['transaction_number'] as String,
//             customerId: r['customer_id'] as int?,
//             customerName: r['customer_name'] as String?,
//             type: r['type'] as String,
//             quantity: r['quantity'] as int,
//             previousBalance: r['previous_balance'] as int,
//             newBalance: r['new_balance'] as int,
//             notes: r['notes'] as String?,
//             createdBy: r['created_by'] as int?,
//             createdAt: r['created_at'] as String,
//           ),
//         )
//         .toList();
//   }
// }
