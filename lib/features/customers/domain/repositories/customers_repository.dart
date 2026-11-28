import '../entities/customer.dart';

abstract class CustomersRepository {
  Future<List<Customer>> getAllCustomers();
  Future<Customer?> getCustomerById(int id);
  Future<int> addCustomer(Map<String, Object?> values);
  Future<int> updateCustomer(int id, Map<String, Object?> values);
  Future<int> deleteCustomer(int id);
  Future<int> getTotalRemainingCrates();
  Future<void> updateField(int id, String field, dynamic value);
  Future<void> archiveCustomer(int id);
  Future<void> permanentDeleteCustomer(int id);
}
