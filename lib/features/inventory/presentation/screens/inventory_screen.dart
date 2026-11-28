import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/app_colors.dart';
import '../../../../core/utils/widgets/app_bar_widget.dart';
import '../../domain/entities/inventory.dart';
import '../cubit/inventory_cubit.dart';
import '../cubit/inventory_state.dart';
import 'widgets/crisis_banner.dart';
import 'widgets/distribution_bar.dart';
import 'widgets/inventory_edit_dialog.dart';
import 'widgets/losses_card.dart';
import 'widgets/total_hero_card.dart';

class InventoryScreen extends StatelessWidget {
  const InventoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: _buildAppBar(context),
        body: BlocBuilder<InventoryCubit, InventoryState>(
          builder: (context, state) {
            if (state is InventoryLoading) return const _LoadingView();
            if (state is InventoryError) return _ErrorView(state.message);
            if (state is InventoryLoaded) {
              return _InventoryBody(inventory: state.inventory);
            }
            return const SizedBox();
          },
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return SharedAppBar(
      title: 'إدارة المخزون',
      icon: Icons.warehouse_rounded,
      actions: [
        BlocBuilder<InventoryCubit, InventoryState>(
          builder: (context, state) => AppBarActionButton(
            icon: Icons.sync_rounded,
            tooltip: 'مزامنة مع العملاء',
            onPressed: () => context.read<InventoryCubit>().syncWithCustomers(),
          ),
        ),
        BlocBuilder<InventoryCubit, InventoryState>(
          builder: (context, state) => AppBarActionButton(
            icon: Icons.edit_rounded,
            tooltip: 'تعديل الخسائر',
            onPressed: () async {
              if (state is! InventoryLoaded) return;
              final result = await showDialog<Map<String, int>>(
                context: context,
                builder: (_) => InventoryEditDialog(
                  currentDamaged: state.inventory.damagedCrates,
                  currentLost: state.inventory.lostCrates,
                ),
              );
              if (result != null && context.mounted) {
                await context.read<InventoryCubit>().updateLosses(
                  damaged: result['damaged']!,
                  lost: result['lost']!,
                );
              }
            },
          ),
        ),
        BlocBuilder<InventoryCubit, InventoryState>(
          builder: (context, state) => AppBarActionButton(
            icon: Icons.refresh_rounded,
            tooltip: 'تحديث',
            onPressed: () => context.read<InventoryCubit>().load(),
          ),
        ),
        const SizedBox(width: 8),
      ],
    );
  }
}

// ─── Main Body ────────────────────────────────────────────────────────────────
class _InventoryBody extends StatelessWidget {
  final Inventory inventory;
  const _InventoryBody({required this.inventory});

  // أزمة نقص: إذا المخزن أقل من 10% من الإجمالي
  bool get _isCrisis =>
      inventory.totalCratesOwned > 0 &&
      inventory.warehouseCrates / inventory.totalCratesOwned < 0.1;

  double get _warehousePct => inventory.totalCratesOwned > 0
      ? inventory.warehouseCrates / inventory.totalCratesOwned
      : 0;

  double get _customerPct => inventory.totalCratesOwned > 0
      ? inventory.customerCrates / inventory.totalCratesOwned
      : 0;

  double get _damagedLostPct => inventory.totalCratesOwned > 0
      ? (inventory.damagedCrates + inventory.lostCrates) /
            inventory.totalCratesOwned
      : 0;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => context.read<InventoryCubit>().load(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Alert Banner ──────────────────────────
            if (_isCrisis) ...[
              CrisisBanner(warehouseCount: inventory.warehouseCrates),
              const SizedBox(height: 12),
            ],

            // ── Total Hero Card ───────────────────────
            TotalHeroCard(inventory: inventory),
            const SizedBox(height: 16),

            // ── Distribution Bar ──────────────────────
            DistributionBar(
              warehousePct: _warehousePct,
              customerPct: _customerPct,
              damagedLostPct: _damagedLostPct,
            ),
            const SizedBox(height: 16),

            // ── Stat Cards Grid ───────────────────────
            // const _SectionLabel(label: 'تفاصيل الأقفاص'),
            // const SizedBox(height: 10),
            // StatsGrid(inventory: inventory),
            const SizedBox(height: 16),
            // ── قسم الخسائر ───────────────────────────
            const _SectionLabel(label: 'تقرير الخسائر'),
            const SizedBox(height: 10),
            LossesCard(inventory: inventory),
            const SizedBox(height: 16),
            // ── Last Updated ──────────────────────────
            _LastUpdatedRow(updatedAt: inventory.updatedAt),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

// ─── Helpers ──────────────────────────────────────────────────────────────────
class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 18,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 14,
            color: Color(0xff1A1F36),
          ),
        ),
      ],
    );
  }
}

class _LastUpdatedRow extends StatelessWidget {
  final String updatedAt;
  const _LastUpdatedRow({required this.updatedAt});

  String _format(String iso) {
    try {
      final dt = DateTime.parse(iso).toLocal();
      return '${dt.year}/${dt.month.toString().padLeft(2, '0')}/${dt.day.toString().padLeft(2, '0')} — ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return iso;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.access_time_rounded,
            size: 13,
            color: Color(0xffA0AEC0),
          ),
          const SizedBox(width: 5),
          Text(
            'آخر تحديث: ${_format(updatedAt)}',
            style: const TextStyle(fontSize: 12, color: Color(0xffA0AEC0)),
          ),
        ],
      ),
    );
  }
}

// ─── Loading & Error Views ────────────────────────────────────────────────────
class _LoadingView extends StatelessWidget {
  const _LoadingView();
  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(color: AppColors.primary),
          SizedBox(height: 12),
          Text(
            'جارٍ تحميل بيانات المخزون...',
            style: TextStyle(color: Color(0xff64748B)),
          ),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  const _ErrorView(this.message);

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.danger.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.error_outline_rounded,
              color: AppColors.danger,
              size: 44,
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'حدث خطأ في تحميل البيانات',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: AppColors.danger,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            style: const TextStyle(color: Color(0xff94A3B8), fontSize: 12),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: () => context.read<InventoryCubit>().load(),
            icon: const Icon(Icons.refresh_rounded, size: 16),
            label: const Text('إعادة المحاولة'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
