import '../entities/supplier.dart';

abstract class SuppliersRepository {
  Future<List<Supplier>> getAllSuppliers({bool activeOnly = true});
  Future<Supplier?> getById(int id);
  Future<int> addSupplier(Map<String, Object?> values);
  Future<void> updateSupplier(int id, Map<String, Object?> values);
  Future<void> deactivateSupplier(int id);
  Future<double> getTotalOwed(int supplierId);
}
