import '../../../../core/services/inventory_service.dart';
import '../../domain/entities/stock_transfer.dart';
import '../../domain/repositories/stock_transfers_repository.dart';
import '../datasources/stock_transfers_local_datasource.dart';

class StockTransfersRepositoryImpl implements StockTransfersRepository {
  final StockTransfersLocalDataSource _ds;
  StockTransfersRepositoryImpl(this._ds);

  @override
  Future<List<StockTransfer>> getAllTransfers() async {
    final rows = await _ds.fetchAll();
    return rows.map((r) => StockTransfer.fromMap(Map<String, dynamic>.from(r))).toList();
  }

  @override
  Future<StockTransfer?> getById(int id) async {
    final row = await _ds.fetchById(id);
    if (row == null) return null;
    return StockTransfer.fromMap(Map<String, dynamic>.from(row));
  }

  @override
  Future<List<StockTransfer>> getTransfersForHub(int hubId) async {
    final rows = await _ds.fetchForHub(hubId);
    return rows.map((r) => StockTransfer.fromMap(Map<String, dynamic>.from(r))).toList();
  }

  @override
  Future<StockTransferResult> postTransfer({
    required int sourceHubId,
    required int destHubId,
    required int productId,
    required double quantity,
    required String transferDate,
    required int? createdBy,
    String? notes,
  }) => _ds.postTransfer(
        sourceHubId: sourceHubId,
        destHubId: destHubId,
        productId: productId,
        quantity: quantity,
        transferDate: transferDate,
        createdBy: createdBy,
        notes: notes,
      );

  @override
  Future<double> getAvailableStock(int hubId, int productId) =>
      _ds.getAvailableStock(hubId, productId);
}

