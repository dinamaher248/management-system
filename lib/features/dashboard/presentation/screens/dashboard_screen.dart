import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../../../core/di/injection.dart' as di;
import '../../../../core/services/operations_service.dart';
import '../../../../core/services/session_service.dart';
import '../cubit/dashboard_cubit.dart';
import '../cubit/dashboard_state.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final currencyFmt = NumberFormat.currency(symbol: 'ج.م ', decimalDigits: 2);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xffF1F5F9),
        body: RefreshIndicator(
          onRefresh: () async => context.read<DashboardCubit>().load(),
          child: BlocBuilder<DashboardCubit, DashboardState>(
            builder: (context, state) {
              if (state is DashboardLoading) {
                return const Center(child: CircularProgressIndicator());
              }
              if (state is DashboardError) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.error_outline, size: 48, color: Colors.red),
                      const SizedBox(height: 12),
                      Text(state.message, style: const TextStyle(color: Colors.red)),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: () => context.read<DashboardCubit>().load(),
                        child: const Text('إعادة المحاولة'),
                      ),
                    ],
                  ),
                );
              }

              final s = state as DashboardLoaded;

              return SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ─── Header ──────────────────────────────────────────────
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            Text(
                              'لوحة تحكم نظام التوزيع (ERP)',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Color(0xff0F172A),
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'نظرة شاملة ولحظية على المخزون والمبيعات والمشتريات والسيولة النقدية',
                              style: TextStyle(fontSize: 14, color: Color(0xff64748B)),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            if (di.sl<SessionService>().isAdmin) ...[
                              ElevatedButton.icon(
                                onPressed: () => _toggleMonthClose(context, s),
                                icon: Icon(
                                  s.currentMonthClosed
                                      ? Icons.lock_open_rounded
                                      : Icons.event_available_rounded,
                                  size: 18,
                                ),
                                label: Text(
                                  s.currentMonthClosed ? 'فتح الشهر' : 'تقفيل الشهر',
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: s.currentMonthClosed
                                      ? const Color(0xff64748B)
                                      : const Color(0xff0F766E),
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 18, vertical: 12),
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10)),
                                ),
                              ),
                              const SizedBox(width: 10),
                            ],
                            ElevatedButton.icon(
                          onPressed: () => context.read<DashboardCubit>().load(),
                          icon: const Icon(Icons.refresh_rounded, size: 18),
                          label: const Text('تحديث البيانات'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xff1565C0),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // ─── Period strip: what the numbers below cover ─────────
                    Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      decoration: BoxDecoration(
                        color: s.currentMonthClosed
                            ? const Color(0xffFEF3C7)
                            : const Color(0xffECFDF5),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: s.currentMonthClosed
                              ? const Color(0xffF59E0B)
                              : const Color(0xff10B981),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            s.currentMonthClosed
                                ? Icons.lock_outline
                                : Icons.calendar_month_rounded,
                            size: 20,
                            color: s.currentMonthClosed
                                ? const Color(0xffB45309)
                                : const Color(0xff047857),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              s.currentMonthClosed
                                  ? 'الشهر الحالي مقفول — الأرقام اللي تحت بتاعة ${s.periodLabel}. افتح الشهر لو محتاج تسجل فيه.'
                                  : 'الأرقام اللي تحت بتاعة ${s.periodLabel}'
                                      '${s.closedThroughLabel == null ? '' : ' (آخر شهر مقفول: ${s.closedThroughLabel})'}',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: s.currentMonthClosed
                                    ? const Color(0xff92400E)
                                    : const Color(0xff065F46),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // ─── Today's Strip ───────────────────────────────────────
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xffE2E8F0)),
                      ),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            const Icon(Icons.today_rounded, color: Color(0xff1565C0), size: 22),
                            const SizedBox(width: 10),
                            const Text(
                              'حركة اليوم:',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xff1E293B)),
                            ),
                            const SizedBox(width: 24),
                            _miniTodayStat('مبيعات اليوم', s.todaySales, Colors.green),
                            const SizedBox(width: 24),
                            _miniTodayStat('مشتريات اليوم', s.todayPurchases, Colors.blue),
                            const SizedBox(width: 24),
                            _miniTodayStat('تحصيلات الخزينة', s.todayCollected, Colors.teal),
                            const SizedBox(width: 24),
                            _miniTodayStat('مصاريف اليوم', s.todayExpenses, Colors.deepOrange),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // ─── Main KPI Cards Grid ──────────────────────────────────
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final crossAxisCount = constraints.maxWidth > 1100 ? 4 : (constraints.maxWidth > 700 ? 2 : 1);
                        return GridView.count(
                          crossAxisCount: crossAxisCount,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisSpacing: 16,
                          mainAxisSpacing: 16,
                          childAspectRatio: 2.1,
                          children: [
                            _kpiCard(
                              title: 'صافي الربح',
                              value: currencyFmt.format(s.netProfit),
                              icon: Icons.trending_up_rounded,
                              color: s.netProfit >= 0
                                  ? const Color(0xff15803D)
                                  : const Color(0xffB91C1C),
                              bgColor: s.netProfit >= 0
                                  ? const Color(0xffDCFCE7)
                                  : const Color(0xffFEE2E2),
                            ),
                            _kpiCard(
                              title: 'إجمالي المبيعات',
                              value: currencyFmt.format(s.totalSalesAmount),
                              icon: Icons.point_of_sale_rounded,
                              color: const Color(0xff16A34A),
                              bgColor: const Color(0xffDCFCE7),
                            ),
                            _kpiCard(
                              title: 'إجمالي المشتريات',
                              value: currencyFmt.format(s.totalPurchasesAmount),
                              icon: Icons.shopping_cart_rounded,
                              color: const Color(0xff2563EB),
                              bgColor: const Color(0xffDBEAFE),
                            ),
                            _kpiCard(
                              title: 'رصيد الخزينة المتاح',
                              value: currencyFmt.format(s.treasuryBalance),
                              icon: Icons.account_balance_wallet_rounded,
                              color: s.treasuryBalance >= 0 ? const Color(0xff0D9488) : Colors.red,
                              bgColor: s.treasuryBalance >= 0 ? const Color(0xffCCFBF1) : const Color(0xffFEE2E2),
                            ),
                            _kpiCard(
                              title: 'قيمة بضاعة المخزون (WAC)',
                              value: currencyFmt.format(s.totalStockValue),
                              icon: Icons.inventory_2_rounded,
                              color: const Color(0xff7C3AED),
                              bgColor: const Color(0xffF3E8FF),
                            ),
                            _kpiCard(
                              title: 'مديونيات العملاء',
                              value: currencyFmt.format(s.customerDebts),
                              icon: Icons.assignment_late_rounded,
                              color: const Color(0xffD97706),
                              bgColor: const Color(0xffFEF3C7),
                            ),
                            _kpiCard(
                              title: 'مستحقات الموردين',
                              value: currencyFmt.format(s.supplierDebts),
                              icon: Icons.local_shipping_rounded,
                              color: const Color(0xffDC2626),
                              bgColor: const Color(0xffFEE2E2),
                            ),
                            _kpiCard(
                              title: 'الأصناف والمنتجات',
                              value: '${s.productsCount} صنف نشط',
                              icon: Icons.category_rounded,
                              color: const Color(0xff0284C7),
                              bgColor: const Color(0xffE0F2FE),
                            ),
                            _kpiCard(
                              title: 'المستودعات والسيارات',
                              value: '${s.hubsCount} مخازن  ·  ${s.vehiclesCount} سيارات',
                              icon: Icons.warehouse_rounded,
                              color: const Color(0xff475569),
                              bgColor: const Color(0xffF1F5F9),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 24),

                    // ─── Low Stock Alerts (If Any) ───────────────────────────
                    if (s.lowStockAlerts.isNotEmpty) ...[
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xffFFFBEB),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xffFDE68A)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.warning_amber_rounded, color: Color(0xffD97706), size: 22),
                                const SizedBox(width: 8),
                                const Text(
                                  'تنبيهات نقص المخزون (أصناف اقتربت من حد الطلب):',
                                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xff92400E)),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 12,
                              runSpacing: 8,
                              children: s.lowStockAlerts.map((prod) {
                                final name = prod['name'] ?? '';
                                final qty = (prod['total_qty'] as num?)?.toDouble() ?? 0;
                                final minAlert = (prod['min_alert'] as num?)?.toDouble() ?? 0;
                                final unit = prod['unit'] ?? '';
                                return Chip(
                                  backgroundColor: Colors.white,
                                  side: const BorderSide(color: Color(0xffFCD34D)),
                                  avatar: const Icon(Icons.priority_high_rounded, color: Colors.red, size: 16),
                                  label: Text(
                                    '$name: متاح $qty $unit (الحد الأدنى: $minAlert)',
                                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xff78350F)),
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],

                    // ─── Two Tables: Recent Sales & Recent Purchases ───────────
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final isDesktop = constraints.maxWidth > 950;
                        if (isDesktop) {
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: _buildRecentSalesCard(s.recentSales, currencyFmt)),
                              const SizedBox(width: 20),
                              Expanded(child: _buildRecentPurchasesCard(s.recentPurchases, currencyFmt)),
                            ],
                          );
                        } else {
                          return Column(
                            children: [
                              _buildRecentSalesCard(s.recentSales, currencyFmt),
                              const SizedBox(height: 20),
                              _buildRecentPurchasesCard(s.recentPurchases, currencyFmt),
                            ],
                          );
                        }
                      },
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _miniTodayStat(String label, double amount, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text('$label: ', style: const TextStyle(fontSize: 13, color: Color(0xff64748B))),
        Text(
          '${amount.toStringAsFixed(amount % 1 == 0 ? 0 : 2)} ج.م',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: color),
        ),
      ],
    );
  }

  Widget _kpiCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    required Color bgColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xffE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontSize: 13, color: Color(0xff64748B), fontWeight: FontWeight.w500),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Color(0xff0F172A)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentSalesCard(List<Map<String, dynamic>> sales, NumberFormat fmt) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xffE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              Text(
                'أحدث فواتير المبيعات',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xff0F172A)),
              ),
              Icon(Icons.receipt_long_rounded, color: Color(0xff1565C0), size: 20),
            ],
          ),
          const SizedBox(height: 16),
          if (sales.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 30),
              child: Center(
                child: Text('لا توجد فواتير مبيعات مسجلة حتى الآن', style: TextStyle(color: Colors.grey)),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: sales.length,
              separatorBuilder: (_, __) => const Divider(height: 16, color: Color(0xffF1F5F9)),
              itemBuilder: (context, idx) {
                final inv = sales[idx];
                final number = inv['invoice_number'] ?? '';
                final customer = inv['customer_name'] ?? 'عميل غير مسجل';
                final amount = (inv['amount'] as num?)?.toDouble() ?? 0.0;
                final remaining = (inv['remaining_amount'] as num?)?.toDouble() ?? 0.0;
                final date = inv['date'] ?? '';

                return Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: const Color(0xffE0F2FE),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.receipt_rounded, color: Color(0xff0284C7), size: 18),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('$number · $customer',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xff1E293B))),
                          const SizedBox(height: 2),
                          Text(date, style: const TextStyle(fontSize: 11, color: Color(0xff94A3B8))),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(fmt.format(amount),
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xff16A34A))),
                        if (remaining > 0)
                          Text('متبقي: ${fmt.format(remaining)}',
                              style: const TextStyle(fontSize: 11, color: Colors.orange)),
                      ],
                    ),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildRecentPurchasesCard(List<Map<String, dynamic>> purchases, NumberFormat fmt) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xffE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              Text(
                'أحدث أذونات الشراء',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xff0F172A)),
              ),
              Icon(Icons.shopping_bag_rounded, color: Color(0xff2563EB), size: 20),
            ],
          ),
          const SizedBox(height: 16),
          if (purchases.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 30),
              child: Center(
                child: Text('لا توجد أذونات شراء مسجلة حتى الآن', style: TextStyle(color: Colors.grey)),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: purchases.length,
              separatorBuilder: (_, __) => const Divider(height: 16, color: Color(0xffF1F5F9)),
              itemBuilder: (context, idx) {
                final po = purchases[idx];
                final number = po['document_number'] ?? '';
                final supplier = po['supplier_name'] ?? 'مورد غير محدد';
                final total = (po['total_amount'] as num?)?.toDouble() ?? 0.0;
                final date = po['purchase_date'] ?? '';

                return Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: const Color(0xffF3E8FF),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.local_shipping_rounded, color: Color(0xff7C3AED), size: 18),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('$number · $supplier',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xff1E293B))),
                          const SizedBox(height: 2),
                          Text(date, style: const TextStyle(fontSize: 11, color: Color(0xff94A3B8))),
                        ],
                      ),
                    ),
                    Text(fmt.format(total),
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xff2563EB))),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }

  /// Closes the current month, or opens it again when it is already closed.
  /// The dashboard's flows restart from the first day after the close; balances,
  /// quantities and credit carry over untouched.
  Future<void> _toggleMonthClose(BuildContext context, DashboardLoaded s) async {
    final ops = di.sl<OperationsService>();
    final session = di.sl<SessionService>();
    final now = DateTime.now();
    final period = '${now.year}-${now.month.toString().padLeft(2, '0')}';

    if (s.currentMonthClosed) {
      final open = await showDialog<bool>(
        context: context,
        builder: (dCtx) => AlertDialog(
          title: const Text('فتح الشهر'),
          content: const Text(
            'الشهر هيتفتح تاني والتسجيل فيه هيرجع. الأرقام هتتحسب من البيانات زي ما هي.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dCtx).pop(false),
              child: const Text('رجوع'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dCtx).pop(true),
              child: const Text('فتح الشهر'),
            ),
          ],
        ),
      );
      if (open != true) return;
      await ops.reopenMonth(period);
      if (context.mounted) context.read<DashboardCubit>().load();
      return;
    }

    final ok = await showDialog<bool>(
      context: context,
      builder: (dCtx) => AlertDialog(
        title: const Text('تقفيل الشهر'),
        content: Text(
          'هيتسجل تقفيل الشهر بأرقامه الحالية:\\n'
          '• المبيعات: ${s.totalSalesAmount.toStringAsFixed(2)}\\n'
          '• المشتريات: ${s.totalPurchasesAmount.toStringAsFixed(2)}\\n'
          '• المصروفات: ${s.totalExpenses.toStringAsFixed(2)}\\n'
          '• صافي الربح: ${s.netProfit.toStringAsFixed(2)}\\n\\n'
          'الأرصدة والكميات والآجل بتنتقل للشهر الجديد زي ما هي، '
          'واللوحة تبدأ من أول الشهر الجديد. بعد التقفيل مينفعش تتسجل '
          'عمليات بتاريخ الشهر المقفول إلا لما تفتحه تاني.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dCtx).pop(false),
            child: const Text('رجوع'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xff0F766E)),
            onPressed: () => Navigator.of(dCtx).pop(true),
            child: const Text('تقفيل الشهر'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ops.closeMonth(
        period: period,
        closedBy: session.user?.id,
        closedByName: session.userName,
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم تقفيل الشهر'),
            backgroundColor: Color(0xff0F766E),
          ),
        );
        context.read<DashboardCubit>().load();
      }
    } on OperationException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: Colors.red),
        );
      }
    }
  }
}
