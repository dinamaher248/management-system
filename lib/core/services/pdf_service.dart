import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

/// خدمة توليد PDF مع دعم كامل للغة العربية
/// تستخدم خط Amiri لعرض النصوص العربية بشكل صحيح
class PdfService {
  // ── تحميل الخطوط مرة واحدة وتخزينها ─────────────────────────────────────
  pw.Font? _regular;
  pw.Font? _bold;
  bool _fontsLoaded = false;

  Future<void> _ensureFonts() async {
    if (_fontsLoaded) return;
    try {
      final regBytes = await rootBundle.load('assets/fonts/Amiri-Regular.ttf');
      _regular = pw.Font.ttf(regBytes);
    } catch (_) {}
    try {
      final boldBytes = await rootBundle.load('assets/fonts/Amiri-Bold.ttf');
      _bold = pw.Font.ttf(boldBytes);
    } catch (_) {}
    _fontsLoaded = true;
  }

  pw.TextStyle _style({double size = 12, bool bold = false, PdfColor? color}) {
    return pw.TextStyle(
      font: bold ? (_bold ?? _regular) : _regular,
      fontFallback: _bold != null ? [_bold!] : [],
      fontSize: size,
      color: color,
    );
  }

  // ── توليد فاتورة ──────────────────────────────────────────────────────────
  Future<Uint8List> generateInvoiceBytes({
    required Map<String, dynamic> invoiceData,
  }) async {
    await _ensureFonts();
    final doc = pw.Document();

    final invNum = invoiceData['invoice_number'] ?? '';
    final customer = invoiceData['customer_name'] ?? '';
    final items = invoiceData['items'] as List<dynamic>? ?? [];
    final total = (invoiceData['total'] as num?)?.toStringAsFixed(2) ?? '0.00';
    final discount =
        (invoiceData['discount'] as num?)?.toStringAsFixed(2) ?? '0.00';
    final paid = (invoiceData['paid'] as num?)?.toStringAsFixed(2) ?? '0.00';
    final remaining =
        (invoiceData['remaining'] as num?)?.toStringAsFixed(2) ?? '0.00';
    final cratesDelivered = invoiceData['crates_delivered'];
    final date =
        invoiceData['date'] as String? ??
        DateTime.now().toIso8601String().substring(0, 10);
    final transactionType =
        invoiceData['transaction_type'] as String? ?? 'بيع طماطم';
    final notes = invoiceData['notes'] as String? ?? '';

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        textDirection: pw.TextDirection.rtl,
        build: (ctx) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // ── رأس الفاتورة ────────────────────────────────────
              _buildHeader(invNum, date),
              pw.SizedBox(height: 20),

              // ── بيانات العميل ────────────────────────────────────
              _buildCustomerSection(customer, transactionType),
              pw.SizedBox(height: 20),

              // ── جدول البنود ──────────────────────────────────────
              _buildItemsTable(items, ctx),
              pw.SizedBox(height: 20),

              // ── ملخص الحساب ──────────────────────────────────────
              _buildTotalsSection(
                total: total,
                discount: discount,
                paid: paid,
                remaining: remaining,
                cratesDelivered: cratesDelivered,
              ),

              if (notes.isNotEmpty) ...[
                pw.SizedBox(height: 16),
                _buildNotesSection(notes),
              ],

              pw.Spacer(),

              // ── تذييل ────────────────────────────────────────────
              _buildFooter(),
            ],
          );
        },
      ),
    );

    return doc.save();
  }

  // ── رأس الفاتورة ──────────────────────────────────────────────────────────
  pw.Widget _buildHeader(String invNum, String date) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(16),
      decoration: pw.BoxDecoration(
        color: const PdfColor.fromInt(0xFF1565C0),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'فاتورة مبيعات',
                style: _style(size: 20, bold: true, color: PdfColors.white),
              ),
              pw.SizedBox(height: 4),
              pw.Text(
                'شركة الرؤية للموارد الغذائية',
                style: _style(size: 11, color: PdfColors.white),
              ),
            ],
          ),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text(
                'رقم الفاتورة: $invNum',
                style: _style(size: 11, color: PdfColors.white),
              ),
              pw.SizedBox(height: 4),
              pw.Text(
                'التاريخ: $date',
                style: _style(size: 11, color: PdfColors.white),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── بيانات العميل ─────────────────────────────────────────────────────────
  pw.Widget _buildCustomerSection(String customer, String type) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: const PdfColor.fromInt(0xFFF8FAFC),
        border: pw.Border.all(color: const PdfColor.fromInt(0xFFE2E8F0)),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
      ),
      child: pw.Row(
        children: [
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'العميل',
                  style: _style(size: 10, color: PdfColors.grey600),
                ),
                pw.SizedBox(height: 2),
                pw.Text(customer, style: _style(size: 14, bold: true)),
              ],
            ),
          ),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text(
                'نوع العملية',
                style: _style(size: 10, color: PdfColors.grey600),
              ),
              pw.SizedBox(height: 2),
              pw.Text(type, style: _style(size: 12)),
            ],
          ),
        ],
      ),
    );
  }

  // ── جدول البنود ───────────────────────────────────────────────────────────
  pw.Widget _buildItemsTable(List<dynamic> items, pw.Context ctx) {
    if (items.isEmpty) return pw.SizedBox();

    return pw.Table(
      border: pw.TableBorder.all(
        color: const PdfColor.fromInt(0xFFE2E8F0),
        width: 0.5,
      ),
      children: [
        // رأس الجدول
        pw.TableRow(
          decoration: const pw.BoxDecoration(
            color: PdfColor.fromInt(0xFF1565C0),
          ),
          children: [
            _tableHeaderCell('الوصف'),
            _tableHeaderCell('الكمية'),
            _tableHeaderCell('سعر الوحدة'),
            _tableHeaderCell('الإجمالي'),
          ],
        ),
        // صفوف البيانات
        ...items.asMap().entries.map((entry) {
          final i = entry.key;
          final item = entry.value as Map<String, dynamic>;
          final desc = item['description']?.toString() ?? '';
          final qty = item['qty'];
          final price = (item['price'] as num?)?.toDouble() ?? 0.0;
          final lineTotal = (qty is num ? qty.toDouble() : 0.0) * price;

          return pw.TableRow(
            decoration: pw.BoxDecoration(
              color: i.isEven
                  ? PdfColors.white
                  : const PdfColor.fromInt(0xFFF8FAFC),
            ),
            children: [
              _tableCell(desc, align: pw.TextAlign.right),
              _tableCell(qty?.toString() ?? '0'),
              _tableCell('${price.toStringAsFixed(2)} ج'),
              _tableCell('${lineTotal.toStringAsFixed(2)} ج', bold: true),
            ],
          );
        }),
      ],
    );
  }

  pw.Widget _tableHeaderCell(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: pw.Text(
        text,
        style: _style(size: 11, bold: true, color: PdfColors.white),
        textAlign: pw.TextAlign.center,
      ),
    );
  }

  pw.Widget _tableCell(String text, {bool bold = false, pw.TextAlign? align}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: pw.Text(
        text,
        style: _style(size: 11, bold: bold),
        textAlign: align ?? pw.TextAlign.center,
      ),
    );
  }

  // ── ملخص الحساب ───────────────────────────────────────────────────────────
  pw.Widget _buildTotalsSection({
    required String total,
    required String discount,
    required String paid,
    required String remaining,
    dynamic cratesDelivered,
  }) {
    return pw.Container(
      alignment: pw.Alignment.centerLeft,
      child: pw.Container(
        // width: 260,
        padding: const pw.EdgeInsets.all(12),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: const PdfColor.fromInt(0xFFE2E8F0)),
          borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
        ),
        child: pw.Column(
          children: [
            _totalRow('إجمالي الفاتورة', '$total ج', bold: true),
            if (discount != '0.00')
              _totalRow('الخصم', '- $discount ج', color: PdfColors.orange700),
            _totalRow('المبلغ المدفوع', '$paid ج', color: PdfColors.green700),
            pw.Divider(color: const PdfColor.fromInt(0xFFE2E8F0)),
            _totalRow(
              'المبلغ المتبقي',
              '$remaining ج',
              bold: true,
              color: remaining == '0.00'
                  ? PdfColors.green700
                  : PdfColors.red700,
            ),
            if (cratesDelivered != null && cratesDelivered != 0) ...[
              pw.Divider(color: const PdfColor.fromInt(0xFFE2E8F0)),
              _totalRow('الأقفاص المُسلَّمة', '$cratesDelivered قفص'),
            ],
          ],
        ),
      ),
    );
  }

  pw.Widget _totalRow(
    String label,
    String value, {
    bool bold = false,
    PdfColor? color,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 4),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label, style: _style(size: 11)),
          pw.Text(
            value,
            style: _style(size: 11, bold: bold, color: color),
          ),
        ],
      ),
    );
  }

  // ── ملاحظات ───────────────────────────────────────────────────────────────
  pw.Widget _buildNotesSection(String notes) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        color: const PdfColor.fromInt(0xFFFFF3E0),
        border: pw.Border.all(color: PdfColors.orange200),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text('ملاحظات:', style: _style(size: 10, bold: true)),
          pw.SizedBox(height: 4),
          pw.Text(notes, style: _style(size: 10)),
        ],
      ),
    );
  }

  // ── تذييل الصفحة ──────────────────────────────────────────────────────────
  pw.Widget _buildFooter() {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.only(top: 12),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          top: pw.BorderSide(color: PdfColor.fromInt(0xFFE2E8F0)),
        ),
      ),
      child: pw.Text(
        'شركة الرؤية للموارد الغذائية · نظام إدارة التوزيع والمخازن · تم الإنشاء بتاريخ ${DateTime.now().toIso8601String().substring(0, 10)}',
        style: _style(size: 9, color: PdfColors.grey500),
        textAlign: pw.TextAlign.center,
      ),
    );
  }

  // ── حفظ الملف ─────────────────────────────────────────────────────────────
  Future<String> _saveBytes(Uint8List bytes, String filename) async {
    final dir = await getApplicationDocumentsDirectory();
    final path = p.join(dir.path, filename);
    await File(path).writeAsBytes(bytes);
    return path;
  }

  /// توليد الفاتورة وحفظها — للتوافق مع الكود القديم
  Future<String> generateInvoicePdf({
    required Map<String, dynamic> invoiceData,
  }) async {
    final bytes = await generateInvoiceBytes(invoiceData: invoiceData);
    return _saveBytes(
      bytes,
      'invoice_${invoiceData['invoice_number'] ?? DateTime.now().millisecondsSinceEpoch}.pdf',
    );
  }

  /// توليد كشف حساب وحفظه
  Future<String> generateStatementPdf({
    required Map<String, dynamic> statementData,
  }) async {
    await _ensureFonts();
    final doc = pw.Document();

    final customer = statementData['customer_name'] ?? '';
    final items = statementData['items'] as List<dynamic>? ?? [];
    final totalVal = statementData['total']?.toString() ?? '0';

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        textDirection: pw.TextDirection.rtl,
        build: (ctx) => [
          pw.Text('كشف حساب', style: _style(size: 20, bold: true)),
          pw.SizedBox(height: 6),
          pw.Text('العميل: $customer', style: _style(size: 13)),
          pw.SizedBox(height: 16),
          pw.Table(
            border: pw.TableBorder.all(
              color: const PdfColor.fromInt(0xFFE2E8F0),
              width: 0.5,
            ),
            children: [
              pw.TableRow(
                decoration: const pw.BoxDecoration(
                  color: PdfColor.fromInt(0xFF1565C0),
                ),
                children: [
                  _tableHeaderCell('التاريخ'),
                  _tableHeaderCell('الوصف'),
                  _tableHeaderCell('مدين'),
                  _tableHeaderCell('دائن'),
                  _tableHeaderCell('الرصيد'),
                ],
              ),
              ...items.asMap().entries.map((e) {
                final i = e.key;
                final it = e.value as Map<String, dynamic>;
                return pw.TableRow(
                  decoration: pw.BoxDecoration(
                    color: i.isEven
                        ? PdfColors.white
                        : const PdfColor.fromInt(0xFFF8FAFC),
                  ),
                  children: [
                    _tableCell(it['date']?.toString() ?? ''),
                    _tableCell(
                      it['description']?.toString() ?? '',
                      align: pw.TextAlign.right,
                    ),
                    _tableCell(it['debit']?.toString() ?? '0'),
                    _tableCell(it['credit']?.toString() ?? '0'),
                    _tableCell(it['balance']?.toString() ?? '0', bold: true),
                  ],
                );
              }),
            ],
          ),
          pw.SizedBox(height: 12),
          pw.Align(
            alignment: pw.Alignment.centerLeft,
            child: pw.Text(
              'الإجمالي: $totalVal',
              style: _style(size: 13, bold: true),
            ),
          ),
        ],
      ),
    );

    final bytes = await doc.save();
    return _saveBytes(
      bytes,
      'statement_${DateTime.now().millisecondsSinceEpoch}.pdf',
    );
  }

  /// طباعة مباشرة
  Future<void> printPdf(pw.Document doc) async {
    await Printing.layoutPdf(onLayout: (_) async => doc.save());
  }
}
