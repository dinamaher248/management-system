import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/repositories/payments_repository.dart';
import 'payments_state.dart';

class PaymentsCubit extends Cubit<PaymentsState> {
  final PaymentsRepository _repo;
  PaymentsCubit(this._repo) : super(PaymentsLoading());

  Future<void> load({int limit = 50, int offset = 0}) async {
    emit(PaymentsLoading());
    try {
      final list = await _repo.getPayments(limit: limit, offset: offset);
      final total = await _repo.totalPayments();
      emit(PaymentsLoaded(list, total));
    } catch (e) {
      emit(PaymentsError(e.toString()));
    }
  }

  Future<void> create(Map<String, Object?> values) async {
    emit(PaymentsLoading());
    try {
      await _repo.createPayment(values);
      await load();
    } catch (e) {
      emit(PaymentsError(e.toString()));
    }
  }

  Future<void> update(int id, Map<String, Object?> values) async {
    emit(PaymentsLoading());
    try {
      await _repo.updatePayment(id, values);
      await load();
    } catch (e) {
      emit(PaymentsError(e.toString()));
    }
  }

  Future<void> delete(int id) async {
    emit(PaymentsLoading());
    try {
      await _repo.deletePayment(id);
      await load();
    } catch (e) {
      emit(PaymentsError(e.toString()));
    }
  }
}
