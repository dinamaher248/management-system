import '../entities/hub.dart';
import '../entities/hub_stock.dart';

abstract class HubsRepository {
  Future<List<Hub>> getAllHubs({bool activeOnly = true});
  Future<Hub?> getById(int id);
  Future<int> addHub(Map<String, Object?> values);
  Future<void> updateHub(int id, Map<String, Object?> values);
  Future<void> deactivateHub(int id);
  Future<List<HubStock>> getHubStockForHub(int hubId);
  Future<List<HubStock>> getAllHubStock();
}
