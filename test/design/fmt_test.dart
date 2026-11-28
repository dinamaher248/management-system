import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:crates_management_system/core/design/fmt.dart';

void main() {
  group('Fmt', () {
    test('money uses thousands separators and trims .00', () {
      expect(Fmt.money(35000), '35,000');
      expect(Fmt.money(270233.1), '270,233.10');
      expect(Fmt.money(0), '0');
      expect(Fmt.money(-40500), '-40,500');
    });

    test('qty keeps up to 2 decimals', () {
      expect(Fmt.qty(629.75), '629.75');
      expect(Fmt.qty(6), '6');
    });

    test('parse removes separators', () {
      expect(Fmt.parse('1,234,567.5'), 1234567.5);
      expect(Fmt.parse(''), isNull);
    });

    test('ThousandsInputFormatter groups digits while typing', () {
      final f = ThousandsInputFormatter();
      final out = f.formatEditUpdate(
        TextEditingValue.empty,
        const TextEditingValue(text: '1234567.5'),
      );
      expect(out.text, '1,234,567.5');
      final bad = f.formatEditUpdate(
        const TextEditingValue(text: '12'),
        const TextEditingValue(text: '12a'),
      );
      expect(bad.text, '12');
    });
  });
}
