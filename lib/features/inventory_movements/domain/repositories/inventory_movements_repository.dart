import '../entities/inventory_movement.dart';

abstract class InventoryMovementsRepository {
  Future<List<InventoryMovement>> getAllMovements({int limit = 200});
  Future<List<InventoryMovement>> getMovementsForProduct(int productId);
  Future<List<Map<String, Object?>>> getPendingSyncOutbox();
  Future<void> markOutboxExported(int id);
}

