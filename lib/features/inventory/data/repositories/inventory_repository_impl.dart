import '../../domain/entities/inventory.dart';
import '../../domain/repositories/inventory_repository.dart';
import '../datasources/inventory_local_datasource.dart';

class InventoryRepositoryImpl implements InventoryRepository {
  final InventoryLocalDataSource datasource;
  InventoryRepositoryImpl(this.datasource);

  @override
  Future<Inventory?> getInventory() => datasource.getInventory();

  @override
  Future<void> updateInventory(
    Map<String, Object?> values,
    String where,
    List<Object?> whereArgs,
  ) async {
    await datasource.update(values, where, whereArgs);
    try {
      await datasource.db.insert('audit_logs', {
        'user_id': null,
        'action': 'update_inventory',
        'old_value': null,
        'new_value': values.toString(),
        'timestamp': DateTime.now().toIso8601String(),
      });
    } catch (_) {}
  }

  @override
  Future<void> recalculateCustomerCrates() async {
    // نفس منطق DatabaseService.recalculateCustomerCrates لكن من خلال الـ datasource
    final rows = await datasource.db.query('''
    SELECT COALESCE(SUM(opening_crates + crates_taken - crates_returned), 0) as total
    FROM customers
    WHERE is_archived = 0
  ''');

    final customerCrates = (rows.first['total'] as num?)?.toInt() ?? 0;

    final inv = await getInventory();
    if (inv == null) return;

    // إعادة حساب المخزن أيضاً بنفس المنطق الصحيح (مع خصم التالف والمفقود)
    final warehouse =
        inv.totalCratesOwned -
        customerCrates -
        inv.damagedCrates -
        inv.lostCrates;

    await updateInventory(
      {
        'customer_crates': customerCrates,
        'warehouse_crates': warehouse < 0 ? 0 : warehouse,
        'updated_at': DateTime.now().toIso8601String(),
      },
      'id = ?',
      [inv.id],
    );
  }

  /// تطبيق عملية على المخزون مع إعادة الحساب الكاملة
  Future<void> applyTransaction(String type, int quantity) async {
    final inv = await getInventory();
    if (inv == null) throw Exception('سجل المخزون غير موجود');

    var warehouse = inv.warehouseCrates;
    var customer = inv.customerCrates;
    var damaged = inv.damagedCrates;
    var lost = inv.lostCrates;

    switch (type) {
      case 'delivery':
        // تسليم أقفاص للعميل: تخرج من المخزن وتذهب للعميل
        warehouse -= quantity;
        customer += quantity;
        break;
      case 'return':
        // استرداد أقفاص من العميل: تعود للمخزن
        warehouse += quantity;
        customer -= quantity;
        break;
      case 'damaged':
        // أقفاص تالفة: تُحذف من رصيد العميل وتُضاف للتالف
        damaged += quantity;
        customer -= quantity;
        break;
      case 'lost':
        // أقفاص مفقودة: تُحذف من رصيد العميل وتُضاف للمفقود
        lost += quantity;
        customer -= quantity;
        break;
    }

    await updateInventory(
      {
        // ضمان عدم انخفاض القيم تحت الصفر
        'warehouse_crates': warehouse < 0 ? 0 : warehouse,
        'customer_crates': customer < 0 ? 0 : customer,
        'damaged_crates': damaged < 0 ? 0 : damaged,
        'lost_crates': lost < 0 ? 0 : lost,
        'updated_at': DateTime.now().toIso8601String(),
      },
      'id = ?',
      [inv.id],
    );
  }

  /// إعادة حساب المخزن تلقائياً من قاعدة البيانات
  /// warehouse = total - customer - damaged - lost
  Future<void> recalculateWarehouse() async {
    final inv = await getInventory();
    if (inv == null) return;

    // الأقفاص المتاحة في المخزن = الكل - عند العملاء - تالف - مفقود
    final warehouse =
        inv.totalCratesOwned -
        inv.customerCrates -
        inv.damagedCrates -
        inv.lostCrates;

    await updateInventory(
      {
        'warehouse_crates': warehouse < 0 ? 0 : warehouse,
        'updated_at': DateTime.now().toIso8601String(),
      },
      'id = ?',
      [inv.id],
    );
  }
}
