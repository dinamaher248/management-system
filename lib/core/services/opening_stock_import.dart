import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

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
///
/// A small reader over the xlsx parts itself (shared strings + the first
/// worksheet), so the app does not depend on a package that pins an old `xml`.
List<List<String>> readExcelTable(Uint8List bytes) {
  final Archive archive;
  try {
    archive = ZipDecoder().decodeBytes(bytes);
  } catch (_) {
    throw const FormatException('الملف ليس ملف Excel بصيغة xlsx');
  }

  String? part(String name) {
    for (final f in archive.files) {
      if (f.name == name) {
        return utf8.decode(f.content, allowMalformed: true);
      }
    }
    return null;
  }

  final shared = <String>[];
  final sharedXml = part('xl/sharedStrings.xml');
  if (sharedXml != null) {
    final doc = XmlDocument.parse(sharedXml);
    for (final si in doc.findAllElements('si')) {
      shared.add(si.findAllElements('t').map((e) => e.innerText).join());
    }
  }

  final sheetPath = _firstSheetPath(archive, part) ?? 'xl/worksheets/sheet1.xml';
  final sheetXml = part(sheetPath);
  if (sheetXml == null) {
    throw const FormatException('الملف لا يحتوي على ورقة بيانات');
  }

  final doc = XmlDocument.parse(sheetXml);
  final rows = <List<String>>[];
  for (final row in doc.findAllElements('row')) {
    final cells = <int, String>{};
    var next = 0;
    for (final c in row.findElements('c')) {
      final ref = c.getAttribute('r');
      final col = ref == null ? next : _columnIndex(ref);
      next = col + 1;
      final type = c.getAttribute('t');
      String value = '';
      if (type == 'inlineStr') {
        value = c.findAllElements('t').map((e) => e.innerText).join();
      } else {
        final v = c.findElements('v').toList();
        final raw = v.isEmpty ? '' : v.first.innerText;
        if (type == 's') {
          final i = int.tryParse(raw);
          if (i != null && i >= 0 && i < shared.length) value = shared[i];
        } else {
          value = raw;
        }
      }
      cells[col] = value.trim();
    }
    if (cells.isEmpty) continue;
    final width = cells.keys.reduce(math.max) + 1;
    rows.add([for (var i = 0; i < width; i++) cells[i] ?? '']);
  }
  return rows;
}

/// The path of the first sheet: from the workbook's sheet list and its rels,
/// or the first worksheet part in the file.
String? _firstSheetPath(Archive archive, String? Function(String) part) {
  final workbook = part('xl/workbook.xml');
  if (workbook != null) {
    try {
      final sheets = XmlDocument.parse(workbook).findAllElements('sheet').toList();
      final sheet = sheets.isEmpty ? null : sheets.first;
      final relId = sheet?.getAttribute('id', namespace: _officeRelsNs) ??
          sheet?.getAttribute('r:id');
      if (relId != null) {
        final rels = part('xl/_rels/workbook.xml.rels');
        if (rels != null) {
          for (final rel in XmlDocument.parse(rels).findAllElements('Relationship')) {
            if (rel.getAttribute('Id') == relId) {
              final target = rel.getAttribute('Target');
              if (target != null) {
                return target.startsWith('/')
                    ? target.substring(1)
                    : 'xl/${target.replaceFirst('..', '')}'.replaceAll('//', '/');
              }
            }
          }
        }
      }
    } catch (_) {
      // Fall through to the part name below.
    }
  }
  for (final f in archive.files) {
    if (RegExp(r'^xl/worksheets/sheet\d*\.xml$').hasMatch(f.name)) return f.name;
  }
  return null;
}

const _officeRelsNs =
    'http://schemas.openxmlformats.org/officeDocument/2006/relationships';

/// "AB12" -> 27 (zero-based column).
int _columnIndex(String ref) {
  var index = 0;
  for (final code in ref.codeUnits) {
    if (code >= 65 && code <= 90) {
      index = index * 26 + (code - 64);
    } else if (code >= 97 && code <= 122) {
      index = index * 26 + (code - 96);
    } else {
      break;
    }
  }
  return index - 1;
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
