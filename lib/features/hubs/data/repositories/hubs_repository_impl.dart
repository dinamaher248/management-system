import '../../domain/entities/hub.dart';
import '../../domain/entities/hub_stock.dart';
import '../../domain/repositories/hubs_repository.dart';
import '../datasources/hubs_local_datasource.dart';

class HubsRepositoryImpl implements HubsRepository {
  final HubsLocalDataSource _ds;
  HubsRepositoryImpl(this._ds);

  @override
  Future<List<Hub>> getAllHubs({bool activeOnly = true}) async {
    final rows = await _ds.fetchAll(activeOnly: activeOnly);
    return rows.map((r) => Hub.fromMap(Map<String, dynamic>.from(r))).toList();
  }

  @override
  Future<Hub?> getById(int id) async {
    final row = await _ds.fetchById(id);
    if (row == null) return null;
    return Hub.fromMap(Map<String, dynamic>.from(row));
  }

  @override
  Future<int> addHub(Map<String, Object?> values) => _ds.insert(values);

  @override
  Future<void> updateHub(int id, Map<String, Object?> values) =>
      _ds.update(id, values);

  @override
  Future<void> deactivateHub(int id) => _ds.deactivate(id);

  @override
  Future<List<HubStock>> getHubStockForHub(int hubId) async {
    final rows = await _ds.fetchHubStockForHub(hubId);
    return rows.map((r) => HubStock.fromMap(Map<String, dynamic>.from(r))).toList();
  }

  @override
  Future<List<HubStock>> getAllHubStock() async {
    final rows = await _ds.fetchAllHubStock();
    return rows.map((r) => HubStock.fromMap(Map<String, dynamic>.from(r))).toList();
  }
}

