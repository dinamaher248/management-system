import 'package:equatable/equatable.dart';

abstract class DashboardState extends Equatable {
  const DashboardState();

  @override
  List<Object?> get props => [];
}

class DashboardLoading extends DashboardState {}

class MonthlyReport {
  final int year;
  final int month;
  final double totalSales;
  final double totalCollected;
  final double totalExpenses;
  final double netProfit;
  final String snapshotAt;

  const MonthlyReport({
    required this.year,
    required this.month,
    required this.totalSales,
    required this.totalCollected,
    required this.totalExpenses,
    required this.netProfit,
    required this.snapshotAt,
  });

  double get remaining {
    final r = totalSales - totalCollected;
    return r < 0 ? 0 : r;
  }

  double get actualNetProfit => totalSales - totalExpenses;

  String get monthLabel {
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
    return '${names[month]} $year';
  }
}

class DashboardLoaded extends DashboardState {
  // ─── مقاييس نظام التوزيع ERP الحية ──────────────────────────
  final double totalSalesAmount;
  final double totalPurchasesAmount;
  final double treasuryBalance;
  final double customerDebts;
  final double supplierDebts;
  final double totalStockValue;
  final int productsCount;
  final int hubsCount;
  final int vehiclesCount;
  final List<Map<String, dynamic>> recentSales;
  final List<Map<String, dynamic>> recentPurchases;
  final List<Map<String, dynamic>> lowStockAlerts;

  final int totalCustomers;
  final int totalSuppliers;
  final double totalExpenses;

  /// تكلفة البضاعة المباعة, from the frozen cost of every sold line.
  final double totalCogs;

  /// صافي الربح = المبيعات - تكلفة البضاعة المباعة - المصروفات.
  final double netProfit;

  final double todaySales;
  final double todayPurchases;
  final double todayCollected;
  final double todayExpenses;

  /// أول يوم في الفترة المفتوحة: اليوم اللي بعد آخر شهر مقفول، أو '' لو مفيش
  /// شهر مقفول لسه (يعني الأرقام من أول التشغيل).
  final String periodStartIso;

  /// 'كل الفترة' أو 'من 1 ديسمبر 2026'.
  final String periodLabel;

  /// اسم آخر شهر مقفول، أو null.
  final String? closedThroughLabel;

  /// هل الشهر الحالي نفسه مقفول؟
  final bool currentMonthClosed;

  // الحقول القديمة لحفظ التوافق البرمجي التام دون كسر أي كود
  final int totalCratesSold;
  final double totalPayments;
  final double totalOutstanding;
  final int totalCratesOwned;
  final int warehouseCrates;
  final int customerCrates;
  final int damagedCrates;
  final int lostCrates;
  final int activeCustomers;
  final int totalInvoices;
  final double currentMonthSales;
  final double currentMonthCollected;
  final double currentMonthExpenses;
  final List<MonthlyReport> monthlyReports;

  double get todayProfit => todaySales - todayExpenses;
  double get outstandingDebtThisMonth =>
      currentMonthSales - currentMonthCollected;
  double get currentMonthProfit =>
      (outstandingDebtThisMonth + currentMonthCollected) -
      currentMonthExpenses;

  const DashboardLoaded({
    required this.totalSalesAmount,
    required this.totalPurchasesAmount,
    required this.treasuryBalance,
    required this.customerDebts,
    required this.supplierDebts,
    required this.totalStockValue,
    required this.productsCount,
    required this.hubsCount,
    required this.vehiclesCount,
    this.recentSales = const [],
    this.recentPurchases = const [],
    this.lowStockAlerts = const [],
    required this.totalCustomers,
    required this.totalSuppliers,
    this.totalExpenses = 0.0,
    this.totalCogs = 0.0,
    this.netProfit = 0.0,
    this.todaySales = 0.0,
    this.todayPurchases = 0.0,
    this.todayCollected = 0.0,
    this.todayExpenses = 0.0,
    this.periodStartIso = '',
    this.periodLabel = 'كل الفترة',
    this.closedThroughLabel,
    this.currentMonthClosed = false,
    this.totalCratesSold = 0,
    this.totalPayments = 0.0,
    this.totalOutstanding = 0.0,
    this.totalCratesOwned = 0,
    this.warehouseCrates = 0,
    this.customerCrates = 0,
    this.damagedCrates = 0,
    this.lostCrates = 0,
    this.activeCustomers = 0,
    this.totalInvoices = 0,
    this.currentMonthSales = 0.0,
    this.currentMonthCollected = 0.0,
    this.currentMonthExpenses = 0.0,
    this.monthlyReports = const [],
  });

  @override
  List<Object?> get props => [
        totalSalesAmount,
        totalPurchasesAmount,
        treasuryBalance,
        customerDebts,
        supplierDebts,
        totalStockValue,
        productsCount,
        hubsCount,
        vehiclesCount,
        recentSales.length,
        recentPurchases.length,
        lowStockAlerts.length,
        totalCustomers,
        totalSuppliers,
        totalExpenses,
        totalCogs,
        netProfit,
        periodStartIso,
        currentMonthClosed,
        monthlyReports.length,
      ];
}

class DashboardError extends DashboardState {
  final String message;

  const DashboardError(this.message);

  @override
  List<Object?> get props => [message];
}
