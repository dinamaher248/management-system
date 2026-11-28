import '../../domain/entities/purchase_document.dart';
import '../../domain/entities/purchase_line.dart';
import '../../domain/entities/wac_snapshot.dart';
import '../../domain/repositories/purchases_repository.dart';
import '../datasources/purchases_local_datasource.dart';

class PurchasesRepositoryImpl implements PurchasesRepository {
  final PurchasesLocalDataSource _ds;
  PurchasesRepositoryImpl(this._ds);

  @override
  Future<List<PurchaseDocument>> getAllPurchases() async {
    final rows = await _ds.fetchAll();
    return rows.map((r) => PurchaseDocument.fromMap(Map<String, dynamic>.from(r))).toList();
  }

  @override
  Future<PurchaseDocument?> getById(int id) async {
    final row = await _ds.fetchById(id);
    if (row == null) return null;
    return PurchaseDocument.fromMap(Map<String, dynamic>.from(row));
  }

  @override
  Future<List<PurchaseLine>> getLinesForPurchase(int purchaseId) async {
    final rows = await _ds.fetchLines(purchaseId);
    return rows.map((r) => PurchaseLine.fromMap(Map<String, dynamic>.from(r))).toList();
  }

  @override
  Future<int> createPurchase(
    Map<String, Object?> header,
    List<Map<String, Object?>> lines,
  ) => _ds.createAndPost(header: header, lines: lines);

  @override
  Future<void> addPayment(int purchaseId, double amount) =>
      _ds.addPayment(purchaseId, amount);

  @override
  Future<void> deletePurchase(int id) => _ds.deletePurchase(id);

  @override
  Future<List<WacSnapshot>> getWacHistoryForProduct(int productId) async {
    final rows = await _ds.fetchWacHistory(productId);
    return rows.map((r) => WacSnapshot.fromMap(Map<String, dynamic>.from(r))).toList();
  }
}

