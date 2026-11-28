import 'package:flutter/material.dart';
import '../../../../../core/utils/app_colors.dart';
import '../../../domain/entities/inventory.dart';

class LossesCard extends StatelessWidget {
  final Inventory inventory;
  const LossesCard({super.key, required this.inventory});

  @override
  Widget build(BuildContext context) {
    // إجمالي الخسائر = تالف + مفقود
    final totalLosses = inventory.damagedCrates + inventory.lostCrates;

    // نسبة الخسائر من إجمالي الأقفاص
    final lossPct = inventory.totalCratesOwned > 0
        ? totalLosses / inventory.totalCratesOwned
        : 0.0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.danger.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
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
                  color: AppColors.danger.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.warning_amber_rounded,
                  color: AppColors.danger,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              const Text(
                'إجمالي الخسائر',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: Color(0xff1A1F36),
                ),
              ),
              const Spacer(),
              Text(
                '$totalLosses قفص',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                  color: AppColors.danger,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _LossItem(
                  label: 'تالف',
                  value: inventory.damagedCrates,
                  total: inventory.totalCratesOwned,
                  icon: Icons.broken_image_rounded,
                  color: AppColors.warning,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _LossItem(
                  label: 'مفقود',
                  value: inventory.lostCrates,
                  total: inventory.totalCratesOwned,
                  icon: Icons.search_off_rounded,
                  color: AppColors.danger,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // شريط الخسائر
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: lossPct.clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: const Color(0xffF1F5F9),
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.danger),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'نسبة الخسائر: ${(lossPct * 100).toStringAsFixed(1)}% من إجمالي ${inventory.totalCratesOwned} قفص',
            style: const TextStyle(fontSize: 12, color: Color(0xff94A3B8)),
          ),
          const SizedBox(height: 12),
          // تنبيه عند تجاوز 5%
          if (lossPct > 0.05)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.danger.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.danger.withValues(alpha: 0.2)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline,
                    color: AppColors.danger,
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'تحذير: نسبة الخسائر تجاوزت 5% من إجمالي الأقفاص. يُنصح بمراجعة سجلات الاستلام.',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.danger.withValues(alpha: 0.8),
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
}

class _LossItem extends StatelessWidget {
  final String label;
  final int value;
  final int total;
  final IconData icon;
  final Color color;
  const _LossItem({
    required this.label,
    required this.value,
    required this.total,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    // نسبة هذا النوع من الخسائر
    final pct = total > 0 ? value / total : 0.0;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 16),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '$value قفص',
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w800,
              fontSize: 20,
            ),
          ),
          Text(
            '${(pct * 100).toStringAsFixed(1)}% من الإجمالي',
            style: const TextStyle(fontSize: 11, color: Color(0xff94A3B8)),
          ),
        ],
      ),
    );
  }
}
