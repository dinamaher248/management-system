import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../features/dashboard/presentation/cubit/dashboard_cubit.dart';
import '../../../../../features/dashboard/presentation/cubit/dashboard_state.dart';

class CratesDistributionChart extends StatelessWidget {
  const CratesDistributionChart({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DashboardCubit, DashboardState>(
      builder: (context, state) {
        if (state is DashboardLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        if (state is! DashboardLoaded) {
          return const SizedBox();
        }

        final warehouse = state.warehouseCrates.toDouble();
        final customers = state.customerCrates.toDouble();
        final damaged = state.damagedCrates.toDouble();
        final lost = state.lostCrates.toDouble();
        final total = warehouse + customers + damaged + lost;

        String pct(double v) =>
            total > 0 ? '${(v / total * 100).toStringAsFixed(0)}%' : '0%';

        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              const Text(
                'توزيع الصناديق',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  SizedBox(
                    height: 200,
                    width: 200,
                    child: total == 0
                        ? const Center(child: Text('لا توجد بيانات'))
                        : PieChart(
                            PieChartData(
                              sectionsSpace: 2,
                              centerSpaceRadius: 36,
                              sections: [
                                if (warehouse > 0)
                                  PieChartSectionData(
                                    value: warehouse,
                                    color: const Color(0xff1565C0),
                                    radius: 40,
                                    title: pct(warehouse),
                                    titleStyle: const TextStyle(
                                      fontSize: 10,
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                if (customers > 0)
                                  PieChartSectionData(
                                    value: customers,
                                    color: const Color(0xff16A34A),
                                    radius: 40,
                                    title: pct(customers),
                                    titleStyle: const TextStyle(
                                      fontSize: 10,
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                if (damaged > 0)
                                  PieChartSectionData(
                                    value: damaged,
                                    color: const Color(0xffD97706),
                                    radius: 40,
                                    title: pct(damaged),
                                    titleStyle: const TextStyle(
                                      fontSize: 10,
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                if (lost > 0)
                                  PieChartSectionData(
                                    value: lost,
                                    color: const Color(0xffDC2626),
                                    radius: 40,
                                    title: pct(lost),
                                    titleStyle: const TextStyle(
                                      fontSize: 10,
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _LegendItem(
                          label: 'بالمخزن',
                          value: state.warehouseCrates,
                          color: const Color(0xff1565C0),
                        ),
                        _LegendItem(
                          label: 'عند العملاء',
                          value: state.customerCrates,
                          color: const Color(0xff16A34A),
                        ),
                        _LegendItem(
                          label: 'تالف',
                          value: state.damagedCrates,
                          color: const Color(0xffD97706),
                        ),
                        _LegendItem(
                          label: 'مفقود',
                          value: state.lostCrates,
                          color: const Color(0xffDC2626),
                        ),
                        const Divider(height: 16),
                        _LegendItem(
                          label: 'الإجمالي',
                          value: state.totalCratesOwned,
                          color: const Color(0xff334155),
                          isBold: true,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _LegendItem extends StatelessWidget {
  final String label;
  final int value;
  final Color color;
  final bool isBold;

  const _LegendItem({
    required this.label,
    required this.value,
    required this.color,
    this.isBold = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
                color: const Color(0xff334155),
              ),
            ),
          ),
          Text(
            value.toString(),
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
