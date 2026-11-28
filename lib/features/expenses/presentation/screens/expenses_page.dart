import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/design/design.dart';
import '../../../../core/di/injection.dart' as di;
import '../../../../core/presentation/form_helpers.dart';
import '../../../../core/presentation/page_data_cubit.dart';
import '../../../../core/services/operations_models.dart';
import '../../../../core/services/operations_service.dart';
import 'forms/custody_form.dart';
import 'forms/expense_form.dart';
import 'forms/settle_custody_form.dart';
import 'forms/treasury_entry_form.dart';

/// المصروفات — net profit at the top, expenses, and the treasury: the main
/// operations page listing every transaction entered anywhere. Custody lives
/// inside the treasury.
class ExpensesPage extends StatelessWidget {
  const ExpensesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final ops = di.sl<OperationsService>();
    return BlocProvider(
      create: (_) => PageDataCubit<ExpensesPageData>(ops.expensesPage, ops.changes)..load(),
      child: DefaultTabController(
        length: 2,
        child: PageBody<ExpensesPageData>(
          builder: (context, data) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PageHeader(
                title: 'المصروفات والخزينة',
                addLabel: '+ مصروف',
                onAdd: () => openForm(context, const ExpenseForm()),
                secondaryActions: [
                  SecondaryButton(
                    label: 'إيداع / سحب',
                    onPressed: () => openForm(context, const TreasuryEntryForm()),
                  ),
                  SecondaryButton(
                    label: '+ عهدة',
                    onPressed: () => openForm(context, const CustodyForm()),
                  ),
                ],
              ),
              const SizedBox(height: AppTokens.s2),
              NumberCardsRow(cards: [
                NumberCard(
                  title: 'صافي الربح',
                  value: Fmt.money(data.netProfit),
                  valueColor: data.netProfit >= 0 ? AppTokens.success : AppTokens.danger,
                ),
                NumberCard(title: 'المبيعات', value: Fmt.money(data.revenue)),
                NumberCard(title: 'تكلفة البضاعة المباعة', value: Fmt.money(data.cogs)),
                NumberCard(
                  title: 'المصروفات',
                  value: Fmt.money(data.totalExpenses),
                  valueColor: AppTokens.danger,
                ),
                NumberCard(
                  title: 'رصيد الخزينة',
                  value: Fmt.money(data.cashBalance),
                  valueColor: data.cashBalance >= 0 ? AppTokens.primary : AppTokens.danger,
                ),
              ]),
              const SizedBox(height: AppTokens.s2),
              const PageTabs(tabs: ['الخزينة', 'المصروفات']),
              const SizedBox(height: AppTokens.s2),
              Expanded(
                child: TabBarView(
                  children: [
                    _TreasuryTab(data: data),
                    _ExpensesTable(rows: data.expenses),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TreasuryTab extends StatelessWidget {
  const _TreasuryTab({required this.data});
  final ExpensesPageData data;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (data.custodies.isNotEmpty) ...[
          Text(
            'عهد مفتوحة: ${Fmt.money(data.openCustody)} (اضغط على العهدة لتسويتها)',
            style: AppType.bodyBold.copyWith(color: AppTokens.secondary),
          ),
          const SizedBox(height: AppTokens.s1),
          SizedBox(
            height: 56.0 * (data.custodies.length.clamp(1, 3)) + 56,
            child: SimpleTable<CustodyRow>(
              rows: data.custodies,
              onRowTap: (c) => openForm(context, SettleCustodyForm(custody: c)),
              columns: [
                TableColumnDef(title: 'التاريخ', cell: (_, r) => Text(AppConfig.displayDate(r.date))),
                TableColumnDef(title: 'المستلم', flex: 2, cell: (_, r) => Text(r.holder)),
                TableColumnDef(title: 'المبلغ', cell: (_, r) => Text(Fmt.money(r.amount))),
                TableColumnDef(title: 'ملاحظات', flex: 2, cell: (_, r) => Text(r.notes)),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.s2),
        ],
        Expanded(
          child: SimpleTable<LedgerRow>(
            rows: data.ledger,
            emptyText: 'لا توجد عمليات',
            columns: [
              TableColumnDef(title: 'التاريخ', cell: (_, r) => Text(AppConfig.displayDate(r.date))),
              TableColumnDef(title: 'النوع', cell: (_, r) => Text(r.kindLabel, style: AppType.bodyBold)),
              TableColumnDef(title: 'الطرف / البيان', flex: 2, minWidth: 160, cell: (_, r) => Text(r.party)),
              TableColumnDef(title: 'القيمة', cell: (_, r) => Text(Fmt.money(r.total))),
              TableColumnDef(title: 'حركة الخزينة', cell: (_, r) => _CashText(cash: r.cash)),
            ],
          ),
        ),
      ],
    );
  }
}

/// In: green +. Out: red −. Credit only (no cash moved): آجل.
class _CashText extends StatelessWidget {
  const _CashText({required this.cash});
  final double cash;

  @override
  Widget build(BuildContext context) {
    if (cash.abs() < 0.005) return Text('آجل', style: AppType.secondary);
    final isIn = cash > 0;
    return Text(
      '${isIn ? '+' : '−'} ${Fmt.money(cash.abs())}',
      style: AppType.bodyBold.copyWith(color: isIn ? AppTokens.success : AppTokens.danger),
    );
  }
}

class _ExpensesTable extends StatelessWidget {
  const _ExpensesTable({required this.rows});
  final List<ExpenseRow> rows;

  @override
  Widget build(BuildContext context) {
    return SimpleTable<ExpenseRow>(
      rows: rows,
      emptyText: 'لا توجد مصروفات',
      columns: [
        TableColumnDef(title: 'التاريخ', cell: (_, r) => Text(AppConfig.displayDate(r.date))),
        TableColumnDef(title: 'البند', cell: (_, r) => Text(r.category)),
        TableColumnDef(title: 'الوصف', flex: 2, cell: (_, r) => Text(r.description)),
        TableColumnDef(
          title: 'المبلغ',
          cell: (_, r) => Text(
            Fmt.money(r.amount),
            style: AppType.bodyBold.copyWith(color: AppTokens.danger),
          ),
        ),
      ],
    );
  }
}
