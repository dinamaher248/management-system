import '../../../../core/di/injection.dart' as di;
import '../../../../core/services/audit_service.dart';
import '../../domain/entities/customer.dart';
import '../../domain/repositories/customers_repository.dart';
import '../datasources/customers_local_datasource.dart';

class CustomersRepositoryImpl implements CustomersRepository {
  final CustomersLocalDataSource datasource;
  CustomersRepositoryImpl(this.datasource);

  @override
  Future<int> addCustomer(Map<String, Object?> values) =>
      datasource.insert(values).then((id) async {
        await _syncInventoryCustomerCrates();
        final audit = di.sl<AuditService>();
        await audit.log(action: 'create_customer', newValue: values.toString());

        return id;
      });

  @override
  Future<List<Customer>> getAllCustomers() => datasource.getAll();
  @override
  Future<Customer?> getCustomerById(int id) => datasource.getById(id);
  @override
  Future<int> updateCustomer(int id, Map<String, Object?> values) async {
    final res = await datasource.db.update('customers', values, 'id = ?', [id]);
    await _syncInventoryCustomerCrates();

    final audit = di.sl<AuditService>();
    await audit.log(action: 'update_customer', newValue: values.toString());
    return res;
  }

  @override
  Future<int> deleteCustomer(int id) async {
    final res = await datasource.db.delete('customers', 'id = ?', [id]);
    await _syncInventoryCustomerCrates();
    final audit = di.sl<AuditService>();
    await audit.log(action: 'delete_customer', newValue: 'id:$id');
    return res;
  }

  @override
  Future<void> permanentDeleteCustomer(int customerId) async {
    await datasource.db.runInTransaction((txn) async {
      await txn.delete(
        'payments',
        where: 'customer_id = ?',
        whereArgs: [customerId],
      );

      await txn.delete(
        'invoices',
        where: 'customer_id = ?',
        whereArgs: [customerId],
      );

      await txn.delete(
        'transactions',
        where: 'customer_id = ?',
        whereArgs: [customerId],
      );

      await txn.delete('customers', where: 'id = ?', whereArgs: [customerId]);
    });

    await _syncInventoryCustomerCrates();
  }

  @override
  Future<int> getTotalRemainingCrates() {
    return datasource.getTotalRemainingCrates();
  }

  @override
  Future<void> updateField(int id, String field, dynamic value) async {
    await datasource.db.update('customers', {field: value}, 'id = ?', [id]);
    await _syncInventoryCustomerCrates();
  }

  /// مزامنة جدول المخزون: تحديث customer_crates بالقيمة الفعلية
  /// المحسوبة من جدول customers
  Future<void> _syncInventoryCustomerCrates() async {
    // حساب إجمالي الأقفاص الموجودة عند العملاء من جدول customers
    final totalAtCustomers = await datasource.getTotalRemainingCrates();

    // جلب بيانات المخزون الحالية
    final invRows = await datasource.db.query(
      'SELECT * FROM inventory LIMIT 1',
    );
    if (invRows.isEmpty) return;

    final inv = invRows.first;
    final totalOwned = inv['total_crates_owned'] as int? ?? 0;
    final damaged = inv['damaged_crates'] as int? ?? 0;
    final lost = inv['lost_crates'] as int? ?? 0;

    // حساب الأقفاص في المخزن = الإجمالي - عند العملاء - التالف - المفقود
    final warehouseCrates = totalOwned - totalAtCustomers - damaged - lost;

    await datasource.db.update(
      'inventory',
      {
        // تحديث عدد الأقفاص عند العملاء
        'customer_crates': totalAtCustomers,
        // تحديث عدد الأقفاص في المخزن (لا يقل عن صفر)
        'warehouse_crates': warehouseCrates < 0 ? 0 : warehouseCrates,
        'updated_at': DateTime.now().toIso8601String(),
      },
      'id = ?',
      [1],
    );
  }

  @override
  Future<void> archiveCustomer(int id) async {
    await datasource.db.update('customers', {'is_archived': 1}, 'id = ?', [id]);

    final audit = di.sl<AuditService>();

    await audit.log(action: 'archive_customer', newValue: 'id:$id');
  }
}
