import 'package:flutter/material.dart';

class DailySalesCard extends StatelessWidget {
  final double todaySales;
  final double todayCollected;
  final double todayExpenses;

  const DailySalesCard({
    super.key,
    required this.todaySales,
    required this.todayCollected,
    this.todayExpenses = 0,
  });

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final dateStr =
        '${today.day.toString().padLeft(2, '0')}/${today.month.toString().padLeft(2, '0')}/${today.year}';

    final double todayProfit = todaySales - todayExpenses;
    final bool isProfit = todayProfit >= 0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xff1565C0), Color(0xff1976D2)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xff1565C0).withValues(alpha: 0.3),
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
              const Icon(Icons.today_rounded, color: Colors.white70, size: 18),
              const SizedBox(width: 8),
              Text(
                'مبيعات اليوم — $dateStr',
                style: const TextStyle(color: Colors.white70, fontSize: 14),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'اليوم',
                  style: TextStyle(color: Colors.white, fontSize: 11),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _DailyStat(
                  label: 'إجمالي المبيعات',
                  value: '${todaySales.toStringAsFixed(0)} ج',
                  icon: Icons.eco_rounded,
                ),
              ),
              Container(width: 1, height: 50, color: Colors.white24),
              Expanded(
                child: _DailyStat(
                  label: 'المحصّل اليوم',
                  value: '${todayCollected.toStringAsFixed(0)} ج',
                  icon: Icons.payments_rounded,
                ),
              ),
              Container(width: 1, height: 50, color: Colors.white24),
              Expanded(
                child: _DailyStat(
                  label: 'المتبقي \n(ديون مراد تحصيلها من العملاء اليوم)',
                  value:
                      '${(todaySales - todayCollected).clamp(0, double.infinity).toStringAsFixed(0)} ج',
                  icon: Icons.attach_money_outlined,
                  isWarning: todaySales > todayCollected,
                ),
              ),
              Container(width: 1, height: 50, color: Colors.white24),

              Expanded(
                child: _DailyStat(
                  label: 'مصاريف اليوم',
                  value: '${todayExpenses.toStringAsFixed(0)} ج',
                  icon: Icons.account_balance_wallet_rounded,
                  // isWarning: todayExpenses > 0,
                ),
              ),
              Container(width: 1, height: 50, color: Colors.white24),
              Expanded(
                child: _DailyStat(
                  label: 'الربح اليومي\n(المبيعات - المصاريف)',
                  value: '${todayProfit.toStringAsFixed(0)} ج',
                  icon: Icons.trending_up_rounded,
                  isWarning: !isProfit,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DailyStat extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final bool isWarning;

  const _DailyStat({
    required this.label,
    required this.value,
    required this.icon,
    this.isWarning = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(
          icon,
          color: isWarning ? Colors.orangeAccent : Colors.white70,
          size: 20,
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style: TextStyle(
            color: isWarning ? Colors.orangeAccent : Colors.white,
            fontSize: 18,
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
