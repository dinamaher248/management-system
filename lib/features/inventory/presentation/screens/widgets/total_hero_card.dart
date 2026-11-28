import 'package:flutter/material.dart';
import '../../../../../core/utils/app_colors.dart';
import '../../../domain/entities/inventory.dart';

class TotalHeroCard extends StatelessWidget {
  final Inventory inventory;
  const TotalHeroCard({super.key, required this.inventory});

  @override
  Widget build(BuildContext context) {
    final usedPct = inventory.totalCratesOwned > 0
        ? ((inventory.customerCrates +
                      inventory.damagedCrates +
                      inventory.lostCrates) /
                  inventory.totalCratesOwned *
                  100)
              .toStringAsFixed(0)
        : '0';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.darkBlue, Color(0xFF1565C0)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.35),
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
              const Icon(
                Icons.inventory_2_rounded,
                color: Colors.white70,
                size: 16,
              ),
              const SizedBox(width: 6),
              const Text(
                'إجمالي الأقفاص المملوكة',
                style: TextStyle(color: Colors.white70, fontSize: 13),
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
                child: Text(
                  '$usedPct% مُوزَّع',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${inventory.totalCratesOwned}',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 48,
              height: 1,
            ),
          ),
          const Text(
            'قفص',
            style: TextStyle(color: Colors.white60, fontSize: 14),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _MiniStat(
                icon: Icons.home_work_rounded,
                label: 'بالمخزن',
                value: '${inventory.warehouseCrates}',
                color: Colors.white,
              ),
              _VerticalDivider(),
              _MiniStat(
                icon: Icons.people_rounded,
                label: 'عند العملاء',
                value: '${inventory.customerCrates}',
                color: Colors.white,
              ),
              _VerticalDivider(),
              _MiniStat(
                icon: Icons.report_problem_rounded,
                label: 'خسائر',
                value: '${inventory.damagedCrates + inventory.lostCrates}',
                color: Colors.orangeAccent,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _MiniStat({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, size: 16, color: color.withValues(alpha: 0.8)),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w700,
              fontSize: 18,
            ),
          ),
          Text(
            label,
            style: TextStyle(color: color.withValues(alpha: 0.6), fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _VerticalDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 40,
      color: Colors.white.withValues(alpha: 0.2),
    );
  }
}
