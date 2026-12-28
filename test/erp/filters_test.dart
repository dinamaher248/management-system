import 'package:flutter_test/flutter_test.dart';

import 'package:crates_management_system/core/services/operations_models.dart';

void main() {
  group('inIsoRange', () {
    test('no bounds keeps every date', () {
      expect(inIsoRange('2026-11-20'), isTrue);
      expect(inIsoRange('2026-12-01'), isTrue);
    });

    test('a date inside the range passes', () {
      expect(
        inIsoRange('2026-11-20', from: '2026-11-19', to: '2026-11-21'),
        isTrue,
      );
    });

    test('dates outside the range are dropped', () {
      expect(inIsoRange('2026-11-18', from: '2026-11-19'), isFalse);
      expect(inIsoRange('2026-11-22', to: '2026-11-21'), isFalse);
    });

    test('the two bounds are inclusive', () {
      expect(
        inIsoRange('2026-11-19', from: '2026-11-19', to: '2026-11-21'),
        isTrue,
      );
      expect(
        inIsoRange('2026-11-21', from: '2026-11-19', to: '2026-11-21'),
        isTrue,
      );
    });

    test('a timestamp is compared on its day', () {
      expect(
        inIsoRange('2026-11-20T14:03:00', from: '2026-11-20', to: '2026-11-20'),
        isTrue,
      );
    });
  });

  group('matchesPayStatus', () {
    test('no status keeps paid and credit alike', () {
      expect(matchesPayStatus(0, null), isTrue);
      expect(matchesPayStatus(1500, null), isTrue);
    });

    test('paid keeps only sales with nothing left', () {
      expect(matchesPayStatus(0, 1), isTrue);
      expect(matchesPayStatus(0.0001, 1), isTrue);
      expect(matchesPayStatus(1500, 1), isFalse);
    });

    test('credit keeps only sales still owed', () {
      expect(matchesPayStatus(1500, 2), isTrue);
      expect(matchesPayStatus(0, 2), isFalse);
    });
  });
}
