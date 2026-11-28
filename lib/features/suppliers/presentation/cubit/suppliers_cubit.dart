import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/repositories/suppliers_repository.dart';
import 'suppliers_state.dart';

class SuppliersCubit extends Cubit<SuppliersState> {
  final SuppliersRepository _repo;
  SuppliersCubit(this._repo) : super(const SuppliersLoading());

  Future<void> load({bool activeOnly = true}) async {
    emit(const SuppliersLoading());
    try {
      final list = await _repo.getAllSuppliers(activeOnly: activeOnly);
      emit(SuppliersLoaded(list));
    } catch (e) {
      emit(SuppliersError(e.toString()));
    }
  }

  Future<void> addSupplier(Map<String, Object?> values) async {
    emit(const SuppliersLoading());
    try {
      await _repo.addSupplier({
        ...values,
        'is_active': 1,
        'created_at': DateTime.now().toIso8601String(),
      });
      await load();
    } catch (e) {
      emit(SuppliersError(e.toString()));
    }
  }

  Future<void> updateSupplier(int id, Map<String, Object?> values) async {
    emit(const SuppliersLoading());
    try {
      await _repo.updateSupplier(id, values);
      await load();
    } catch (e) {
      emit(SuppliersError(e.toString()));
    }
  }

  Future<void> deactivateSupplier(int id) async {
    emit(const SuppliersLoading());
    try {
      await _repo.deactivateSupplier(id);
      await load();
    } catch (e) {
      emit(SuppliersError(e.toString()));
    }
  }
}

