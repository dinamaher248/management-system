import '../../domain/entities/supplier.dart';
import '../../domain/repositories/suppliers_repository.dart';
import '../datasources/suppliers_local_datasource.dart';

class SuppliersRepositoryImpl implements SuppliersRepository {
  final SuppliersLocalDataSource _ds;
  SuppliersRepositoryImpl(this._ds);

  @override
  Future<List<Supplier>> getAllSuppliers({bool activeOnly = true}) async {
    final rows = await _ds.fetchAll(activeOnly: activeOnly);
    return rows.map((r) => Supplier.fromMap(Map<String, dynamic>.from(r))).toList();
  }

  @override
  Future<Supplier?> getById(int id) async {
    final row = await _ds.fetchById(id);
    if (row == null) return null;
    return Supplier.fromMap(Map<String, dynamic>.from(row));
  }

  @override
  Future<int> addSupplier(Map<String, Object?> values) => _ds.insert(values);

  @override
  Future<void> updateSupplier(int id, Map<String, Object?> values) =>
      _ds.update(id, values);

  @override
  Future<void> deactivateSupplier(int id) => _ds.deactivate(id);

  @override
  Future<double> getTotalOwed(int supplierId) => _ds.getTotalOwed(supplierId);
}

