import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/database/database_service.dart';
import '../../../../core/di/injection.dart' as di;
import '../../../../core/services/operations_service.dart';
import 'dashboard_state.dart';

class DashboardCubit extends Cubit<DashboardState> {
  final DatabaseService _db = di.sl<DatabaseService>();

  DashboardCubit() : super(DashboardLoading());

  Future<void> load() async {
    emit(DashboardLoading());
    try {
      final todayStr = DateTime.now().toIso8601String().substring(0, 10);

      // The open period: flows start the day after the last closed month, so
      // closing a month resets the dashboard's numbers without touching any
      // balance. Balances (cash, credit, stock) carry over on their own.
      final ops = di.sl<OperationsService>();
      final lastClose = await ops.lastMonthClose();
      final flowFrom = lastClose?.nextPeriodStart;
      final flowArgs = flowFrom == null ? const <Object?>[] : <Object?>[flowFrom];
      final flowWhere = flowFrom == null ? '' : ' AND substr(date, 1, 10) >= ?';
      final currentPeriod =
          '${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}';
      final currentMonthClosed = await ops.monthClose(currentPeriod) != null;

      // 1. Total Sales (net of sale returns)
      final salesRows = await _db.query(
        "SELECT COALESCE(SUM(amount), 0) as s FROM invoices "
        "WHERE status != 'cancelled' AND COALESCE(cancelled_at, '') = ''$flowWhere",
        flowArgs,
      );
      final salesReturnRows = await _db.query(
        'SELECT COALESCE(SUM(total_amount), 0) as s FROM sale_returns '
        "WHERE COALESCE(cancelled_at, '') = ''$flowWhere",
        flowArgs,
      );
      final totalSalesAmount =
          ((salesRows.first['s'] as num?)?.toDouble() ?? 0.0) -
          ((salesReturnRows.first['s'] as num?)?.toDouble() ?? 0.0);

      // 2. Total Purchases
      final purchaseRows = await _db.query(
        "SELECT COALESCE(SUM(total_amount), 0) as s FROM purchase_documents "
        "WHERE status = 'posted' AND COALESCE(cancelled_at, '') = ''$flowWhere",
        flowArgs,
      );
      final totalPurchasesAmount = (purchaseRows.first['s'] as num?)?.toDouble() ?? 0.0;

      // 3. Treasury Cash Balance
      final treasuryBalance = await _db.getTreasuryBalance();

      // 4. Customer Debts (Opening + Sales - Paid)
      final custDebtRows = await _db.query(
        'SELECT COALESCE(SUM(COALESCE(opening_tomato_debt, 0) + COALESCE(tomato_amount, 0) '
        '- COALESCE(paid_amount, 0)), 0) as s '
        'FROM customers WHERE COALESCE(is_archived, 0) = 0',
      );
      final customerDebts = (custDebtRows.first['s'] as num?)?.toDouble() ?? 0.0;

      // 5. Supplier Debts (Purchases - Supplier Payments + Opening Balances)
      final suppPaymentRows = await _db.query(
        "SELECT COALESCE(SUM(amount), 0) as s FROM supplier_payments "
        "WHERE COALESCE(cancelled_at, '') = ''",
      );
      final suppPaymentsTotal = (suppPaymentRows.first['s'] as num?)?.toDouble() ?? 0.0;

      final suppOpeningRows = await _db.query(
        "SELECT COALESCE(SUM(opening_balance), 0) as s FROM suppliers WHERE is_active = 1",
      );
      final suppOpeningTotal = (suppOpeningRows.first['s'] as num?)?.toDouble() ?? 0.0;
      final paidWithPurchaseRows = await _db.query(
        "SELECT COALESCE(SUM(paid_amount), 0) as s FROM purchase_documents "
        "WHERE COALESCE(cancelled_at, '') = ''",
      );
      final paidWithPurchase = (paidWithPurchaseRows.first['s'] as num?)?.toDouble() ?? 0.0;
      // Negative = suppliers owe us overall.
      final supplierDebts =
          totalPurchasesAmount - paidWithPurchase - suppPaymentsTotal + suppOpeningTotal;

      // 6. Stock Value (Hub stock * Company WAC)
      final stockValRows = await _db.query('''
        SELECT COALESCE(SUM(hs.quantity * COALESCE(pw.current_wac, 0)), 0) as s
        FROM hub_stock hs
        LEFT JOIN product_wac pw ON hs.product_id = pw.product_id
      ''');
      final totalStockValue = (stockValRows.first['s'] as num?)?.toDouble() ?? 0.0;

      // 7. Products, Hubs, Vehicles Counts
      final productCountRows = await _db.query(
        "SELECT COUNT(*) as cnt FROM products WHERE is_active = 1",
      );
      final productsCount = (productCountRows.first['cnt'] as int?) ?? 0;

      final warehouseCountRows = await _db.query(
        "SELECT COUNT(*) as cnt FROM hubs WHERE hub_type = 'warehouse' AND is_active = 1",
      );
      final hubsCount = (warehouseCountRows.first['cnt'] as int?) ?? 0;

      final vehicleCountRows = await _db.query(
        "SELECT COUNT(*) as cnt FROM hubs WHERE hub_type = 'vehicle' AND is_active = 1",
      );
      final vehiclesCount = (vehicleCountRows.first['cnt'] as int?) ?? 0;

      // 8. Total Customers & Suppliers
      final custCountRows = await _db.query("SELECT COUNT(*) as cnt FROM customers");
      final totalCustomers = (custCountRows.first['cnt'] as int?) ?? 0;

      final suppCountRows = await _db.query("SELECT COUNT(*) as cnt FROM suppliers WHERE is_active = 1");
      final totalSuppliers = (suppCountRows.first['cnt'] as int?) ?? 0;

      // 9. Total Expenses
      final expRows = await _db.query(
        "SELECT COALESCE(SUM(amount), 0) as s FROM expenses "
        "WHERE COALESCE(cancelled_at, '') = ''$flowWhere",
        flowArgs,
      );
      final totalExpenses = (expRows.first['s'] as num?)?.toDouble() ?? 0.0;

      // 9b. Net profit: sales - cost of goods sold - expenses.
      // Cost of goods comes from the frozen cost of every sold line.
      final cogsRows = await _db.query(
        'SELECT COALESCE(SUM(sl.quantity * sl.wac_at_sale), 0) as s '
        'FROM sale_lines sl JOIN invoices i ON i.id = sl.invoice_id '
        "WHERE COALESCE(i.status, '') != 'cancelled' "
        "AND COALESCE(i.cancelled_at, '') = ''$flowWhere",
        flowArgs,
      );
      final totalCogs = (cogsRows.first['s'] as num?)?.toDouble() ?? 0.0;
      final netProfit = totalSalesAmount - totalCogs - totalExpenses;

      // 10. Today's Movements
      final todaySalesRows = await _db.query(
        "SELECT COALESCE(SUM(amount), 0) as s FROM invoices WHERE date = ? AND status != 'cancelled'",
        [todayStr],
      );
      final todayReturnRows = await _db.query(
        'SELECT COALESCE(SUM(total_amount), 0) as s FROM sale_returns WHERE return_date = ?',
        [todayStr],
      );
      final todaySales =
          ((todaySalesRows.first['s'] as num?)?.toDouble() ?? 0.0) -
          ((todayReturnRows.first['s'] as num?)?.toDouble() ?? 0.0);

      final todayPurchasesRows = await _db.query(
        "SELECT COALESCE(SUM(total_amount), 0) as s FROM purchase_documents WHERE purchase_date = ? AND status = 'posted'",
        [todayStr],
      );
      final todayPurchases = (todayPurchasesRows.first['s'] as num?)?.toDouble() ?? 0.0;

      final todayCollectedRows = await _db.query(
        "SELECT COALESCE(SUM(amount), 0) as s FROM treasury_transactions WHERE date = ? AND transaction_type = 'collection'",
        [todayStr],
      );
      final todayLaterCollectionsRows = await _db.query(
        "SELECT COALESCE(SUM(amount), 0) as s FROM payments "
        "WHERE substr(COALESCE(date, created_at), 1, 10) = ? AND COALESCE(type, 'collect') = 'collect'",
        [todayStr],
      );
      // Cash taken with today's sales + later collections from customers.
      final todayCollected = ((todayCollectedRows.first['s'] as num?)?.toDouble() ?? 0.0) +
          ((todayLaterCollectionsRows.first['s'] as num?)?.toDouble() ?? 0.0);

      final todayExpensesRows = await _db.query(
        "SELECT COALESCE(SUM(amount), 0) as s FROM expenses WHERE date = ?",
        [todayStr],
      );
      final todayExpenses = (todayExpensesRows.first['s'] as num?)?.toDouble() ?? 0.0;

      // 11. Recent Sales
      final recentSalesRows = await _db.query('''
        SELECT id, invoice_number, customer_name, amount, paid_amount, remaining_amount, status, date
        FROM invoices
        ORDER BY date DESC, id DESC
        LIMIT 6
      ''');
      final recentSales = recentSalesRows.map((r) => Map<String, dynamic>.from(r)).toList();

      // 12. Recent Purchases
      final recentPurchasesRows = await _db.query('''
        SELECT p.id, p.document_number, COALESCE(s.name, 'مورد غير محدد') as supplier_name,
               p.total_amount, p.status, p.purchase_date
        FROM purchase_documents p
        LEFT JOIN suppliers s ON p.supplier_id = s.id
        ORDER BY p.purchase_date DESC, p.id DESC
        LIMIT 6
      ''');
      final recentPurchases = recentPurchasesRows.map((r) => Map<String, dynamic>.from(r)).toList();

      // 13. Low Stock Alerts
      final lowStockRows = await _db.query('''
        SELECT p.id, p.name, p.unit, COALESCE(SUM(hs.quantity), 0) as total_qty,
               COALESCE(p.min_stock_alert, 0) as min_alert
        FROM products p
        LEFT JOIN hub_stock hs ON p.id = hs.product_id
        WHERE p.is_active = 1
        GROUP BY p.id
        HAVING total_qty <= min_alert AND min_alert > 0
        LIMIT 8
      ''');
      final lowStockAlerts = lowStockRows.map((r) => Map<String, dynamic>.from(r)).toList();

      emit(
        DashboardLoaded(
          totalSalesAmount: totalSalesAmount,
          totalPurchasesAmount: totalPurchasesAmount,
          treasuryBalance: treasuryBalance,
          customerDebts: customerDebts,
          supplierDebts: supplierDebts,
          totalStockValue: totalStockValue,
          productsCount: productsCount,
          hubsCount: hubsCount,
          vehiclesCount: vehiclesCount,
          recentSales: recentSales,
          recentPurchases: recentPurchases,
          lowStockAlerts: lowStockAlerts,
          totalCustomers: totalCustomers,
          totalSuppliers: totalSuppliers,
          totalExpenses: totalExpenses,
          totalCogs: totalCogs,
          netProfit: netProfit,
          todaySales: todaySales,
          todayPurchases: todayPurchases,
          todayCollected: todayCollected,
          todayExpenses: todayExpenses,
          periodStartIso: flowFrom ?? '',
          periodLabel: flowFrom == null
              ? 'كل الفترة'
              : 'من ${_dayLabel(flowFrom)}',
          closedThroughLabel: lastClose?.label,
          currentMonthClosed: currentMonthClosed,
        ),
      );
    } catch (e) {
      emit(DashboardError(e.toString()));
    }
  }

  /// '1 ديسمبر 2026' from an ISO date.
  static String _dayLabel(String iso) {
    final parts = iso.split('-');
    if (parts.length < 3) return iso;
    const names = [
      '',
      'يناير',
      'فبراير',
      'مارس',
      'إبريل',
      'مايو',
      'يونيو',
      'يوليو',
      'أغسطس',
      'سبتمبر',
      'أكتوبر',
      'نوفمبر',
      'ديسمبر',
    ];
    final month = int.tryParse(parts[1]) ?? 0;
    final day = int.tryParse(parts[2]) ?? 0;
    return '$day ${month >= 1 && month <= 12 ? names[month] : ''} ${parts[0]}';
  }
}
