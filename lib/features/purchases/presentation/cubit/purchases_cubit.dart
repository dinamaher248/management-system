import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/repositories/purchases_repository.dart';
import 'purchases_state.dart';

class PurchasesCubit extends Cubit<PurchasesState> {
  final PurchasesRepository _repo;
  PurchasesCubit(this._repo) : super(const PurchasesLoading());

  Future<void> load() async {
    emit(const PurchasesLoading());
    try {
      final list = await _repo.getAllPurchases();
      emit(PurchasesLoaded(purchases: list));
    } catch (e) {
      emit(PurchasesError(e.toString()));
    }
  }

  Future<void> loadLines(int purchaseId) async {
    final current = state;
    try {
      final lines = await _repo.getLinesForPurchase(purchaseId);
      if (current is PurchasesLoaded) {
        emit(current.copyWith(
          selectedLines: lines,
          selectedPurchaseId: purchaseId,
        ));
      }
    } catch (e) {
      emit(PurchasesError(e.toString()));
    }
  }

  Future<void> createPurchase(
    Map<String, Object?> header,
    List<Map<String, Object?>> lines,
  ) async {
    emit(const PurchasesLoading());
    try {
      await _repo.createPurchase(header, lines);
      await load();
    } catch (e) {
      emit(PurchasesError(e.toString()));
    }
  }

  Future<void> addPayment(int purchaseId, double amount) async {
    try {
      await _repo.addPayment(purchaseId, amount);
      await load();
    } catch (e) {
      emit(PurchasesError(e.toString()));
    }
  }

  Future<void> deletePurchase(int id) async {
    emit(const PurchasesLoading());
    try {
      await _repo.deletePurchase(id);
      await load();
    } catch (e) {
      emit(PurchasesError(e.toString()));
    }
  }
}

