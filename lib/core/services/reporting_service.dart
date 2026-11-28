import '../database/database_service.dart';

class ProductProfitSummary {
  final int productId;
  final String productName;
  final String productUnit;
  final double quantitySold;
  final double totalRevenue;
  final double totalCogs;
  final double grossProfit;
  final double marginPercentage;

  const ProductProfitSummary({
    required this.productId,
    required this.productName,
    required this.productUnit,
    required this.quantitySold,
    required this.totalRevenue,
    required this.totalCogs,
    required this.grossProfit,
    required this.marginPercentage,
  });
}

class HubProfitSummary {
  final int hubId;
  final String hubName;
  final String hubType;
  final double totalRevenue;
  final double totalCogs;
  final double grossProfit;

  const HubProfitSummary({
    required this.hubId,
    required this.hubName,
    required this.hubType,
    required this.totalRevenue,
    required this.totalCogs,
    required this.grossProfit,
  });
}

class FinancialStatement {
  final double totalRevenue;
  final double totalCogs;
  final double grossProfit;
  final double totalOperatingExpenses;
  final double netProfit;
  final List<ProductProfitSummary> productProfits;
  final List<HubProfitSummary> hubProfits;

  const FinancialStatement({
    required this.totalRevenue,
    required this.totalCogs,
    required this.grossProfit,
    required this.totalOperatingExpenses,
    required this.netProfit,
    required this.productProfits,
    required this.hubProfits,
  });
}

class StockValuationSummary {
  final int hubId;
  final String hubName;
  final String hubType;
  final int productId;
  final String productName;
  final String unit;
  final double quantity;
  final double currentWac;
  final double carryingValue;

  const StockValuationSummary({
    required this.hubId,
    required this.hubName,
    required this.hubType,
    required this.productId,
    required this.productName,
    required this.unit,
    required this.quantity,
    required this.currentWac,
    required this.carryingValue,
  });
}

class ReportingService {
  final DatabaseService _db;

  ReportingService(this._db);

  /// Generates complete P&L financial statement for a date range.
  Future<FinancialStatement> getFinancialStatement({
    String? fromDate,
    String? toDate,
  }) async {
    final whereClauses = <String>[];
    final args = <Object?>[];

    if (fromDate != null) {
      whereClauses.add('i.date >= ?');
      args.add(fromDate);
    }
    if (toDate != null) {
      whereClauses.add('i.date <= ?');
      args.add(toDate);
    }

    final invoiceFilter =
        whereClauses.isEmpty ? '' : 'WHERE ${whereClauses.join(' AND ')}';

    // 1. Profit per Product
    final productRows = await _db.query('''
      SELECT
        p.id AS product_id,
        p.name AS product_name,
        p.unit AS product_unit,
        COALESCE(SUM(sl.quantity), 0) AS qty_sold,
        COALESCE(SUM(sl.quantity * sl.sale_price), 0) AS total_revenue,
        COALESCE(SUM(sl.quantity * sl.wac_at_sale), 0) AS total_cogs
      FROM products p
      LEFT JOIN sale_lines sl ON sl.product_id = p.id
      LEFT JOIN invoices i ON sl.invoice_id = i.id
      $invoiceFilter
      GROUP BY p.id
      HAVING qty_sold > 0
      ORDER BY total_revenue DESC
    ''', args);

    final productSummaries = <ProductProfitSummary>[];
    double totalRevenue = 0;
    double totalCogs = 0;

    for (final r in productRows) {
      final rev = (r['total_revenue'] as num).toDouble();
      final cogs = (r['total_cogs'] as num).toDouble();
      final profit = rev - cogs;
      final margin = rev > 0 ? (profit / rev) * 100 : 0.0;
      totalRevenue += rev;
      totalCogs += cogs;

      productSummaries.add(ProductProfitSummary(
        productId: r['product_id'] as int,
        productName: r['product_name'] as String,
        productUnit: r['product_unit'] as String,
        quantitySold: (r['qty_sold'] as num).toDouble(),
        totalRevenue: rev,
        totalCogs: cogs,
        grossProfit: profit,
        marginPercentage: margin,
      ));
    }

    // 2. Profit per Hub (vehicle vs warehouse)
    final hubRows = await _db.query('''
      SELECT
        h.id AS hub_id,
        h.name AS hub_name,
        h.hub_type,
        COALESCE(SUM(sl.quantity * sl.sale_price), 0) AS total_revenue,
        COALESCE(SUM(sl.quantity * sl.wac_at_sale), 0) AS total_cogs
      FROM hubs h
      JOIN sale_lines sl ON sl.hub_id = h.id
      JOIN invoices i ON sl.invoice_id = i.id
      $invoiceFilter
      GROUP BY h.id
      ORDER BY total_revenue DESC
    ''', args);

    final hubSummaries = hubRows.map((r) {
      final rev = (r['total_revenue'] as num).toDouble();
      final cogs = (r['total_cogs'] as num).toDouble();
      return HubProfitSummary(
        hubId: r['hub_id'] as int,
        hubName: r['hub_name'] as String,
        hubType: r['hub_type'] as String,
        totalRevenue: rev,
        totalCogs: cogs,
        grossProfit: rev - cogs,
      );
    }).toList();

    // 3. Operating Expenses in the same date range
    final expWhere = <String>[];
    final expArgs = <Object?>[];
    if (fromDate != null) {
      expWhere.add('date >= ?');
      expArgs.add(fromDate);
    }
    if (toDate != null) {
      expWhere.add('date <= ?');
      expArgs.add(toDate);
    }
    final expWhereSql =
        expWhere.isEmpty ? '' : 'WHERE ${expWhere.join(' AND ')}';

    final expRows = await _db.query('''
      SELECT COALESCE(SUM(amount), 0) AS total_exp
      FROM expenses
      $expWhereSql
    ''', expArgs);

    final totalExp = (expRows.first['total_exp'] as num?)?.toDouble() ?? 0.0;
    final grossProfit = totalRevenue - totalCogs;
    final netProfit = grossProfit - totalExp;

    return FinancialStatement(
      totalRevenue: totalRevenue,
      totalCogs: totalCogs,
      grossProfit: grossProfit,
      totalOperatingExpenses: totalExp,
      netProfit: netProfit,
      productProfits: productSummaries,
      hubProfits: hubSummaries,
    );
  }

  /// Detailed Stock Valuation Report (carrying value = Quantity × WAC).
  Future<List<StockValuationSummary>> getStockValuationReport({
    int? hubId,
  }) async {
    final where = hubId != null ? 'WHERE hs.hub_id = ?' : '';
    final args = hubId != null ? [hubId] : null;

    final rows = await _db.query('''
      SELECT
        hs.hub_id,
        h.name AS hub_name,
        h.hub_type,
        hs.product_id,
        p.name AS product_name,
        p.unit,
        hs.quantity,
        COALESCE(pw.current_wac, 0) AS current_wac,
        hs.quantity * COALESCE(pw.current_wac, 0) AS carrying_value
      FROM hub_stock hs
      JOIN hubs h ON hs.hub_id = h.id
      JOIN products p ON hs.product_id = p.id
      LEFT JOIN product_wac pw ON pw.product_id = hs.product_id
      $where
      ORDER BY h.hub_type DESC, h.name, p.name
    ''', args);

    return rows.map((r) {
      return StockValuationSummary(
        hubId: r['hub_id'] as int,
        hubName: r['hub_name'] as String,
        hubType: r['hub_type'] as String,
        productId: r['product_id'] as int,
        productName: r['product_name'] as String,
        unit: r['unit'] as String,
        quantity: (r['quantity'] as num).toDouble(),
        currentWac: (r['current_wac'] as num).toDouble(),
        carryingValue: (r['carrying_value'] as num).toDouble(),
      );
    }).toList();
  }
}

