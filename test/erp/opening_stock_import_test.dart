import 'package:flutter_test/flutter_test.dart';

import 'package:crates_management_system/core/services/opening_stock_import.dart';

void main() {
  test('finds the header row and reads name, color, size, quantity and cost', () {
    final parsed = parseOpeningStockTable([
      ['جرد المخزن', '', '', '', ''],
      ['م', 'اسم الصنف', 'اللون', 'المقاس', 'الكمية', 'التكلفة'],
      ['1', 'تيشيرت', 'أحمر', 'XL', '١٢', '1,250.5'],
      ['2', 'بنطلون', '', '32', '0', '100'],
      ['3', '', '', '', '5', ''],
      ['', 'الإجمالي', '', '', '12', ''],
    ]);
    expect(parsed.lines.length, 1);
    final l = parsed.lines.single;
    expect(l.name, 'تيشيرت');
    expect(l.color, 'أحمر');
    expect(l.size, 'XL');
    expect(l.quantity, 12);
    expect(l.unitCost, 1250.5);
    expect(parsed.skipped.length, 1); // بنطلون without quantity
  });

  test('a sheet without the needed columns explains why', () {
    final parsed = parseOpeningStockTable([
      ['a', 'b'],
      ['1', '2'],
    ]);
    expect(parsed.lines, isEmpty);
    expect(parsed.skipped.single, contains('الصنف'));
  });
}
