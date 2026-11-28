import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/repositories/stock_transfers_repository.dart';
import 'transfers_state.dart';

class TransfersCubit extends Cubit<TransfersState> {
  final StockTransfersRepository _repo;
  TransfersCubit(this._repo) : super(const TransfersLoading());

  Future<void> load() async {
    emit(const TransfersLoading());
    try {
      final list = await _repo.getAllTransfers();
      emit(TransfersLoaded(transfers: list));
    } catch (e) {
      emit(TransfersError(e.toString()));
    }
  }

  Future<void> postTransfer({
    required int sourceHubId,
    required int destHubId,
    required int productId,
    required double quantity,
    required String transferDate,
    required int? createdBy,
    String? notes,
  }) async {
    emit(const TransfersLoading());
    try {
      final result = await _repo.postTransfer(
        sourceHubId: sourceHubId,
        destHubId: destHubId,
        productId: productId,
        quantity: quantity,
        transferDate: transferDate,
        createdBy: createdBy,
        notes: notes,
      );
      final list = await _repo.getAllTransfers();
      emit(TransferSuccess(transferRef: result.transferRef, transfers: list));
    } catch (e) {
      emit(TransfersError(e.toString()));
    }
  }

  Future<double> getAvailableStock(int hubId, int productId) =>
      _repo.getAvailableStock(hubId, productId);
}

