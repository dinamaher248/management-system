import '../entities/invoice.dart';
import 'dart:typed_data';

abstract class InvoicesRepository {
  Future<List<Invoice>> getInvoices({int? limit, int? offset});
  Future<List<Invoice>> getInvoicesByCustomer(int customerId);
  Future<int> createInvoice(Map<String, dynamic> invoiceData);
  Future<void> updateInvoice(int id, Map<String, dynamic> data);
  Future<void> deleteInvoice(int id);
  Future<Uint8List> generateInvoicePDF(Invoice invoice);
}
