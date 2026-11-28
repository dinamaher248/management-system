import '../entities/inventory.dart';

abstract class InventoryRepository {
  Future<Inventory?> getInventory();
  Future<void> updateInventory(
    Map<String, Object?> values,
    String where,
    List<Object?> whereArgs,
  );
  Future<void> recalculateCustomerCrates();
}
