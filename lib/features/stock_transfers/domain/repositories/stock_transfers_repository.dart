import '../../../../core/services/inventory_service.dart';
import '../entities/stock_transfer.dart';

abstract class StockTransfersRepository {
  Future<List<StockTransfer>> getAllTransfers();
  Future<StockTransfer?> getById(int id);
  Future<List<StockTransfer>> getTransfersForHub(int hubId);
  Future<StockTransferResult> postTransfer({
    required int sourceHubId,
    required int destHubId,
    required int productId,
    required double quantity,
    required String transferDate,
    required int? createdBy,
    String? notes,
  });
  Future<double> getAvailableStock(int hubId, int productId);
}
