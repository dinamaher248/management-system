import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:crates_management_system/core/services/opening_stock_import.dart';

/// The opening-stock Excel import is the client's go-live path: a real .xlsx
/// must still decode through the excel package (it runs with xml 7, which
/// pubspec overrides), and the header must be found in Arabic.
void main() {
  test('reads a real .xlsx file into the opening stock lines', () {
    final bytes = File('test/fixtures/opening_stock.xlsx').readAsBytesSync();
    final table = readExcelTable(bytes);
    expect(table.length, 4);

    final parsed = parseOpeningStockTable(table);
    expect(parsed.lines.length, 2);
    final potatoes = parsed.lines.first;
    expect(potatoes.name, 'كراتين بطاطس');
    expect(potatoes.quantity, 40);
    expect(potatoes.unitCost, 300);
    final ketchup = parsed.lines.last;
    expect(ketchup.color, 'أحمر');
    expect(ketchup.size, 'كبير');
    expect(ketchup.unitCost, 120.5);
  });
}
