import '../../../../core/database/database_service.dart';
import '../../domain/entities/inventory.dart';

class InventoryLocalDataSource {
  final DatabaseService db;
  InventoryLocalDataSource(this.db);

  Future<Inventory?> getInventory() async {
    final res = await db.query('SELECT * FROM inventory LIMIT 1');
    if (res.isEmpty) return null;
    final r = res.first;
    return Inventory(
      id: r['id'] as int,
      totalCratesOwned: r['total_crates_owned'] as int,
      warehouseCrates: r['warehouse_crates'] as int,
      customerCrates: r['customer_crates'] as int,
      damagedCrates: r['damaged_crates'] as int,
      lostCrates: r['lost_crates'] as int,
      updatedAt: r['updated_at'] as String,
    );
  }

  Future<int> update(
    Map<String, Object?> values,
    String where,
    List<Object?> whereArgs,
  ) => db.update('inventory', values, where, whereArgs);
}
