import 'package:flutter/material.dart';

import '../../cubit/dashboard_state.dart';

class CurrentMonthCard extends StatelessWidget {
  final DashboardLoaded s;
  const CurrentMonthCard({super.key, required this.s});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    const monthNames = [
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
    final monthLabel = '${monthNames[now.month]} ${now.year}';
    final isProfit = s.currentMonthProfit >= 0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isProfit
              ? [const Color(0xff14532D), const Color(0xff16A34A)]
              : [const Color(0xff7F1D1D), const Color(0xffDC2626)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color:
                (isProfit ? const Color(0xff16A34A) : const Color(0xffDC2626))
                    .withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.calendar_month_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'ملخص الشهر الحالي',
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  Text(
                    monthLabel,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  isProfit ? '📈 رابح' : '📉 خسران',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _StatItem(
                  label: 'المبيعات',
                  value: s.currentMonthSales,
                  icon: Icons.receipt_long_rounded,
                ),
              ),
              _divider(),
              Expanded(
                child: _StatItem(
                  label: 'التحصيل',
                  value: s.currentMonthCollected,
                  icon: Icons.payments_rounded,
                ),
              ),
              _divider(),
              Expanded(
                child: _StatItem(
                  label: 'ديون مراد تحصيلها من العملاء',
                  value: s.outstandingDebtThisMonth,
                  icon: Icons.attach_money_outlined,
                  isWarning: true,
                ),
              ),
              _divider(),
              Expanded(
                child: _StatItem(
                  label: 'المصاريف',
                  value: s.currentMonthExpenses,
                  icon: Icons.account_balance_wallet_rounded,
                  isWarning: true,
                ),
              ),
              _divider(),
              Expanded(
                child: _StatItem(
                  label: 'صافي الربح',
                  value: s.currentMonthProfit,
                  icon: Icons.trending_up_rounded,
                  isBig: true,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _divider() => Container(width: 1, height: 60, color: Colors.white24);
}

class _StatItem extends StatelessWidget {
  final String label;
  final double value;
  final IconData icon;
  final bool isWarning;
  final bool isBig;

  const _StatItem({
    required this.label,
    required this.value,
    required this.icon,
    this.isWarning = false,
    this.isBig = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: Colors.white70, size: 18),
        const SizedBox(height: 6),
        Text(
          '${value.toStringAsFixed(0)} ج',
          style: TextStyle(
            color: Colors.white,
            fontSize: isBig ? 17 : 15,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(color: Colors.white60, fontSize: 11),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
