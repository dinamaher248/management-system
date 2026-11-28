import '../entities/purchase_document.dart';
import '../entities/purchase_line.dart';
import '../entities/wac_snapshot.dart';

abstract class PurchasesRepository {
  Future<List<PurchaseDocument>> getAllPurchases();
  Future<PurchaseDocument?> getById(int id);
  Future<List<PurchaseLine>> getLinesForPurchase(int purchaseId);
  Future<int> createPurchase(
    Map<String, Object?> header,
    List<Map<String, Object?>> lines,
  );
  Future<void> addPayment(int purchaseId, double amount);
  Future<void> deletePurchase(int id);
  Future<List<WacSnapshot>> getWacHistoryForProduct(int productId);
}
