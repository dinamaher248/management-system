abstract class PaymentsRepository {
  Future<int> createPayment(Map<String, Object?> values);
  Future<List<Map<String, Object?>>> getPayments({int? limit, int? offset});
  Future<int> updatePayment(int id, Map<String, Object?> values);
  Future<int> deletePayment(int id);
  Future<double> totalPayments();
}
