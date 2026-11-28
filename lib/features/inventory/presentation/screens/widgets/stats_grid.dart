import 'package:flutter/material.dart';
import '../../../../../core/utils/app_colors.dart';
import '../../../domain/entities/inventory.dart';

class StatsGrid extends StatelessWidget {
  final Inventory inventory;
  const StatsGrid({super.key, required this.inventory});

  @override
  Widget build(BuildContext context) {
    final cards = [
      _StatCardData(
        icon: Icons.home_work_rounded,
        label: 'بالمخزن',
        value: inventory.warehouseCrates,
        total: inventory.totalCratesOwned,
        color: AppColors.darkBlue,
        subtitle: 'جاهز للصرف',
      ),
      _StatCardData(
        icon: Icons.people_alt_rounded,
        label: 'عند العملاء',
        value: inventory.customerCrates,
        total: inventory.totalCratesOwned,
        color: const Color(0xff0288D1),
        subtitle: 'قيد الاستخدام',
      ),
      _StatCardData(
        icon: Icons.broken_image_rounded,
        label: 'تالف',
        value: inventory.damagedCrates,
        total: inventory.totalCratesOwned,
        color: AppColors.warning,
        subtitle: 'يحتاج شطب',
      ),
      _StatCardData(
        icon: Icons.search_off_rounded,
        label: 'مفقود',
        value: inventory.lostCrates,
        total: inventory.totalCratesOwned,
        color: AppColors.danger,
        subtitle: 'غير محدد الموقع',
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1.45,
      ),
      itemCount: cards.length,
      itemBuilder: (_, i) => _StatCard(data: cards[i]),
    );
  }
}

class _StatCardData {
  final IconData icon;
  final String label;
  final int value;
  final int total;
  final Color color;
  final String subtitle;

  const _StatCardData({
    required this.icon,
    required this.label,
    required this.value,
    required this.total,
    required this.color,
    required this.subtitle,
  });

  double get pct => total > 0 ? value / total : 0;
}

class _StatCard extends StatelessWidget {
  final _StatCardData data;
  const _StatCard({required this.data});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: data.color.withValues(alpha: 0.08),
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
                  color: data.color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(data.icon, size: 18, color: data.color),
              ),
              const Spacer(),
              Text(
                '${(data.pct * 100).toStringAsFixed(0)}%',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: data.color.withValues(alpha: 0.7),
                ),
              ),
            ],
          ),
          const Spacer(),
          Text(
            '${data.value}',
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 28,
              color: Color(0xff1A1F36),
              height: 1,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            data.label,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 13,
              color: Color(0xff1A1F36),
            ),
          ),
          const SizedBox(height: 2),
          // Mini progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: data.pct.clamp(0.0, 1.0),
              minHeight: 3,
              backgroundColor: data.color.withValues(alpha: 0.1),
              valueColor: AlwaysStoppedAnimation<Color>(data.color),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            data.subtitle,
            style: const TextStyle(fontSize: 11, color: Color(0xff94A3B8)),
          ),
        ],
      ),
    );
  }
}
