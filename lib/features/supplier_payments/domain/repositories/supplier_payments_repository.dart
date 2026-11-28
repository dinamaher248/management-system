import '../entities/supplier_payment.dart';

abstract class SupplierPaymentsRepository {
  Future<List<SupplierPayment>> getAllPayments();
  Future<List<SupplierPayment>> getPaymentsForSupplier(int supplierId);
  Future<int> addPayment(Map<String, Object?> values);
  Future<void> deletePayment(int id);
  Future<double> getTotalPaidToSupplier(int supplierId);
}
