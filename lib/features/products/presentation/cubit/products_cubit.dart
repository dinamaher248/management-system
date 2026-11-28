import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/repositories/products_repository.dart';
import 'products_state.dart';

class ProductsCubit extends Cubit<ProductsState> {
  final ProductsRepository _repo;
  ProductsCubit(this._repo) : super(const ProductsLoading());

  Future<void> load({bool activeOnly = true}) async {
    emit(const ProductsLoading());
    try {
      final list = await _repo.getAllProducts(activeOnly: activeOnly);
      emit(ProductsLoaded(list));
    } catch (e) {
      emit(ProductsError(e.toString()));
    }
  }

  Future<void> addProduct(Map<String, Object?> values) async {
    emit(const ProductsLoading());
    try {
      await _repo.addProduct({
        ...values,
        'is_active': 1,
        'created_at': DateTime.now().toIso8601String(),
      });
      await load();
    } catch (e) {
      emit(ProductsError(e.toString()));
    }
  }

  Future<void> updateProduct(int id, Map<String, Object?> values) async {
    emit(const ProductsLoading());
    try {
      await _repo.updateProduct(id, values);
      await load();
    } catch (e) {
      emit(ProductsError(e.toString()));
    }
  }

  Future<void> deactivateProduct(int id) async {
    emit(const ProductsLoading());
    try {
      await _repo.deactivateProduct(id);
      await load();
    } catch (e) {
      emit(ProductsError(e.toString()));
    }
  }
}

