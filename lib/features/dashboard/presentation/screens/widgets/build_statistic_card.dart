import 'package:crates_management_system/features/dashboard/presentation/cubit/dashboard_state.dart'
    show DashboardLoaded;
import 'package:flutter/material.dart';

import '../../../../../core/utils/app_colors.dart';

class BuildStaticCard extends StatelessWidget {
  const BuildStaticCard({super.key, required this.s});

  final DashboardLoaded s;

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 4,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      childAspectRatio: 2.1,
      children: [
        metricCard(
          title: "العملاء",
          value: s.totalCustomers.toString(),
          icon: Icons.people,
          color: AppColors.success,
        ),
        metricCard(
          title: "الصناديق بالمخزن",
          value: s.warehouseCrates
              .toString(), // (s.totalCratesOwned - s.customerCrates).toString(),
          icon: Icons.inventory_2,
          color: AppColors.primary,
        ),
        metricCard(
          title: "الصناديق لدى العملاء",
          value: s.customerCrates.toString(),
          icon: Icons.people_outline,
          color: const Color.fromARGB(255, 85, 93, 205),
        ),
        metricCard(
          title: "إجمالي الصناديق",
          value: s.totalCratesOwned.toString(),
          icon: Icons.all_inbox,
          color: AppColors.success,
        ),
        // metricCard(
        //   title: 'إجمالي الفواتير',
        //   value: s.totalInvoices.toString(),
        //   icon: Icons.receipt_long,
        //   color: Colors.redAccent,
        // ),
        metricCard(
          title: 'إجمالي المبيعات',
          value: s.totalSalesAmount.toStringAsFixed(0),
          icon: Icons.payments,
          color: AppColors.warning,
        ),
        metricCard(
          title: "إجمالي الوارد (التحصيل)", // المدفوعات
          value: s.totalPayments.toStringAsFixed(0),
          icon: Icons.account_balance_wallet,
          color: AppColors.purple,
        ),
        metricCard(
          title: " المستحقات المتبقية",
          value: s.totalOutstanding.toStringAsFixed(0),
          icon: Icons.warning_amber,
          color: AppColors.danger,
        ),
        // metricCard(
        //   title: 'إجمالي المبيعات',
        //   value: s.totalSalesAmount.toStringAsFixed(0),
        //   icon: Icons.payments,
        //   color: AppColors.warning,
        // ),
        // عشان يحسبله الاقفاص اللي مرجعتش وخدنا بدالها فلوس
        // metricCard(
        //   title: 'الأقفاص المباعة',
        //   value: s.totalCratesSold.toString(),
        //   icon: Icons.inventory_2,
        //   color: Colors.blue,
        // ),
        metricCard(
          title: "إجمالي المصاريف الكلية",
          value: s.totalExpenses.toStringAsFixed(0),
          icon: Icons.account_balance_wallet_rounded,
          color: const Color(0xffE65100),
        ),
        metricCard(
          title: "صافي الربح",
          value: s.netProfit.toStringAsFixed(0),
          icon: Icons.trending_up_rounded,
          color: s.netProfit >= 0
              ? const Color.fromARGB(255, 30, 154, 36)
              : AppColors.danger,
        ),
      ],
    );
  }
}

Widget metricCard({
  required String title,
  required String value,
  required IconData icon,
  required Color color,
}) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: .05),
          blurRadius: 20,
          offset: const Offset(0, 8),
        ),
      ],
    ),
    child: Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: color.withValues(alpha: .12),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: color, size: 26),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min, // ← المهم
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  color: Colors.black,
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis, // ← يقطع لو طال
              ),
              const SizedBox(height: 4),
              FittedBox(
                // ← يصغّر الرقم تلقائياً لو كبر
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  value,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
