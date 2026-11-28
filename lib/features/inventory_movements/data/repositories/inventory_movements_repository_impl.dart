import '../../domain/entities/inventory_movement.dart';
import '../../domain/repositories/inventory_movements_repository.dart';
import '../datasources/movements_local_datasource.dart';

class InventoryMovementsRepositoryImpl implements InventoryMovementsRepository {
  final MovementsLocalDataSource _ds;
  InventoryMovementsRepositoryImpl(this._ds);

  @override
  Future<List<InventoryMovement>> getAllMovements({int limit = 200}) async {
    final rows = await _ds.fetchAll(limit: limit);
    return rows.map((r) => InventoryMovement.fromMap(Map<String, dynamic>.from(r))).toList();
  }

  @override
  Future<List<InventoryMovement>> getMovementsForProduct(int productId) async {
    final rows = await _ds.fetchForProduct(productId);
    return rows.map((r) => InventoryMovement.fromMap(Map<String, dynamic>.from(r))).toList();
  }

  @override
  Future<List<Map<String, Object?>>> getPendingSyncOutbox() =>
      _ds.fetchPendingSyncOutbox();

  @override
  Future<void> markOutboxExported(int id) => _ds.markOutboxExported(id);
}

