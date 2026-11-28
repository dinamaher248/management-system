import '../../domain/entities/product.dart';
import '../../domain/repositories/products_repository.dart';
import '../datasources/products_local_datasource.dart';

class ProductsRepositoryImpl implements ProductsRepository {
  final ProductsLocalDataSource _ds;
  ProductsRepositoryImpl(this._ds);

  @override
  Future<List<Product>> getAllProducts({bool activeOnly = true}) async {
    final rows = await _ds.fetchAll(activeOnly: activeOnly);
    return rows.map((r) => Product.fromMap(Map<String, dynamic>.from(r))).toList();
  }

  @override
  Future<Product?> getById(int id) async {
    final row = await _ds.fetchById(id);
    if (row == null) return null;
    return Product.fromMap(Map<String, dynamic>.from(row));
  }

  @override
  Future<int> addProduct(Map<String, Object?> values) => _ds.insert(values);

  @override
  Future<void> updateProduct(int id, Map<String, Object?> values) =>
      _ds.update(id, values);

  @override
  Future<void> deactivateProduct(int id) => _ds.deactivate(id);
}

