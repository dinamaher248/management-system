import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/utils/app_colors.dart';
import '../../../../../core/utils/widgets/kpi_card.dart';
import '../../../domain/entities/bill_invoice.dart';
import '../../cubit/billing_cubit.dart';
import '../../cubit/billing_state.dart';

/// تاب سجل الفواتير (bill_invoices) — الـ KPI Cards + الجدول
class BillInvoicesTab extends StatelessWidget {
  const BillInvoicesTab({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: [
        _BillKpiCards(),
        Expanded(child: _BillInvoicesTable()),
      ],
    );
  }
}

// ── KPI Cards ─────────────────────────────────────────────────
class _BillKpiCards extends StatelessWidget {
  const _BillKpiCards();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<BillInvoicesCubit, BillInvoicesState>(
      builder: (context, state) {
        int total = 0;
        int todayCount = 0;
        double outgoing = 0;

        if (state is BillInvoicesLoaded) {
          total = state.all.length;
          todayCount = state.todayCount;
          outgoing = state.totalOutgoing;
        }

        return Padding(
          padding: const EdgeInsets.all(16),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final itemWidth = (constraints.maxWidth - 24) / 3 > 200
                  ? (constraints.maxWidth - 24) / 3
                  : 200.0;
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    SizedBox(
                      width: itemWidth,
                      child: KpiCard(
                        isExpanded: false,
                        title: 'إجمالي الفواتير',
                        value: '$total',
                        icon: Icons.receipt_long,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: itemWidth,
                      child: KpiCard(
                        isExpanded: false,
                        title: 'فواتير اليوم',
                        value: '$todayCount',
                        icon: Icons.today,
                        color: AppColors.success,
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: itemWidth,
                      child: KpiCard(
                        isExpanded: false,
                        title: 'إجمالي الفواتير الصادرة',
                        value: '${outgoing.toStringAsFixed(0)} ج',
                        icon: Icons.north_west,
                        color: Colors.red,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }
}

// ── Bill Invoices DataTable ────────────────────────────────────
class _BillInvoicesTable extends StatelessWidget {
  const _BillInvoicesTable();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.06),
            blurRadius: 20,
          ),
        ],
      ),
      child: BlocBuilder<BillInvoicesCubit, BillInvoicesState>(
        builder: (context, state) {
          if (state is BillInvoicesLoading || state is BillInvoicesInitial) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is BillInvoicesError) {
            return Center(child: Text(state.message));
          }

          final bills = state is BillInvoicesLoaded
              ? state.filtered
              : <BillInvoice>[];

          if (bills.isEmpty) {
            return const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.receipt_long, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    'لا توجد فواتير',
                    style: TextStyle(color: Colors.grey, fontSize: 16),
                  ),
                ],
              ),
            );
          }

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const Text(
                      'سجل الفواتير',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${bills.length} فاتورة',
                      style: const TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SingleChildScrollView(
                    child: DataTable(
                      headingRowColor: WidgetStateProperty.all(
                        const Color(0xffF8FAFF),
                      ),
                      columnSpacing: 20,
                      horizontalMargin: 16,
                      columns: const [
                        DataColumn(label: Text('رقم الفاتورة')),
                        DataColumn(label: Text('نوع الفاتورة')),
                        DataColumn(label: Text('اسم المورد')),
                        DataColumn(label: Text('تاريخ الفاتورة')),
                        DataColumn(
                          label: Text('إجمالي البضاعة'),
                          numeric: true,
                        ),
                        DataColumn(label: Text('النولون'), numeric: true),
                        DataColumn(label: Text('الهبة'), numeric: true),
                        DataColumn(label: Text('العمولة'), numeric: true),
                        DataColumn(label: Text('العمال'), numeric: true),
                        DataColumn(label: Text('صافي الفاتورة'), numeric: true),
                        DataColumn(label: Text('إجراءات')),
                      ],
                      rows: bills
                          .map((b) => _buildBillRow(context, b))
                          .toList(),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  DataRow _buildBillRow(BuildContext context, BillInvoice bill) {
    final typeColor = bill.invoiceType == 'incoming'
        ? Colors.green
        : Colors.red;

    return DataRow(
      cells: [
        DataCell(
          Text(
            bill.invoiceNumber,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
          ),
        ),
        DataCell(
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: typeColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              bill.invoiceTypeLabel,
              style: TextStyle(
                color: typeColor,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
          ),
        ),
        DataCell(Text(bill.customerName)),
        DataCell(
          Text(
            bill.invoiceDate.length >= 10
                ? bill.invoiceDate.substring(0, 10)
                : bill.invoiceDate,
          ),
        ),
        DataCell(
          Text(
            '${bill.grossTotal.toStringAsFixed(2)} ج',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        DataCell(Text('${bill.nowlon.toStringAsFixed(2)} ج')),
        DataCell(Text('${bill.heba.toStringAsFixed(2)} ج')),
        DataCell(Text('${bill.commission.toStringAsFixed(2)} ج')),
        DataCell(Text('${bill.workers.toStringAsFixed(2)} ج')),
        DataCell(
          Text(
            '${bill.netTotal.toStringAsFixed(2)} ج',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
            ),
          ),
        ),
        // ── عمود الإجراءات: طباعة + حذف ──────────────────────
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // زرار الطباعة
              IconButton(
                icon: const Icon(Icons.print, color: AppColors.primary),
                tooltip: 'طباعة الفاتورة',
                onPressed: () =>
                    context.read<BillInvoicesCubit>().printBillInvoice(bill),
              ),
              // زرار الحذف
              IconButton(
                icon: const Icon(Icons.delete_outline, color: Colors.red),
                tooltip: 'حذف الفاتورة',
                onPressed: () => _confirmDelete(context, bill),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Dialog تأكيد الحذف قبل التنفيذ
  void _confirmDelete(BuildContext context, BillInvoice bill) {
    showDialog(
      context: context,
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.red, size: 26),
              SizedBox(width: 10),
              Text(
                'تأكيد الحذف',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'هل أنت متأكد من حذف هذه الفاتورة؟',
                style: TextStyle(fontSize: 15),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xffFEE2E2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'رقم الفاتورة: ${bill.invoiceNumber}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'العميل: ${bill.customerName}',
                      style: const TextStyle(fontSize: 13),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'الصافي: ${bill.netTotal.toStringAsFixed(2)} ج',
                      style: const TextStyle(fontSize: 13),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'لا يمكن التراجع عن هذا الإجراء.',
                style: TextStyle(color: Colors.red, fontSize: 12),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('إلغاء'),
            ),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.of(context).pop();
                context.read<BillInvoicesCubit>().deleteBillInvoice(bill.id);
              },
              icon: const Icon(Icons.delete_forever, size: 18),
              label: const Text('حذف'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
