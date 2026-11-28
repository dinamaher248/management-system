// import '../../../../core/database/database_service.dart';

// class TransactionsLocalDataSource {
//   final DatabaseService db;
//   TransactionsLocalDataSource(this.db);

//   Future<int> insertTransaction(Map<String, Object?> values) =>
//       db.insert('transactions', values);

//   Future<List<Map<String, Object?>>> fetchTransactions(
//   int? limit,
//   int? offset,
// ) async {
//   final q = StringBuffer('''
// SELECT
// t.*,
// c.name as customer_name
// FROM transactions t
// LEFT JOIN customers c
// ON c.id = t.customer_id
// ORDER BY t.created_at DESC
// ''');

//   if (limit != null) {
//     q.write(' LIMIT $limit');
//   }

//   if (offset != null) {
//     q.write(' OFFSET $offset');
//   }

//   return db.query(q.toString());
// }
// }
