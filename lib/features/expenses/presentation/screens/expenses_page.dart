import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/design/design.dart';
import '../../../../core/di/injection.dart' as di;
import '../../../../core/presentation/form_helpers.dart';
import '../../../../core/presentation/page_data_cubit.dart';
import '../../../../core/services/operations_models.dart';
import '../../../../core/services/operations_service.dart';
import 'forms/cash_account_form.dart';
import 'forms/expense_form.dart';
import 'forms/transfer_form.dart';
import 'forms/treasury_entry_form.dart';

/// المصروفات — net profit at the top, expenses, and the treasury: the main
/// operations page listing every transaction entered anywhere. The treasury
/// is split into cash accounts (الخزنة، كل شخص معه عهدة، المحفظة) and its
/// total is the sum of all of them.
class ExpensesPage extends StatelessWidget {
  const ExpensesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final ops = di.sl<OperationsService>();
    return BlocProvider(
      create: (_) => PageDataCubit<ExpensesPageData>(ops.expensesPage, ops.changes)..load(),
      child: DefaultTabController(
        length: 3,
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
                    label: 'تحويل / عهدة',
                    onPressed: () => openForm(context, const TransferForm()),
                  ),
                  SecondaryButton(
                    label: '+ حساب',
                    onPressed: () => openForm(context, const CashAccountForm()),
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
                  title: 'إجمالي الخزينة (كل الحسابات)',
                  value: Fmt.money(data.cashBalance),
                  valueColor: data.cashBalance >= 0 ? AppTokens.primary : AppTokens.danger,
                ),
              ]),
              const SizedBox(height: AppTokens.s2),
              const PageTabs(tabs: ['الخزينة اليومية', 'كل العمليات', 'المصروفات']),
              const SizedBox(height: AppTokens.s2),
              Expanded(
                child: TabBarView(
                  children: [
                    _TreasuryTab(data: data),
                    _LedgerTable(rows: data.ledger),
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

/// The client's daily sheet: account balances on top (tap one to see only
/// it), then every cash movement with وارد / منصرف / الرصيد and a closing
/// line (تقفيل يوم) per day. Newest day first.
class _TreasuryTab extends StatefulWidget {
  const _TreasuryTab({required this.data});
  final ExpensesPageData data;

  @override
  State<_TreasuryTab> createState() => _TreasuryTabState();
}

class _TreasuryTabState extends State<_TreasuryTab> {
  int? _accountId;

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    if (_accountId != null && !data.accounts.any((a) => a.id == _accountId)) {
      _accountId = null;
    }
    final lines = buildTreasuryLines(data.ledger, accountId: _accountId);
    final days = <List<TreasuryLine>>[];
    for (final l in lines) {
      if (days.isEmpty || days.last.last.isClosing) days.add([]);
      days.last.add(l);
    }
    final rows = [for (final d in days.reversed) ...d];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: AppTokens.s1,
          runSpacing: AppTokens.s1,
          children: [
            _AccountChip(
              name: 'الكل',
              subtitle: 'إجمالي الخزينة',
              balance: data.cashBalance,
              selected: _accountId == null,
              onTap: () => setState(() => _accountId = null),
            ),
            for (final a in data.accounts)
              _AccountChip(
                name: a.name,
                subtitle: a.kindLabel,
                balance: a.balance,
                selected: _accountId == a.id,
                onTap: () => setState(() => _accountId = a.id),
              ),
          ],
        ),
        const SizedBox(height: AppTokens.s2),
        Expanded(
          child: SimpleTable<TreasuryLine>(
            rows: rows,
            emptyText: 'لا توجد حركة نقدية',
            columns: [
              TableColumnDef(title: 'التاريخ', cell: (_, r) => _cell(r, r.isClosing ? '' : AppConfig.displayDate(r.date))),
              TableColumnDef(
                title: 'البيان',
                flex: 2,
                minWidth: 170,
                cell: (_, r) => _cell(r, r.isClosing ? 'تقفيل يوم ${AppConfig.displayDate(r.date)}' : r.label),
              ),
              TableColumnDef(title: 'الطرف', flex: 2, minWidth: 140, cell: (_, r) => _cell(r, r.party)),
              if (_accountId == null)
                TableColumnDef(title: 'الحساب', cell: (_, r) => _cell(r, r.accountName)),
              TableColumnDef(
                title: 'وارد',
                cell: (_, r) => _cell(r, r.inAmount > 0 ? Fmt.money(r.inAmount) : '', color: AppTokens.success),
              ),
              TableColumnDef(
                title: 'منصرف',
                cell: (_, r) => _cell(r, r.outAmount > 0 ? Fmt.money(r.outAmount) : '', color: AppTokens.danger),
              ),
              TableColumnDef(
                title: 'الرصيد',
                cell: (_, r) => _cell(r, Fmt.money(r.balance), bold: true),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _cell(TreasuryLine r, String text, {Color? color, bool bold = false}) {
    final closing = r.isClosing;
    return Container(
      color: closing ? AppTokens.primary.withValues(alpha: 0.08) : null,
      child: Text(
        text,
        style: (closing || bold ? AppType.bodyBold : AppType.body).copyWith(
          color: closing ? AppTokens.primary : color,
        ),
      ),
    );
  }
}

class _AccountChip extends StatelessWidget {
  const _AccountChip({
    required this.name,
    required this.subtitle,
    required this.balance,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final String subtitle;
  final double balance;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 170,
        padding: const EdgeInsets.all(AppTokens.s1 + 4),
        decoration: BoxDecoration(
          color: selected ? AppTokens.primary.withValues(alpha: 0.10) : AppTokens.card,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: selected ? AppTokens.primary : AppTokens.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(name, style: AppType.bodyBold, overflow: TextOverflow.ellipsis),
            Text(subtitle, style: AppType.secondary),
            const SizedBox(height: 4),
            Text(
              Fmt.money(balance),
              style: AppType.bodyBold.copyWith(
                color: balance >= 0 ? AppTokens.primary : AppTokens.danger,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// كل العمليات: every operation, including pure credit (آجل).
class _LedgerTable extends StatelessWidget {
  const _LedgerTable({required this.rows});
  final List<LedgerRow> rows;

  @override
  Widget build(BuildContext context) {
    return SimpleTable<LedgerRow>(
      rows: rows,
      emptyText: 'لا توجد عمليات',
      columns: [
        TableColumnDef(title: 'التاريخ', cell: (_, r) => Text(AppConfig.displayDate(r.date))),
        TableColumnDef(title: 'النوع', cell: (_, r) => Text(r.kindLabel, style: AppType.bodyBold)),
        TableColumnDef(title: 'الطرف / البيان', flex: 2, minWidth: 160, cell: (_, r) => Text(r.party)),
        TableColumnDef(title: 'الحساب', cell: (_, r) => Text(r.accountName)),
        TableColumnDef(title: 'القيمة', cell: (_, r) => Text(Fmt.money(r.total))),
        TableColumnDef(title: 'حركة الخزينة', cell: (_, r) => _CashText(cash: r.cash)),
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
