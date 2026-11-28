import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/database/database_service.dart';
import '../../../../core/di/injection.dart' as di;
import '../../domain/repositories/customers_repository.dart';
import 'customers_state.dart';

class CustomersCubit extends Cubit<CustomersState> {
  final CustomersRepository _repo;
  CustomersCubit(this._repo) : super(CustomersLoading());

  Future<void> load() async {
    emit(CustomersLoading());
    try {
      final list = await _repo.getAllCustomers();
      emit(CustomersLoaded(list));
    } catch (e) {
      emit(CustomersError(e.toString()));
    }
  }

  Future<void> updateField(int id, String field, dynamic value) async {
    await _repo.updateField(id, field, value);
    await load();
  }

  Future<void> addCustomer(Map<String, Object?> values) async {
    try {
      await _repo.addCustomer(values);
      await load();
    } catch (e) {
      emit(CustomersError(e.toString()));
    }
  }

  Future<void> updateCustomer(int id, Map<String, Object?> values) async {
    emit(CustomersLoading());
    try {
      await _repo.updateCustomer(id, values);
      await load();
    } catch (e) {
      emit(CustomersError(e.toString()));
    }
  }

  Future<void> deleteCustomer(int id) async {
    emit(CustomersLoading());
    try {
      await _repo.deleteCustomer(id);
      await load();
    } catch (e) {
      emit(CustomersError(e.toString()));
    }
  }

  Future<void> archiveCustomer(int id) async {
    try {
      await _repo.archiveCustomer(id);
      await load();
    } catch (e) {
      emit(CustomersError(e.toString()));
    }
  }

  Future<void> permanentDeleteCustomer(int id) async {
    emit(CustomersLoading());

    try {
      await _repo.permanentDeleteCustomer(id);
      await load();
    } catch (e) {
      emit(CustomersError(e.toString()));
    }
  }

  /// إضافة وجبة جديدة للعميل مع تحديث المخزون وإنشاء فاتورة
  Future<void> addMealForCustomer({
    required int customerId,
    required Map<String, Object?> updateValues,
    required Map<String, dynamic> invoiceData,
    required int cratesDelivered,
    required int cratesReturned,
  }) async {
    emit(CustomersLoading());
    try {
      final db = di.sl<DatabaseService>();

      await db.runInTransaction((txn) async {
        // ── 1. تحديث بيانات العميل ─────────────────────
        await txn.update(
          'customers',
          updateValues,
          where: 'id = ?',
          whereArgs: [customerId],
        );

        // ── 2. جلب اسم العميل للفاتورة ─────────────────
        final custRows = await txn.query(
          'customers',
          where: 'id = ?',
          whereArgs: [customerId],
        );
        final customerName = custRows.isNotEmpty
            ? custRows.first['name'] as String
            : '';

        // ── 3. جلب أرصدة الأقفاص قبل التعديل للفاتورة ─
        final prevCratesTaken =
            (custRows.isNotEmpty
                ? (custRows.first['crates_taken'] as int? ?? 0)
                : 0) -
            cratesDelivered;
        final prevCratesReturned =
            (custRows.isNotEmpty
                ? (custRows.first['crates_returned'] as int? ?? 0)
                : 0) -
            cratesReturned;
        final prevBalance = prevCratesTaken - prevCratesReturned;
        final currentBalance = prevBalance + cratesDelivered - cratesReturned;

        // ── 4. إنشاء فاتورة تلقائياً ─────────────────────
        final invoiceNumber = 'INV${DateTime.now().millisecondsSinceEpoch}';
        await txn.insert('invoices', {
          'invoice_number': invoiceNumber,
          'customer_id': customerId,
          'customer_name': customerName,
          'date': DateTime.now().toIso8601String().substring(0, 10),
          'transaction_type': invoiceData['transaction_type'] ?? 'بيع طماطم',
          'quantity': invoiceData['quantity'] ?? 0,
          'unit_price': invoiceData['unit_price'] ?? 0.0,
          'crates_delivered': cratesDelivered,
          'previous_balance': prevBalance,
          'current_balance': currentBalance,
          'amount': invoiceData['amount'] ?? 0.0,
          'discount': invoiceData['discount'] ?? 0.0,
          'paid_amount': 0.0,
          // المبلغ المتبقي = إجمالي الوجبة (لم يُدفع بعد)
          'remaining_amount': invoiceData['amount'] ?? 0.0,
          'status': 'unpaid',
          'notes': invoiceData['notes'] ?? '',
          'created_at': DateTime.now().toIso8601String(),
        });

        // ── 5. تحديث المخزون ─────────────────────────────
        final invRows = await txn.rawQuery('SELECT * FROM inventory LIMIT 1');
        if (invRows.isNotEmpty) {
          final inv = invRows.first;
          var warehouse = inv['warehouse_crates'] as int? ?? 0;
          var customerCrates = inv['customer_crates'] as int? ?? 0;

          // الأقفاص تخرج من المخزن وتذهب للعميل
          warehouse -= cratesDelivered;
          customerCrates += cratesDelivered;

          // الأقفاص المرتجعة ترجع للمخزن
          warehouse += cratesReturned;
          customerCrates -= cratesReturned;

          await txn.update(
            'inventory',
            {
              // تحديث المخزن (لا يقل عن صفر)
              'warehouse_crates': warehouse < 0 ? 0 : warehouse,
              // تحديث الأقفاص عند العملاء (لا يقل عن صفر)
              'customer_crates': customerCrates < 0 ? 0 : customerCrates,
              'updated_at': DateTime.now().toIso8601String(),
            },
            where: 'id = ?',
            whereArgs: [inv['id']],
          );
        }
      });

      await load();
    } catch (e) {
      emit(CustomersError(e.toString()));
    }
  }
}
