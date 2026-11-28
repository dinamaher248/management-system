import '../entities/product.dart';

abstract class ProductsRepository {
  Future<List<Product>> getAllProducts({bool activeOnly = true});
  Future<Product?> getById(int id);
  Future<int> addProduct(Map<String, Object?> values);
  Future<void> updateProduct(int id, Map<String, Object?> values);
  Future<void> deactivateProduct(int id);
}
