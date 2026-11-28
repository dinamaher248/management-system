import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:flutter/services.dart' show rootBundle;

import '../../domain/entities/bill_invoice.dart';
import '../../domain/repositories/bill_invoices_repository.dart';
import '../datasources/bill_invoices_local_datasource.dart';

class BillInvoicesRepositoryImpl implements BillInvoicesRepository {
  final BillInvoicesLocalDataSource datasource;

  BillInvoicesRepositoryImpl(this.datasource);

  @override
  Future<void> ensureTable() => datasource.ensureTable();

  @override
  Future<int> createBillInvoice(Map<String, dynamic> data) async {
    final now = DateTime.now();
    final invoiceNumber =
        data['invoice_number'] ?? 'BILL${now.millisecondsSinceEpoch}';

    final values = <String, Object?>{
      'invoice_number': invoiceNumber,
      'invoice_type': data['invoice_type'] ?? 'outgoing',
      'customer_name': data['customer_name'] ?? '',
      'gross_total': data['gross_total'] ?? 0.0,
      'nowlon': data['nowlon'] ?? 0.0,
      'heba': data['heba'] ?? 0.0,
      'commission': data['commission'] ?? 0.0,
      'workers': data['workers'] ?? 0.0,
      'net_total': data['net_total'] ?? 0.0,
      'invoice_date':
          data['invoice_date'] ?? now.toIso8601String().substring(0, 10),
      'items_summary': data['items_summary'],
      'created_at': now.toIso8601String(),
    };

    return datasource.insert(values);
  }

  @override
  Future<List<BillInvoice>> getAllBillInvoices() async {
    final rows = await datasource.fetchAll();
    return rows
        .map((r) => BillInvoice.fromMap(Map<String, dynamic>.from(r)))
        .toList();
  }

  @override
  Future<List<BillInvoice>> getBillInvoicesByType(String type) async {
    final rows = await datasource.fetchByType(type);
    return rows
        .map((r) => BillInvoice.fromMap(Map<String, dynamic>.from(r)))
        .toList();
  }

  /// حذف الفاتورة من bill_invoices + حذف المصروف المرتبط بها من expenses
  /// كل العملية في transaction واحدة — إذا فشلت أي خطوة يُرجَع كل شيء
  @override
  Future<void> deleteBillInvoice(int id) =>
      datasource.deleteWithRelatedExpense(id);

  @override
  Future<double> getTotalIncoming() => datasource.sumIncoming();

  @override
  Future<double> getTotalOutgoing() => datasource.sumOutgoing();

  @override
  Future<int> getTodayCount() => datasource.countToday();

  @override
  Future<void> updateBillInvoice(int id, Map<String, dynamic> data) =>
      datasource.update(id, data.map((k, v) => MapEntry(k, v as Object?)));

  @override
  Future<BillInvoice?> getBillInvoiceById(int id) async {
    final row = await datasource.fetchById(id);
    if (row == null) return null;
    return BillInvoice.fromMap(Map<String, dynamic>.from(row));
  }

  @override
  Future<Uint8List> generateBillInvoicePDF(BillInvoice invoice) async {
    pw.Font? regular;
    pw.Font? bold;
    try {
      final rb = await rootBundle.load('assets/fonts/Amiri-Regular.ttf');
      regular = pw.Font.ttf(rb);
    } catch (_) {}
    try {
      final bb = await rootBundle.load('assets/fonts/Amiri-Bold.ttf');
      bold = pw.Font.ttf(bb);
    } catch (_) {}

    pw.TextStyle style({
      double size = 12,
      bool isBold = false,
      PdfColor? color,
    }) {
      return pw.TextStyle(
        font: isBold ? (bold ?? regular) : regular,
        fontFallback: bold != null ? [bold] : [],
        fontSize: size,
        color: color,
      );
    }

    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        textDirection: pw.TextDirection.rtl,
        build: (ctx) {
          final deductions =
              invoice.nowlon +
              invoice.heba +
              invoice.commission +
              invoice.workers;

          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // ── رأس الفاتورة ─────────────────────────────────
              pw.Container(
                padding: const pw.EdgeInsets.all(16),
                decoration: pw.BoxDecoration(
                  color: const PdfColor.fromInt(0xFF1565C0),
                  borderRadius: const pw.BorderRadius.all(
                    pw.Radius.circular(8),
                  ),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          invoice.invoiceType == 'incoming'
                              ? 'فاتورة وارد'
                              : 'فاتورة صادر',
                          style: style(
                            size: 20,
                            isBold: true,
                            color: PdfColors.white,
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          'نظام إدارة قفاص الطماطم',
                          style: style(size: 11, color: PdfColors.white),
                        ),
                      ],
                    ),
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        pw.Text(
                          'رقم الفاتورة: ${invoice.invoiceNumber}',
                          style: style(size: 11, color: PdfColors.white),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          'التاريخ: ${invoice.invoiceDate}',
                          style: style(size: 11, color: PdfColors.white),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 20),

              // ── بيانات العميل/المورد ──────────────────────────
              pw.Container(
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(
                  color: PdfColors.grey100,
                  borderRadius: const pw.BorderRadius.all(
                    pw.Radius.circular(6),
                  ),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Row(
                      children: [
                        pw.Text(
                          invoice.invoiceType == 'incoming'
                              ? 'اسم المورد: '
                              : 'اسم العميل: ',
                          style: style(size: 12, isBold: true),
                        ),
                        pw.Text(invoice.customerName, style: style(size: 12)),
                      ],
                    ),
                    pw.Row(
                      children: [
                        pw.Text(
                          'النوع: ',
                          style: style(size: 12, isBold: true),
                        ),
                        pw.Text(
                          invoice.invoiceTypeLabel,
                          style: style(size: 12),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 20),

              // ── جدول التفاصيل المالية ─────────────────────────
              pw.Table(
                border: pw.TableBorder.all(
                  color: PdfColors.grey300,
                  width: 0.5,
                ),
                columnWidths: {
                  0: const pw.FlexColumnWidth(3),
                  1: const pw.FlexColumnWidth(2),
                },
                children: [
                  pw.TableRow(
                    decoration: const pw.BoxDecoration(
                      color: PdfColor.fromInt(0xFFE3F2FD),
                    ),
                    children: [
                      _pdfCell(
                        'البيان',
                        style(size: 11, isBold: true),
                        align: pw.Alignment.center,
                      ),
                      _pdfCell(
                        'القيمة',
                        style(size: 11, isBold: true),
                        align: pw.Alignment.center,
                      ),
                    ],
                  ),
                  _tableRow(
                    'إجمالي البضاعة',
                    '${invoice.grossTotal.toStringAsFixed(2)} ج',
                    style,
                  ),
                  _tableRow(
                    'النولون',
                    '${invoice.nowlon.toStringAsFixed(2)} ج',
                    style,
                  ),
                  _tableRow(
                    'الهبة',
                    '${invoice.heba.toStringAsFixed(2)} ج',
                    style,
                  ),
                  _tableRow(
                    'العمولة',
                    '${invoice.commission.toStringAsFixed(2)} ج',
                    style,
                  ),
                  _tableRow(
                    'العمال',
                    '${invoice.workers.toStringAsFixed(2)} ج',
                    style,
                  ),
                  pw.TableRow(
                    decoration: const pw.BoxDecoration(
                      color: PdfColors.grey200,
                    ),
                    children: [
                      _pdfCell(
                        '${deductions.toStringAsFixed(2)} ج',
                        style(size: 11, isBold: true),
                        align: pw.Alignment.centerLeft,
                      ),
                      _pdfCell(
                        'إجمالي الخصومات',
                        style(size: 11, isBold: true),
                        align: pw.Alignment.centerRight,
                      ),
                    ],
                  ),
                ],
              ),
              pw.SizedBox(height: 16),

              // ── صافي الفاتورة ─────────────────────────────────
              pw.Container(
                padding: const pw.EdgeInsets.all(14),
                decoration: pw.BoxDecoration(
                  color: const PdfColor.fromInt(0xFF1565C0),
                  borderRadius: const pw.BorderRadius.all(
                    pw.Radius.circular(8),
                  ),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'صافي الفاتورة',
                      style: style(
                        size: 14,
                        isBold: true,
                        color: PdfColors.white,
                      ),
                    ),
                    pw.Text(
                      '${invoice.netTotal.toStringAsFixed(2)} جنيه',
                      style: style(
                        size: 16,
                        isBold: true,
                        color: PdfColors.white,
                      ),
                    ),
                  ],
                ),
              ),

              pw.Spacer(),

              // ── تذييل ────────────────────────────────────────
              pw.Divider(color: PdfColors.grey300),
              pw.Center(
                child: pw.Text(
                  'تم الإنشاء بواسطة نظام إدارة قفاص الطماطم',
                  style: style(size: 9, color: PdfColors.grey600),
                ),
              ),
            ],
          );
        },
      ),
    );

    return doc.save();
  }

  pw.Widget _pdfCell(
    String text,
    pw.TextStyle style, {
    pw.AlignmentGeometry align = pw.Alignment.centerRight,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: pw.Align(
        alignment: align,
        child: pw.Text(text, style: style),
      ),
    );
  }

  pw.TableRow _tableRow(
    String label,
    String value,
    pw.TextStyle Function({double size, bool isBold, PdfColor? color}) style, {
    bool isBold = false,
  }) {
    return pw.TableRow(
      children: [
        _pdfCell(
          value,
          style(size: 11, isBold: isBold),
          align: pw.Alignment.centerLeft,
        ),
        _pdfCell(
          label,
          style(size: 11, isBold: isBold),
          align: pw.Alignment.centerRight,
        ),
      ],
    );
  }
}
