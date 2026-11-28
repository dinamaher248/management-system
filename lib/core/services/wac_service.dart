import 'dart:math' as math;

import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../database/database_service.dart';

/// Precision constant: store WAC rounded to 6 decimal places.
/// For EGP amounts (up to 10M), double gives 8+ digits after the decimal —
/// more than sufficient. We round explicitly to avoid accumulated drift.
const int _kWacDecimalPlaces = 6;
const int _kMoneyDecimalPlaces = 2;

double _roundWac(double v) =>
    double.parse(v.toStringAsFixed(_kWacDecimalPlaces));
double _roundMoney(double v) =>
    double.parse(v.toStringAsFixed(_kMoneyDecimalPlaces));

/// [WacService] manages Weighted Average Cost calculations for all products.
///
/// WAC model:
///   new_WAC = (prev_total_value + added_qty × new_unit_cost) /
///             (prev_total_qty   + added_qty)
///
/// The WAC is **company-wide per product** (not per hub).
/// When stock is transferred internally the company WAC is unchanged.
class WacService {
  final DatabaseService _db;

  WacService(this._db);

  // ── Public API ─────────────────────────────────────────────────

  /// Returns the current WAC row for [productId], or a zero row if none.
  Future<WacData> getProductWac(
    int productId, [
    DatabaseExecutor? executor,
  ]) async {
    final row = await _db.getProductWac(productId, executor);
    if (row == null) {
      return WacData(
        productId: productId,
        currentWac: 0,
        totalQuantity: 0,
        totalValue: 0,
      );
    }
    return WacData.fromMap(row);
  }

  /// Recalculates and persists the WAC after adding new stock from a purchase.
  ///
  /// [txn]           — active SQLite transaction (caller-provided)
  /// [productId]     — product being purchased
  /// [addedQty]      — quantity received
  /// [effectiveCost] — cost per unit (unit_cost + allocated transport)
  /// [triggerRef]    — purchase document number (for audit)
  ///
  /// Returns the new WAC after the update.
  Future<double> applyPurchase({
    required Transaction txn,
    required int productId,
    required double addedQty,
    required double effectiveCost,
    required String triggerRef,
  }) async {
    assert(addedQty > 0, 'addedQty must be > 0');
    assert(effectiveCost >= 0, 'effectiveCost must be >= 0');

    // 1. Load existing WAC INSIDE txn
    final existing = await getProductWac(productId, txn);

    final prevQty = existing.totalQuantity;
    final prevValue = existing.totalValue;
    final prevWac = existing.currentWac;

    // 2. Calculate new WAC
    final addedValue = addedQty * effectiveCost;
    final newTotalQty = prevQty + addedQty;
    final newTotalValue = prevValue + addedValue;

    final newWac = newTotalQty > 0
        ? _roundWac(newTotalValue / newTotalQty)
        : 0.0;

    // 3. Persist updated product_wac
    await _db.updateProductWac(
      txn,
      productId,
      newWac,
      newTotalQty,
      _roundMoney(newTotalValue),
    );

    // 4. Record WAC audit history
    final now = DateTime.now().toIso8601String();
    await txn.insert('wac_history', {
      'product_id': productId,
      'wac_before': prevWac,
      'wac_after': newWac,
      'qty_before': prevQty,
      'qty_added': addedQty,
      'cost_per_unit': effectiveCost,
      'trigger_ref': triggerRef,
      'trigger_type': 'purchase',
      'recorded_at': now,
    });

    return newWac;
  }

  /// Applies a stock reduction (sale or write-off) to the company WAC table.
  ///
  /// For sales: the company total_quantity and total_value decrease.
  /// The WAC itself does NOT change on a sale (WAC only changes on purchase).
  ///
  /// Returns the WAC at the moment of the sale (frozen cost snapshot).
  Future<double> applyStockOut({
    required Transaction txn,
    required int productId,
    required double qty,
    required String triggerRef,
    required String triggerType, // 'sale', 'write_off', 'adjustment_out'
  }) async {
    assert(qty > 0, 'qty must be > 0');

    final existing = await getProductWac(productId, txn);
    final frozenWac = existing.currentWac;

    final newTotalQty = math.max(0.0, existing.totalQuantity - qty);
    final newTotalValue = _roundMoney(
      math.max(0.0, existing.totalValue - qty * frozenWac),
    );

    await _db.updateProductWac(
      txn,
      productId,
      frozenWac, // WAC unchanged on stock-out
      newTotalQty,
      newTotalValue,
    );

    return frozenWac;
  }

  /// Pure calculation — does NOT touch the database.
  /// Use in tests or for previewing before posting.
  static WacCalculationResult computeNewWac({
    required double prevQty,
    required double prevValue,
    required double addedQty,
    required double effectiveCost,
  }) {
    assert(addedQty > 0);
    assert(effectiveCost >= 0);

    final addedValue = addedQty * effectiveCost;
    final newTotalQty = prevQty + addedQty;
    final newTotalValue = prevValue + addedValue;
    final newWac = newTotalQty > 0
        ? _roundWac(newTotalValue / newTotalQty)
        : 0.0;

    return WacCalculationResult(
      newWac: newWac,
      newTotalQty: newTotalQty,
      newTotalValue: _roundMoney(newTotalValue),
    );
  }

  /// Fetches the WAC history for a product ordered newest-first.
  Future<List<Map<String, Object?>>> getWacHistory(int productId) async {
    return _db.query(
      'SELECT * FROM wac_history WHERE product_id = ? ORDER BY recorded_at DESC',
      [productId],
    );
  }
}

/// Snapshot of a product's WAC state.
class WacData {
  final int productId;
  final double currentWac;
  final double totalQuantity;
  final double totalValue;

  const WacData({
    required this.productId,
    required this.currentWac,
    required this.totalQuantity,
    required this.totalValue,
  });

  factory WacData.fromMap(Map<String, dynamic> m) => WacData(
        productId: m['product_id'] as int,
        currentWac: (m['current_wac'] as num?)?.toDouble() ?? 0.0,
        totalQuantity: (m['total_quantity'] as num?)?.toDouble() ?? 0.0,
        totalValue: (m['total_value'] as num?)?.toDouble() ?? 0.0,
      );

  WacData copyWith({
    double? currentWac,
    double? totalQuantity,
    double? totalValue,
  }) => WacData(
      productId: productId,
      currentWac: currentWac ?? this.currentWac,
      totalQuantity: totalQuantity ?? this.totalQuantity,
      totalValue: totalValue ?? this.totalValue,
    );

  @override
  String toString() =>
      'WacData(product=$productId, wac=$currentWac, qty=$totalQuantity, value=$totalValue)';
}

/// Result of a WAC calculation (pure, no DB side effects).
class WacCalculationResult {
  final double newWac;
  final double newTotalQty;
  final double newTotalValue;

  const WacCalculationResult({
    required this.newWac,
    required this.newTotalQty,
    required this.newTotalValue,
  });

  @override
  String toString() =>
      'WacResult(wac=$newWac, qty=$newTotalQty, value=$newTotalValue)';
}

