import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';
import 'dart:math';
import '../../domain/repositories/supplier_payments_repository.dart';
import 'supplier_payments_state.dart';

class SupplierPaymentsCubit extends Cubit<SupplierPaymentsState> {
  final SupplierPaymentsRepository _repo;
  SupplierPaymentsCubit(this._repo) : super(const SupplierPaymentsLoading());

  Future<void> load() async {
    emit(const SupplierPaymentsLoading());
    try {
      final list = await _repo.getAllPayments();
      emit(SupplierPaymentsLoaded(list));
    } catch (e) {
      emit(SupplierPaymentsError(e.toString()));
    }
  }

  Future<void> loadForSupplier(int supplierId) async {
    emit(const SupplierPaymentsLoading());
    try {
      final list = await _repo.getPaymentsForSupplier(supplierId);
      emit(SupplierPaymentsLoaded(list));
    } catch (e) {
      emit(SupplierPaymentsError(e.toString()));
    }
  }

  Future<void> addPayment(Map<String, Object?> values) async {
    emit(const SupplierPaymentsLoading());
    try {
      final now = DateTime.now();
      final ref = 'SPY_${sha256.convert(utf8.encode('${now.microsecondsSinceEpoch}_${Random().nextInt(9999)}')).toString().substring(0, 12).toUpperCase()}';
      await _repo.addPayment({
        ...values,
        'payment_ref': ref,
        'created_at': now.toIso8601String(),
      });
      await load();
    } catch (e) {
      emit(SupplierPaymentsError(e.toString()));
    }
  }

  Future<void> deletePayment(int id) async {
    emit(const SupplierPaymentsLoading());
    try {
      await _repo.deletePayment(id);
      await load();
    } catch (e) {
      emit(SupplierPaymentsError(e.toString()));
    }
  }
}

