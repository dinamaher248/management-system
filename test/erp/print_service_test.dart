import 'package:flutter_test/flutter_test.dart';

import 'package:crates_management_system/core/services/print_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('builds an Arabic A4 PDF document', () async {
    final bytes = await PrintService().build(
      title: 'كشف حساب عميل',
      info: const ['العميل: مطعم النور'],
      tables: const [
        PrintTable(
          headers: ['التاريخ', 'البيان', 'الرصيد'],
          rows: [
            ['20/11/2026', 'فاتورة بيع', '1,500'],
          ],
          totals: ['الآجل المتبقي: 1,500'],
        ),
      ],
    );
    expect(bytes.length, greaterThan(1000));
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
  });
}
