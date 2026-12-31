import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/design/design.dart';
import '../../../../core/di/injection.dart' as di;
import '../../../../core/presentation/form_helpers.dart';
import '../../../../core/presentation/page_data_cubit.dart';
import '../../../../core/services/operations_models.dart';
import '../../../../core/services/operations_service.dart';
import '../../../../core/services/session_service.dart';
import 'forms/cash_account_form.dart';
import 'forms/expense_form.dart';
import 'forms/transfer_form.dart';
import 'forms/treasury_entry_form.dart';

/// المصروفات — the treasury: the main operations page listing every
/// transaction entered anywhere. The treasury is split into cash accounts
/// (الخزنة، كل شخص معه عهدة، المحفظة) and its total is the sum of all of them.
/// صافي الربح moved to the home page; the page scrolls as a whole so a full
/// day of operations shows without a small inner scroll box.
class ExpensesPage extends StatefulWidget {
  const ExpensesPage({super.key});

  @override
  State<ExpensesPage> createState() => _ExpensesPageState();
}

class _ExpensesPageState extends State<ExpensesPage> {
  int _tab = 0;
  int? _accountId;

  DateTime? _from;
  DateTime? _to;

  /// بند المصروف المختار في فلتر المصروفات، أو null للكل.
  String? _category;

  /// نوع العملية المختار في فلتر كل العمليات، أو null للكل.
  String? _kind;

  bool get _hasFilters =>
      _from != null || _to != null || _category != null || _kind != null;

  void _resetFilters() => setState(() {
        _from = null;
        _to = null;
        _category = null;
        _kind = null;
      });

  static const _tabs = ['الخزينة اليومية', 'كل العمليات', 'المصروفات'];

  @override
  Widget build(BuildContext context) {
    final ops = di.sl<OperationsService>();
    return BlocProvider(
      create: (_) => PageDataCubit<ExpensesPageData>(ops.expensesPage, ops.changes)..load(),
      child: PageBody<ExpensesPageData>(
        builder: (context, data) {
          if (_accountId != null && !data.accounts.any((a) => a.id == _accountId)) {
            _accountId = null;
          }
          final from = _from == null ? null : AppConfig.isoDate(_from!);
          final to = _to == null ? null : AppConfig.isoDate(_to!);
          final categories = data.expenses.map((e) => e.category).toSet().toList()..sort();
          if (_category != null && !categories.contains(_category)) _category = null;
          final expenses = data.expenses
              .where((e) => inIsoRange(e.date, from: from, to: to))
              .where((e) => _category == null || e.category == _category)
              .toList();
          final kinds = ledgerKindsIn(data.ledger);
          if (_kind != null && !kinds.contains(_kind)) _kind = null;
          final ledger = filterLedgerRows(
            data.ledger,
            from: from,
            to: to,
            kind: _kind,
          );
          final totals = LedgerTotals.of(ledger);
          final expensesTotal = expenses.fold<double>(0, (s, e) => s + e.amount);
          return ScrollingPageBody(
            content: Column(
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
                SegmentedTabs(
                  tabs: _tabs,
                  index: _tab,
                  onChanged: (i) => setState(() => _tab = i),
                ),
                if (_tab != 0) ...[
                  const SizedBox(height: AppTokens.s2),
                  FilterBar(
                    from: _from,
                    to: _to,
                    onFromChanged: (d) => setState(() => _from = d),
                    onToChanged: (d) => setState(() => _to = d),
                    hasFilters: _hasFilters,
                    onReset: _resetFilters,
                    dropdowns: [
                      if (_tab == 1)
                        FilterDropdown(
                          label: 'النوع',
                          value: _kind == null ? null : kinds.indexOf(_kind!) + 1,
                          items: {
                            for (var i = 0; i < kinds.length; i++)
                              i + 1: ledgerKindLabel(kinds[i]),
                          },
                          onChanged: (v) => setState(
                            () => _kind = v == null ? null : kinds[v - 1],
                          ),
                        ),
                      if (_tab == 2)
                        FilterDropdown(
                          label: 'البند',
                          value: _category == null
                              ? null
                              : categories.indexOf(_category!) + 1,
                          items: {
                            for (var i = 0; i < categories.length; i++) i + 1: categories[i],
                          },
                          onChanged: (v) => setState(
                            () => _category = v == null ? null : categories[v - 1],
                          ),
                        ),
                    ],
                  ),
                  if (_tab == 1) ...[
                    const SizedBox(height: AppTokens.s2),
                    if (_hasFilters) ...[
                      Text('الأرقام محسوبة على الفلاتر', style: AppType.secondary),
                      const SizedBox(height: AppTokens.s1),
                    ],
                    NumberCardsRow(cards: [
                      NumberCard(title: 'عدد العمليات', value: '${totals.count}'),
                      NumberCard(
                        title: 'إجمالي الوارد',
                        value: Fmt.money(totals.cashIn),
                        valueColor: AppTokens.success,
                      ),
                      NumberCard(
                        title: 'إجمالي المنصرف',
                        value: Fmt.money(totals.cashOut),
                        valueColor: AppTokens.danger,
                      ),
                      NumberCard(title: 'صافي الحركة', value: Fmt.money(totals.net)),
                    ]),
                  ],
                  if (_tab == 2) ...[
                    const SizedBox(height: AppTokens.s2),
                    if (_hasFilters) ...[
                      Text('الأرقام محسوبة على الفلاتر', style: AppType.secondary),
                      const SizedBox(height: AppTokens.s1),
                    ],
                    NumberCardsRow(cards: [
                      NumberCard(
                        title: 'إجمالي المصروفات',
                        value: Fmt.money(expensesTotal),
                        valueColor: AppTokens.danger,
                      ),
                      NumberCard(title: 'عدد المصروفات', value: '${expenses.length}'),
                    ]),
                  ],
                ],
                if (_tab == 0) ...[
                  const SizedBox(height: AppTokens.s2),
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
                ],
              ],
            ),
            tableSlivers: switch (_tab) {
              0 => _treasurySlivers(data),
              1 => [
                  SliverTable<LedgerRow>(
                    rows: ledger,
                    emptyText: _hasFilters ? 'لا توجد عمليات في هذه الفترة' : 'لا توجد عمليات',
                    columns: [
                      TableColumnDef(
                        title: 'التاريخ',
                        cell: (_, r) => Text(AppConfig.displayDate(r.date)),
                      ),
                      TableColumnDef(
                        title: 'النوع',
                        cell: (_, r) => Text(r.kindLabel, style: AppType.bodyBold),
                      ),
                      TableColumnDef(
                        title: 'الطرف / البيان',
                        flex: 2,
                        cell: (_, r) => Text(r.party),
                      ),
                      TableColumnDef(title: 'الحساب', cell: (_, r) => Text(r.accountName)),
                      TableColumnDef(title: 'القيمة', cell: (_, r) => Text(Fmt.money(r.total))),
                      TableColumnDef(
                        title: 'حركة الخزينة',
                        cell: (_, r) => _CashText(cash: r.cash),
                      ),
                      TableColumnDef(
                        title: 'إجراءات',
                        minWidth: 70,
                        cell: (ctx, r) => ReverseIconButton(
                          allowed: di.sl<SessionService>().isAdmin,
                          onPressed: () => _reverseOperation(ctx, r),
                        ),
                      ),
                    ],
                  ),
                ],
              _ => [
                  SliverTable<ExpenseRow>(
                    rows: expenses,
                    emptyText: _hasFilters ? 'لا توجد مصروفات بهذه الفلاتر' : 'لا توجد مصروفات',
                    columns: [
                      TableColumnDef(
                        title: 'التاريخ',
                        cell: (_, r) => Text(AppConfig.displayDate(r.date)),
                      ),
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
                  ),
                ],
            },
          );
        },
      ),
    );
  }

  /// The client's daily sheet: every cash movement with وارد / منصرف / الرصيد
  /// and a closing line (تقفيل يوم) per day, newest day first.
  List<Widget> _treasurySlivers(ExpensesPageData data) {
    final lines = buildTreasuryLines(data.ledger, accountId: _accountId);
    final days = <List<TreasuryLine>>[];
    for (final l in lines) {
      if (days.isEmpty || days.last.last.isClosing) days.add([]);
      days.last.add(l);
    }
    final rows = [for (final d in days.reversed) ...d];

    return [
      SliverTable<TreasuryLine>(
        rows: rows,
        emptyText: 'لا توجد حركة نقدية',
        columns: [
          TableColumnDef(
            title: 'التاريخ',
            cell: (_, r) => _cell(r, r.isClosing ? '' : AppConfig.displayDate(r.date)),
          ),
          TableColumnDef(
            title: 'البيان',
            flex: 2,
            cell: (_, r) =>
                _cell(r, r.isClosing ? 'تقفيل يوم ${AppConfig.displayDate(r.date)}' : r.label),
          ),
          TableColumnDef(
            title: 'الطرف',
            flex: 2,
            cell: (_, r) => _cell(r, r.party),
          ),
          if (_accountId == null)
            TableColumnDef(title: 'الحساب', cell: (_, r) => _cell(r, r.accountName)),
          TableColumnDef(
            title: 'وارد',
            cell: (_, r) =>
                _cell(r, r.inAmount > 0 ? Fmt.money(r.inAmount) : '', color: AppTokens.success),
          ),
          TableColumnDef(
            title: 'منصرف',
            cell: (_, r) =>
                _cell(r, r.outAmount > 0 ? Fmt.money(r.outAmount) : '', color: AppTokens.danger),
          ),
          TableColumnDef(
            title: 'الرصيد',
            cell: (_, r) => _cell(r, Fmt.money(r.balance), bold: true),
          ),
        ],
      ),
    ];
  }

  /// Cancels one line of the operations table. The admin only.
  Future<void> _reverseOperation(BuildContext context, LedgerRow row) async {
    final session = di.sl<SessionService>();
    final ops = di.sl<OperationsService>();
    await confirmReverse(
      context,
      what: '${row.kindLabel} ${row.ref}',
      onConfirm: (reason) async {
        try {
          await ops.reverseOperation(
            kind: row.kind,
            docId: row.docId,
            reason: reason,
            reversedBy: session.user?.id,
            reversedByName: session.userName,
          );
          if (context.mounted) showMessage(context, 'تم إلغاء العملية');
        } on OperationException catch (e) {
          if (context.mounted) showMessage(context, e.message, error: true);
        } catch (e) {
          if (context.mounted) showMessage(context, 'تعذر الإلغاء: $e', error: true);
        }
      },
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
