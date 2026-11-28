import '../../domain/entities/supplier_payment.dart';
import '../../domain/repositories/supplier_payments_repository.dart';
import '../datasources/supplier_payments_local_datasource.dart';

class SupplierPaymentsRepositoryImpl implements SupplierPaymentsRepository {
  final SupplierPaymentsLocalDataSource _ds;
  SupplierPaymentsRepositoryImpl(this._ds);

  @override
  Future<List<SupplierPayment>> getAllPayments() async {
    final rows = await _ds.fetchAll();
    return rows.map((r) => SupplierPayment.fromMap(Map<String, dynamic>.from(r))).toList();
  }

  @override
  Future<List<SupplierPayment>> getPaymentsForSupplier(int supplierId) async {
    final rows = await _ds.fetchForSupplier(supplierId);
    return rows.map((r) => SupplierPayment.fromMap(Map<String, dynamic>.from(r))).toList();
  }

  @override
  Future<int> addPayment(Map<String, Object?> values) => _ds.insert(values);

  @override
  Future<void> deletePayment(int id) => _ds.delete(id);

  @override
  Future<double> getTotalPaidToSupplier(int supplierId) =>
      _ds.totalPaidToSupplier(supplierId);
}

