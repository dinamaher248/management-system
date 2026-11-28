import 'package:flutter/material.dart';
import '../../../../../core/utils/app_colors.dart';

class DistributionBar extends StatelessWidget {
  final double warehousePct;
  final double customerPct;
  final double damagedLostPct;

  const DistributionBar({
    super.key,
    required this.warehousePct,
    required this.customerPct,
    required this.damagedLostPct,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.pie_chart_outline_rounded,
                size: 16,
                color: AppColors.primary,
              ),
              const SizedBox(width: 6),
              const Text(
                'توزيع الأقفاص',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: Color(0xff1A1F36),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Bar
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Row(
              children: [
                if (warehousePct > 0)
                  Expanded(
                    flex: (warehousePct * 100).round(),
                    child: Container(height: 16, color: AppColors.darkBlue),
                  ),
                if (customerPct > 0)
                  Expanded(
                    flex: (customerPct * 100).round(),
                    child: Container(
                      height: 16,
                      color: const Color(0xff42A5F5),
                    ),
                  ),
                if (damagedLostPct > 0)
                  Expanded(
                    flex: (damagedLostPct * 100).round(),
                    child: Container(
                      height: 16,
                      color: AppColors.danger.withValues(alpha: 0.7),
                    ),
                  ),
                if (warehousePct + customerPct + damagedLostPct < 1)
                  Expanded(
                    flex:
                        ((1 - warehousePct - customerPct - damagedLostPct) *
                                100)
                            .round()
                            .clamp(1, 100),
                    child: Container(height: 16, color: Colors.grey.shade200),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _BarLegend(
                color: AppColors.darkBlue,
                label: 'المخزن',
                pct: warehousePct,
              ),
              const SizedBox(width: 16),
              _BarLegend(
                color: const Color(0xff42A5F5),
                label: 'العملاء',
                pct: customerPct,
              ),
              const SizedBox(width: 16),
              _BarLegend(
                color: AppColors.danger,
                label: 'خسائر',
                pct: damagedLostPct,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BarLegend extends StatelessWidget {
  final Color color;
  final String label;
  final double pct;
  const _BarLegend({
    required this.color,
    required this.label,
    required this.pct,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          '$label ${(pct * 100).toStringAsFixed(0)}%',
          style: const TextStyle(fontSize: 11, color: Color(0xff64748B)),
        ),
      ],
    );
  }
}
