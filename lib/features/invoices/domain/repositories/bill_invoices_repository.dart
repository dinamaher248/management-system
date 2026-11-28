import 'dart:typed_data';
import '../entities/bill_invoice.dart';

abstract class BillInvoicesRepository {
  Future<void> ensureTable();
  Future<int> createBillInvoice(Map<String, dynamic> data);
  Future<List<BillInvoice>> getAllBillInvoices();
  Future<List<BillInvoice>> getBillInvoicesByType(String type);

  /// حذف الفاتورة + المصروف المرتبط بها في expenses
  Future<void> deleteBillInvoice(int id);

  Future<double> getTotalIncoming();
  Future<double> getTotalOutgoing();
  Future<int> getTodayCount();
  Future<Uint8List> generateBillInvoicePDF(BillInvoice invoice);
  Future<void> updateBillInvoice(int id, Map<String, dynamic> data);
  Future<BillInvoice?> getBillInvoiceById(int id);
}
