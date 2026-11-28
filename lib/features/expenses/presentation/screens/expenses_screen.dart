import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'dart:ui' as ui;

import '../../../../core/utils/app_colors.dart';
import '../../../../core/utils/widgets/app_bar_widget.dart';
import '../../../invoices/presentation/cubit/billing_cubit.dart';
import '../../data/entity/expense.dart';
import '../cubit/expenses_cubit.dart';
import '../cubit/expenses_state.dart';
import 'widgets/category_filter_bar.dart';
import 'widgets/expense_dialog.dart';
import 'widgets/expense_tile.dart';
import 'widgets/invoice_dialog.dart';
import 'widgets/total_card.dart';

class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  String _filterCategory = 'الكل';

  @override
  void initState() {
    super.initState();
    context.read<ExpensesCubit>().load();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: ui.TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: SharedAppBar(
          title: 'الصادرات والعمليات',
          icon: Icons.account_balance_wallet_rounded,
          actions: [
            AppBarActionButton(
              icon: Icons.refresh_rounded,
              tooltip: 'تحديث',
              onPressed: () => context.read<ExpensesCubit>().load(),
            ),
          ],
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
        floatingActionButton: Padding(
          padding: const EdgeInsets.only(left: 16.0),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              FloatingActionButton.extended(
                heroTag: 'btn_expense',
                onPressed: () => _showAddDialog(context),
                icon: const Icon(Icons.add, color: Colors.white),
                label: const Text(
                  'صادر جديد',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                backgroundColor: AppColors.primary,
              ),
              const SizedBox(width: 12),
              FloatingActionButton.extended(
                heroTag: 'btn_invoice',
                onPressed: () => _showInvoiceDialog(context),
                icon: const Icon(Icons.receipt_long, color: Colors.white),
                label: const Text(
                  'فاتورة جديدة',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                backgroundColor: AppColors.orange,
              ),
            ],
          ),
        ),
        body: BlocBuilder<ExpensesCubit, ExpensesState>(
          builder: (context, state) {
            if (state is ExpensesLoading) {
              return const Center(child: CircularProgressIndicator());
            }
            if (state is ExpensesError) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: Colors.red,
                      size: 48,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      state.message,
                      style: const TextStyle(color: Colors.red),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () => context.read<ExpensesCubit>().load(),
                      child: const Text('إعادة المحاولة'),
                    ),
                  ],
                ),
              );
            }
            if (state is! ExpensesLoaded) return const SizedBox();

            final filtered = _filterCategory == 'الكل'
                ? state.expenses
                : state.expenses
                      .where((e) => (e.category ?? 'أخرى') == _filterCategory)
                      .toList();

            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TotalCard(totalAmount: state.totalAmount),
                  const SizedBox(height: 20),
                  CategoryFilterBar(
                    selected: _filterCategory,
                    onChanged: (cat) => setState(() => _filterCategory = cat),
                  ),
                  const SizedBox(height: 16),
                  if (filtered.isEmpty)
                    _EmptyState(isFiltered: _filterCategory != 'الكل')
                  else
                    ...filtered.map(
                      (e) => ExpenseTile(
                        expense: e,
                        onEdit: () => _showEditDialog(context, e),
                        onDelete: () => _confirmDelete(context, e),
                      ),
                    ),
                  const SizedBox(height: 80),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  void _showAddDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => BlocProvider.value(
        value: context.read<ExpensesCubit>(),
        child: const ExpenseDialog(),
      ),
    );
  }

  void _showInvoiceDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => MultiBlocProvider(
        providers: [
          BlocProvider.value(value: context.read<ExpensesCubit>()),
          BlocProvider.value(value: context.read<BillInvoicesCubit>()),
        ],
        child: const InvoiceDialog(),
      ),
    );
  }

  void _showEditDialog(BuildContext context, Expense expense) async {
    // ── لو المصروف ده مرتبط بفاتورة، نفتح InvoiceDialog للتعديل ──
    if (expense.relatedBillInvoiceId != null) {
      final billCubit = context.read<BillInvoicesCubit>();
      final bill = await billCubit.getBillInvoiceById(
        expense.relatedBillInvoiceId!,
      );

      if (bill == null) {
        // الفاتورة المرتبطة محذوفة أو غير موجودة، نفتح الدياولوج العادي كحل احتياطي
        if (context.mounted) {
          showDialog(
            context: context,
            builder: (_) => BlocProvider.value(
              value: context.read<ExpensesCubit>(),
              child: ExpenseDialog(existing: expense),
            ),
          );
        }
        return;
      }

      if (context.mounted) {
        showDialog(
          context: context,
          builder: (_) => MultiBlocProvider(
            providers: [
              BlocProvider.value(value: context.read<ExpensesCubit>()),
              BlocProvider.value(value: context.read<BillInvoicesCubit>()),
            ],
            child: InvoiceDialog(
              existingBill: bill,
              existingExpenseId: expense.id,
            ),
          ),
        );
      }
      return;
    }

    // ── مصروف عادي: نفس الدياولوج القديم ──
    showDialog(
      context: context,
      builder: (_) => BlocProvider.value(
        value: context.read<ExpensesCubit>(),
        child: ExpenseDialog(existing: expense),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, Expense expense) async {
    final cubit = context.read<ExpensesCubit>();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => Directionality(
        textDirection: ui.TextDirection.rtl,
        child: AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.red),
              SizedBox(width: 8),
              Text('تأكيد الحذف'),
            ],
          ),
          content: Text(
            'سيتم حذف البند "${expense.description}" (${expense.amount.toStringAsFixed(0)} ج) نهائياً.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('حذف'),
            ),
          ],
        ),
      ),
    );
    if (confirm == true) await cubit.delete(expense.id);
  }
}

class _EmptyState extends StatelessWidget {
  final bool isFiltered;
  const _EmptyState({required this.isFiltered});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 60),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isFiltered ? Icons.filter_list_off : Icons.receipt_long_outlined,
              size: 64,
              color: Colors.grey.shade300,
            ),
            const SizedBox(height: 12),
            Text(
              isFiltered
                  ? 'لا توجد مصاريف في هذا التصنيف'
                  : 'لا توجد مصاريف بعد',
              style: TextStyle(color: Colors.grey.shade500, fontSize: 15),
            ),
          ],
        ),
      ),
    );
  }
}
