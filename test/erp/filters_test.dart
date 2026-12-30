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

  group('filterLedgerRows', () {
    final rows = [
      _row('2026-12-01', 'sale'),
      _row('2026-12-02', 'withdrawal'),
      _row('2026-12-02', 'purchase'),
      _row('2026-12-05', 'transfer_in'),
    ];

    test('no filters keeps every operation', () {
      expect(filterLedgerRows(rows).length, 4);
    });

    test('a type keeps only that type', () {
      final only = filterLedgerRows(rows, kind: 'withdrawal');
      expect(only.length, 1);
      expect(only.single.kind, 'withdrawal');
    });

    test('the date range and the type combine', () {
      final both = filterLedgerRows(
        rows,
        from: '2026-12-02',
        to: '2026-12-02',
        kind: 'purchase',
      );
      expect(both.length, 1);
      expect(both.single.kind, 'purchase');
      expect(
        filterLedgerRows(rows, from: '2026-12-02', to: '2026-12-02', kind: 'sale'),
        isEmpty,
      );
    });
  });

  group('ledgerKindsIn', () {
    test('only the types in the data, in the client order', () {
      final kinds = ledgerKindsIn([
        _row('2026-12-01', 'purchase'),
        _row('2026-12-01', 'withdrawal'),
        _row('2026-12-01', 'sale'),
      ]);
      expect(kinds, ['withdrawal', 'sale', 'purchase']);
    });

    test('an unknown type still shows, after the known ones', () {
      final kinds = ledgerKindsIn([
        _row('2026-12-01', 'weird'),
        _row('2026-12-01', 'sale'),
      ]);
      expect(kinds, ['sale', 'weird']);
    });
  });

  group('LedgerTotals', () {
    test('counts the rows and splits cash in from cash out', () {
      final totals = LedgerTotals.of([
        _row('2026-12-01', 'sale', cash: 500),
        _row('2026-12-01', 'withdrawal', cash: -200),
        _row('2026-12-01', 'sale', cash: 0),
      ]);
      expect(totals.count, 3);
      expect(totals.cashIn, 500);
      expect(totals.cashOut, 200);
      expect(totals.net, 300);
    });

    test('an empty list is all zeros', () {
      final totals = LedgerTotals.of(const []);
      expect(totals.count, 0);
      expect(totals.net, 0);
    });
  });
}

LedgerRow _row(String date, String kind, {double cash = 0, double total = 0}) =>
    LedgerRow(
      kind: kind,
      date: date,
      ref: '',
      party: '',
      total: total,
      cash: cash,
    );
