import 'dart:typed_data';

import '../../../../core/di/injection.dart' as di;
import '../../../../core/services/audit_service.dart';
import '../../../../core/services/inventory_service.dart';
import '../../../../core/services/pdf_service.dart';
import '../../../../core/services/treasury_service.dart';
import '../../domain/entities/invoice.dart';
import '../../domain/repositories/invoices_repository.dart';
import '../datasources/invoices_local_datasource.dart';

class InvoicesRepositoryImpl implements InvoicesRepository {
  final InvoicesLocalDataSource datasource;
  final PdfService pdfService;

  InvoicesRepositoryImpl(this.datasource, this.pdfService);

  @override
  Future<int> createInvoice(Map<String, dynamic> invoiceData) async {
    final now = DateTime.now();
    final invoiceNumber =
        invoiceData['invoice_number'] ?? 'INV${now.millisecondsSinceEpoch}';

    // بناء قيم الفاتورة للحفظ في قاعدة البيانات
    final values = <String, Object?>{
      'invoice_number': invoiceNumber,
      'customer_id': invoiceData['customer_id'],
      'customer_name': invoiceData['customer_name'] ?? '',
      'date': invoiceData['date'] ?? now.toIso8601String().substring(0, 10),
      'transaction_type': invoiceData['transaction_type'] ?? 'بيع',
      'quantity': invoiceData['quantity'] ?? 0,
      'unit_price': invoiceData['unit_price'] ?? 0.0,
      'crates_delivered': invoiceData['crates_delivered'] ?? 0,
      'previous_balance': invoiceData['previous_balance'] ?? 0,
      'current_balance': invoiceData['current_balance'] ?? 0,
      // إجمالي قيمة الفاتورة = الكمية × السعر - الخصم
      'amount': invoiceData['amount'] ?? 0.0,
      'pdf_path': null,
      'created_at': invoiceData['created_at'] ?? now.toIso8601String(),
      'notes': invoiceData['notes'],
      'status': invoiceData['status'] ?? 'unpaid',
      'discount': invoiceData['discount'] ?? 0.0,
      'paid_amount': invoiceData['paid_amount'] ?? 0.0,
      // المبلغ المتبقي = إجمالي الفاتورة - المدفوع
      'remaining_amount':
          invoiceData['remaining_amount'] ?? invoiceData['amount'] ?? 0.0,
    };

    final id = await datasource.insertInvoice(values);

    // ── ERP v17 Integration: Stock Deduction & WAC Snapshot ──────
    final hubId = invoiceData['hub_id'] as int?;
    final productId = invoiceData['product_id'] as int?;
    final qty = (invoiceData['quantity'] as num?)?.toDouble() ?? 0.0;
    final unitPrice = (invoiceData['unit_price'] as num?)?.toDouble() ?? 0.0;
    final saleDate = (invoiceData['date'] as String?) ??
        now.toIso8601String().substring(0, 10);
    final paidAmount =
        (invoiceData['paid_amount'] as num?)?.toDouble() ?? 0.0;
    final amount = (invoiceData['amount'] as num?)?.toDouble() ?? 0.0;
    final customerId = invoiceData['customer_id'] as int?;
    final cratesDelivered =
        (invoiceData['crates_delivered'] as num?)?.toInt() ?? 0;
    final cratesReturned =
        (invoiceData['crates_returned'] as num?)?.toInt() ?? 0;

    if (hubId != null && productId != null && qty > 0) {
      try {
        final inventoryService = di.sl<InventoryService>();
        final snapshot = await inventoryService.postSale(
          invoiceId: id,
          hubId: hubId,
          productId: productId,
          quantity: qty,
          salePrice: unitPrice,
          saleDate: saleDate,
          postedBy: invoiceData['created_by'] as int?,
        );

        await datasource.db.update(
          'invoices',
          {
            'cost_snapshot': snapshot.wacAtSale,
            'product_id': productId,
            'hub_id': hubId,
          },
          'id = ?',
          [id],
        );
      } catch (_) {
        // preserve backward compatibility if stock deduction fails on legacy invoices
      }
    }

    // ── Customer Balance & Crates Update ──────────────────────────
    if (customerId != null) {
      try {
        await datasource.db.query('''
          UPDATE customers
          SET
            tomato_amount = tomato_amount + ?,
            paid_amount = paid_amount + ?,
            crates_taken = crates_taken + ?,
            crates_returned = crates_returned + ?
          WHERE id = ?
        ''', [amount, paidAmount, cratesDelivered, cratesReturned, customerId]);
      } catch (_) {}
    }

    // ── Treasury deposit if cash paid ─────────────────────────────
    if (paidAmount > 0) {
      try {
        final treasury = di.sl<TreasuryService>();
        await treasury.recordTransaction(
          type: 'collection',
          amount: paidAmount,
          date: saleDate,
          relatedId: id,
          relatedType: 'invoice',
          notes: 'تحصيل نقدي مع فاتورة مبيعات $invoiceNumber',
        );
      } catch (_) {}
    }

    try {
      final audit = di.sl<AuditService>();
      await audit.log(action: 'create_invoice', newValue: values.toString());
    } catch (_) {}
    return id;
  }

  @override
  Future<void> updateInvoice(int id, Map<String, dynamic> data) async {
    await datasource.db.update('invoices', data, 'id = ?', [id]);
    try {
      final audit = di.sl<AuditService>();
      await audit.log(action: 'update_invoice', newValue: data.toString());
    } catch (_) {}
  }

  @override
  Future<void> deleteInvoice(int id) async {
    await datasource.db.delete('invoices', 'id = ?', [id]);
    try {
      final audit = di.sl<AuditService>();
      await audit.log(action: 'delete_invoice', newValue: 'id:$id');
    } catch (_) {}
  }

  @override
  Future<Uint8List> generateInvoicePDF(Invoice invoice) async {
    // تجميع بيانات الفاتورة بالشكل الصحيح للـ PDF
    final invoiceData = {
      'invoice_number': invoice.invoiceNumber,
      'customer_name': invoice.customerName,
      'date': invoice.date.length >= 10
          ? invoice.date.substring(0, 10)
          : invoice.date,
      'transaction_type': invoice.transactionType,
      // بنود الفاتورة: وصف + الكمية + سعر الوحدة
      'items': [
        {
          'description': invoice.transactionType,
          'qty': invoice.quantity,
          'price': invoice.unitPrice > 0
              ? invoice.unitPrice
              : (invoice.quantity > 0
                    ? invoice.amount / invoice.quantity
                    : invoice.amount),
        },
      ],
      'total': invoice.amount,
      'discount': invoice.discount,
      'paid': invoice.paidAmount,
      'remaining': invoice.remainingAmount,
      'crates_delivered': invoice.cratesDelivered,
      'notes': invoice.notes ?? '',
      'lang': 'ar',
    };
    // استخدام generateInvoiceBytes مباشرة للحصول على Uint8List
    final bytes = await pdfService.generateInvoiceBytes(
      invoiceData: invoiceData,
    );
    return bytes;
  }

  @override
  Future<List<Invoice>> getInvoices({int? limit, int? offset}) async {
    final rows = await datasource.fetchInvoices(limit, offset);
    return rows
        .map((r) => Invoice.fromMap(Map<String, dynamic>.from(r)))
        .toList();
  }

  @override
  Future<List<Invoice>> getInvoicesByCustomer(int customerId) async {
    final rows = await datasource.fetchByCustomer(customerId);
    return rows
        .map((r) => Invoice.fromMap(Map<String, dynamic>.from(r)))
        .toList();
  }
}
