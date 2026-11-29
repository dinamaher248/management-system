import 'dart:typed_data';

import 'package:excel/excel.dart';

/// One opening stock line read from the client's Excel sheet.
class OpeningStockLine {
  const OpeningStockLine({
    required this.name,
    this.color = '',
    this.size = '',
    required this.quantity,
    this.unitCost = 0,
    this.unit = '',
  });

  final String name;
  final String color;
  final String size;
  final double quantity;
  final double unitCost;
  final String unit;
}

/// Result of reading a sheet: the good lines and a note per skipped row.
class OpeningStockParse {
  const OpeningStockParse(this.lines, this.skipped);
  final List<OpeningStockLine> lines;
  final List<String> skipped;
}

/// Reads stock lines from a table of cells (first sheet of the Excel file).
///
/// The header row is found by its titles, in any order:
///   الصنف / اسم الصنف / المنتج   (required)
///   الكمية / العدد               (required)
///   اللون، المقاس، التكلفة / سعر الشراء / السعر، الوحدة   (optional)
/// Rows without a name or with a zero quantity are skipped.
OpeningStockParse parseOpeningStockTable(List<List<String>> table) {
  int? headerRow;
  final cols = <String, int>{};
  for (var r = 0; r < table.length && headerRow == null; r++) {
    final row = table[r].map(_norm).toList();
    final name = _find(row, ['اسم الصنف', 'الصنف', 'المنتج', 'الاسم', 'البيان']);
    final qty = _find(row, ['الكمية', 'الكميه', 'العدد', 'الرصيد']);
    if (name != null && qty != null) {
      headerRow = r;
      cols['name'] = name;
      cols['qty'] = qty;
      final color = _find(row, ['اللون']);
      final size = _find(row, ['المقاس', 'المقاسات', 'الحجم']);
      final cost = _find(row, ['التكلفة', 'التكلفه', 'سعر الشراء', 'السعر', 'سعر الوحدة']);
      final unit = _find(row, ['الوحدة', 'الوحده']);
      if (color != null) cols['color'] = color;
      if (size != null) cols['size'] = size;
      if (cost != null) cols['cost'] = cost;
      if (unit != null) cols['unit'] = unit;
    }
  }
  if (headerRow == null) {
    return const OpeningStockParse([], ['لم يتم العثور على عمودي "الصنف" و"الكمية" في الملف']);
  }

  String cell(List<String> row, String key) {
    final i = cols[key];
    if (i == null || i >= row.length) return '';
    return row[i].trim();
  }

  final lines = <OpeningStockLine>[];
  final skipped = <String>[];
  for (var r = headerRow + 1; r < table.length; r++) {
    final row = table[r];
    final name = cell(row, 'name');
    if (name.isEmpty || name.contains('إجمالي') || name.contains('اجمالي')) continue;
    final qty = _number(cell(row, 'qty'));
    if (qty == null || qty <= 0) {
      skipped.add('سطر ${r + 1}: "$name" بدون كمية');
      continue;
    }
    lines.add(OpeningStockLine(
      name: name,
      color: cell(row, 'color'),
      size: cell(row, 'size'),
      quantity: qty,
      unitCost: _number(cell(row, 'cost')) ?? 0,
      unit: cell(row, 'unit'),
    ));
  }
  return OpeningStockParse(lines, skipped);
}

/// Reads the first sheet of an .xlsx file into text cells.
List<List<String>> readExcelTable(Uint8List bytes) {
  final book = Excel.decodeBytes(bytes);
  if (book.tables.isEmpty) return const [];
  final sheet = book.tables.values.first;
  return [
    for (final row in sheet.rows)
      [for (final c in row) _cellText(c?.value)],
  ];
}

String _cellText(Object? v) {
  if (v == null) return '';
  final t = v.toString().trim();
  return t == 'null' ? '' : t;
}

String _norm(String s) => s.trim().replaceAll(RegExp(r'\s+'), ' ');

int? _find(List<String> row, List<String> titles) {
  for (final t in titles) {
    final i = row.indexWhere((c) => c == t);
    if (i >= 0) return i;
  }
  for (final t in titles) {
    final i = row.indexWhere((c) => c.contains(t));
    if (i >= 0) return i;
  }
  return null;
}

const _arabicDigits = '٠١٢٣٤٥٦٧٨٩';

double? _number(String s) {
  var t = s.trim();
  for (var i = 0; i < 10; i++) {
    t = t.replaceAll(_arabicDigits[i], '$i');
  }
  t = t.replaceAll('٫', '.').replaceAll(',', '').replaceAll('٬', '');
  return double.tryParse(t);
}
