import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../config/app_config.dart';

/// A table to print: headers + rows of text, with optional total lines.
class PrintTable {
  const PrintTable({
    required this.headers,
    required this.rows,
    this.title,
    this.totals = const [],
  });

  final String? title;
  final List<String> headers;
  final List<List<String>> rows;
  final List<String> totals;
}

/// Builds Arabic RTL A4 documents (invoices, statements, reports) and sends
/// them to the printer / PDF preview.
class PrintService {
  PrintService({this.companyName = 'شركة الرؤية'});

  final String companyName;

  pw.Font? _regular;
  pw.Font? _bold;
  bool _loaded = false;

  Future<void> _fonts() async {
    if (_loaded) return;
    try {
      _regular = pw.Font.ttf(await rootBundle.load('assets/fonts/Amiri-Regular.ttf'));
    } catch (_) {}
    try {
      _bold = pw.Font.ttf(await rootBundle.load('assets/fonts/Amiri-Bold.ttf'));
    } catch (_) {}
    _loaded = true;
  }

  pw.TextStyle _style({double size = 11, bool bold = false, PdfColor? color}) => pw.TextStyle(
        font: bold ? (_bold ?? _regular) : _regular,
        fontBold: _bold ?? _regular,
        fontSize: size,
        color: color,
      );

  static const _green = PdfColor.fromInt(0xFF1B5E20);
  static const _border = PdfColor.fromInt(0xFFE3E6DF);
  static const _stripe = PdfColor.fromInt(0xFFF7F8F5);

  /// [info] lines go under the title (customer, date, ...).
  Future<Uint8List> build({
    required String title,
    List<String> info = const [],
    required List<PrintTable> tables,
  }) async {
    await _fonts();
    final now = DateTime.now();
    final printed = AppConfig.displayDate(AppConfig.isoDate(now));
    final doc = pw.Document(title: title, author: companyName);
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        textDirection: pw.TextDirection.rtl,
        theme: pw.ThemeData.withFont(base: _regular, bold: _bold ?? _regular),
        header: (ctx) => pw.Container(
          padding: const pw.EdgeInsets.only(bottom: 8),
          margin: const pw.EdgeInsets.only(bottom: 12),
          decoration: const pw.BoxDecoration(
            border: pw.Border(bottom: pw.BorderSide(color: _green, width: 1.5)),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(companyName, style: _style(size: 16, bold: true, color: _green)),
              pw.Text('تاريخ الطباعة: $printed', style: _style(size: 9)),
            ],
          ),
        ),
        footer: (ctx) => pw.Align(
          alignment: pw.Alignment.center,
          child: pw.Text('صفحة ${ctx.pageNumber} من ${ctx.pagesCount}', style: _style(size: 9)),
        ),
        build: (ctx) => [
          pw.Text(title, style: _style(size: 18, bold: true)),
          pw.SizedBox(height: 6),
          for (final line in info) pw.Text(line, style: _style(size: 11)),
          for (final t in tables) ...[
            pw.SizedBox(height: 14),
            if (t.title != null) ...[
              pw.Text(t.title!, style: _style(size: 13, bold: true, color: _green)),
              pw.SizedBox(height: 6),
            ],
            _table(t),
            for (final line in t.totals)
              pw.Padding(
                padding: const pw.EdgeInsets.only(top: 6),
                child: pw.Text(line, style: _style(size: 12, bold: true)),
              ),
          ],
        ],
      ),
    );
    return doc.save();
  }

  pw.Widget _table(PrintTable t) {
    if (t.rows.isEmpty) return pw.Text('لا توجد بيانات', style: _style());
    return pw.Table(
      border: pw.TableBorder.all(color: _border, width: 0.6),
      children: [
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: _green),
          children: [
            for (final h in t.headers)
              pw.Padding(
                padding: const pw.EdgeInsets.all(5),
                child: pw.Text(h, style: _style(bold: true, color: PdfColors.white)),
              ),
          ],
        ),
        for (var i = 0; i < t.rows.length; i++)
          pw.TableRow(
            decoration: pw.BoxDecoration(color: i.isOdd ? _stripe : PdfColors.white),
            children: [
              for (final c in t.rows[i])
                pw.Padding(
                  padding: const pw.EdgeInsets.all(5),
                  child: pw.Text(c, style: _style(size: 10)),
                ),
            ],
          ),
      ],
    );
  }

  /// Opens the system print dialog (with PDF preview / save as PDF).
  Future<void> printDocument({
    required String title,
    List<String> info = const [],
    required List<PrintTable> tables,
  }) async {
    final bytes = await build(title: title, info: info, tables: tables);
    await Printing.layoutPdf(name: title, onLayout: (_) async => bytes);
  }
}
