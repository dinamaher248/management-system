import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/design/design.dart';
import '../../../../core/di/injection.dart' as di;
import '../../../../core/presentation/form_helpers.dart';
import '../../../../core/presentation/page_data_cubit.dart';
import '../../../../core/services/operations_models.dart';
import '../../../../core/services/operations_service.dart';
import '../../../../core/services/print_service.dart';
import '../../../purchases/presentation/screens/purchases_page.dart' show SupplierBalanceText;
import '../../../reps/presentation/screens/rep_form.dart';
import '../../../reps/presentation/screens/rep_statement_panel.dart';
import '../printables.dart';
import 'invoice_panel.dart';
import 'statement_panel.dart';

/// الفواتير والحسابات — every invoice, customer and supplier accounts
/// (statements), the reps (تيم) accounts, and printing. The page scrolls as a
/// whole and each tab filters what it shows.
class AccountsPage extends StatefulWidget {
  const AccountsPage({super.key});

  @override
  State<AccountsPage> createState() => _AccountsPageState();
}

class _AccountsPageState extends State<AccountsPage> {
  int _tab = 0;

  DateTime? _invoiceFrom;
  DateTime? _invoiceTo;
  int? _customerId;

  static const _tabs = ['الفواتير', 'حسابات العملاء', 'حسابات الموردين', 'حسابات التيم', 'الطباعة'];

  @override
  Widget build(BuildContext context) {
    final ops = di.sl<OperationsService>();
    return BlocProvider(
      create: (_) => PageDataCubit<AccountsPageData>(ops.accountsPage, ops.changes)..load(),
      child: PageBody<AccountsPageData>(
        builder: (context, data) => ScrollingPageBody(
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const PageHeader(title: 'الفواتير والحسابات'),
              const SizedBox(height: AppTokens.s2),
              SegmentedTabs(
                tabs: _tabs,
                index: _tab,
                onChanged: (i) => setState(() => _tab = i),
              ),
              if (_tab == 0) ...[
                const SizedBox(height: AppTokens.s2),
                _invoiceFilters(),
              ],
              if (_tab == 1) ...[
                const SizedBox(height: AppTokens.s2),
                FilterBar(
                  hasFilters: _customerId != null,
                  onReset: () => setState(() => _customerId = null),
                  dropdowns: [
                    FilterDropdown(
                      label: 'العميل',
                      width: 260,
                      value: _customerId,
                      items: {for (final c in data.customers) c.id: c.name},
                      onChanged: (v) => setState(() => _customerId = v),
                    ),
                  ],
                ),
              ],
              if (_tab == 4) ...[
                const SizedBox(height: AppTokens.s2),
                const _PrintTab(),
              ],
              if (_tab == 3) ...[
                const SizedBox(height: AppTokens.s2),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'كل مندوب ومبيعاته، اضغط على المندوب لعرض كشفه وطباعته',
                        style: AppType.secondary,
                      ),
                    ),
                    SecondaryButton(
                      label: 'طباعة حسابات التيم',
                      onPressed: data.reps.isEmpty
                          ? null
                          : () => _print(() => _printables().repsReport(data.reps)),
                    ),
                    const SizedBox(width: AppTokens.s1),
                    AddButton(
                      label: '+ مندوب',
                      onPressed: () => openForm(context, const RepForm()),
                    ),
                  ],
                ),
              ],
            ],
          ),
          tableSlivers: switch (_tab) {
            0 => _invoiceSlivers(data),
            1 => _customerAccountSlivers(data),
            2 => _supplierAccountSlivers(data),
            3 => _repSlivers(context, data),
            _ => const [],
          },
        ),
      ),
    );
  }

  Widget _invoiceFilters() {
    final from = _invoiceFrom == null ? null : AppConfig.isoDate(_invoiceFrom!);
    final to = _invoiceTo == null ? null : AppConfig.isoDate(_invoiceTo!);
    return FilterBar(
      from: _invoiceFrom,
      to: _invoiceTo,
      onFromChanged: (d) => setState(() => _invoiceFrom = d),
      onToChanged: (d) => setState(() => _invoiceTo = d),
      hasFilters: from != null || to != null,
      onReset: () => setState(() {
        _invoiceFrom = null;
        _invoiceTo = null;
      }),
    );
  }

  List<Widget> _invoiceSlivers(AccountsPageData data) {
    final from = _invoiceFrom == null ? null : AppConfig.isoDate(_invoiceFrom!);
    final to = _invoiceTo == null ? null : AppConfig.isoDate(_invoiceTo!);
    final rows = data.invoices
        .where((i) => inIsoRange(i.date, from: from, to: to))
        .toList();
    return [
      SliverTable<InvoiceRow>(
        rows: rows,
        emptyText: from == null && to == null
            ? 'لا توجد فواتير'
            : 'لا توجد فواتير في هذا التاريخ',
        onRowTap: (inv) => openPanel(context, InvoicePanel(invoice: inv)),
        columns: [
          TableColumnDef(
            title: 'التاريخ',
            cell: (_, r) => Text(AppConfig.displayDate(r.date)),
          ),
          TableColumnDef(
            title: 'النوع',
            cell: (_, r) => Text(
              r.kindLabel,
              style: AppType.bodyBold.copyWith(
                color: r.isSale ? AppTokens.success : AppTokens.primary,
              ),
            ),
          ),
          TableColumnDef(title: 'العميل / المورد', flex: 2, cell: (_, r) => Text(r.party)),
          TableColumnDef(
            title: 'المندوب',
            cell: (_, r) => Text(r.repName.isEmpty ? '—' : r.repName),
          ),
          TableColumnDef(title: 'البيان', flex: 2, cell: (_, r) => Text(r.items)),
          TableColumnDef(title: 'الإجمالي', cell: (_, r) => Text(Fmt.money(r.total))),
          TableColumnDef(title: 'المتبقي', cell: (_, r) => Text(Fmt.money(r.remaining))),
          TableColumnDef(
            title: 'الحالة',
            cell: (_, r) => Align(
              alignment: AlignmentDirectional.centerStart,
              child: StatusBadge(
                r.remaining <= 0.0001 ? PaymentStatus.cash : PaymentStatus.credit,
              ),
            ),
          ),
        ],
      ),
    ];
  }

  List<Widget> _customerAccountSlivers(AccountsPageData data) {
    final rows = _customerId == null
        ? data.customers
        : data.customers.where((c) => c.id == _customerId).toList();
    return [
      SliverTable<CustomerRow>(
        rows: rows,
        emptyText: 'لا يوجد عملاء',
        onRowTap: (c) => openPanel(context, StatementPanel(customerId: c.id)),
        columns: [
          TableColumnDef(title: 'العميل', flex: 2, cell: (_, r) => Text(r.name)),
          TableColumnDef(title: 'المبيعات', cell: (_, r) => Text(Fmt.money(r.totalSales))),
          TableColumnDef(title: 'المدفوع', cell: (_, r) => Text(Fmt.money(r.totalPaid))),
          TableColumnDef(
            title: 'الآجل',
            cell: (_, r) => Text(
              Fmt.money(r.balance),
              style: AppType.bodyBold.copyWith(
                color: r.balance > 0 ? AppTokens.secondary : AppTokens.text,
              ),
            ),
          ),
          TableColumnDef(title: '', cell: (_, r) => Text('كشف الحساب ←', style: AppType.secondary)),
        ],
      ),
    ];
  }

  List<Widget> _supplierAccountSlivers(AccountsPageData data) {
    return [
      SliverTable<SupplierRow>(
        rows: data.suppliers,
        emptyText: 'لا يوجد موردون',
        onRowTap: (s) => openPanel(context, StatementPanel(supplierId: s.id)),
        columns: [
          TableColumnDef(title: 'المورد', flex: 2, cell: (_, r) => Text(r.name)),
          TableColumnDef(
            title: 'المشتريات',
            cell: (_, r) => Text(Fmt.money(r.totalPurchases)),
          ),
          TableColumnDef(title: 'المدفوع', cell: (_, r) => Text(Fmt.money(r.totalPaid))),
          TableColumnDef(
            title: 'الرصيد',
            flex: 2,
            cell: (_, r) => SupplierBalanceText(balance: r.balance),
          ),
          TableColumnDef(title: '', cell: (_, r) => Text('كشف الحساب ←', style: AppType.secondary)),
        ],
      ),
    ];
  }

  List<Widget> _repSlivers(BuildContext context, AccountsPageData data) {
    return [
      SliverTable<RepRow>(
        rows: data.reps,
        emptyText: 'لا يوجد مناديب — اضغط + مندوب لإضافة أول مندوب',
        onRowTap: (r) => openPanel(context, RepStatementPanel(rep: r)),
        columns: [
          TableColumnDef(title: 'المندوب', flex: 2, cell: (_, r) => Text(r.name)),
          TableColumnDef(title: 'الهاتف', cell: (_, r) => Text(r.phone)),
          TableColumnDef(
            title: 'عدد الفواتير',
            cell: (_, r) => Text(Fmt.qty(r.invoiceCount)),
          ),
          TableColumnDef(
            title: 'إجمالي المبيعات',
            cell: (_, r) => Text(
              Fmt.money(r.totalSales),
              style: AppType.bodyBold.copyWith(color: AppTokens.primary),
            ),
          ),
          TableColumnDef(
            title: 'المحصّل',
            cell: (_, r) => Text(
              Fmt.money(r.totalPaid),
              style: AppType.body.copyWith(color: AppTokens.success),
            ),
          ),
          TableColumnDef(
            title: 'الآجل',
            cell: (_, r) => Text(
              Fmt.money(r.totalRemaining),
              style: AppType.bodyBold.copyWith(color: AppTokens.secondary),
            ),
          ),
          TableColumnDef(
            title: '',
            cell: (_, r) => Text('كشف المندوب ←', style: AppType.secondary),
          ),
        ],
      ),
    ];
  }

  Printables _printables() => Printables(di.sl<OperationsService>(), di.sl<PrintService>());

  Future<void> _print(Future<void> Function() job) async {
    try {
      await job();
    } catch (e) {
      if (mounted) showMessage(context, 'تعذرت الطباعة: $e', error: true);
    }
  }
}

class _PrintTab extends StatefulWidget {
  const _PrintTab();

  @override
  State<_PrintTab> createState() => _PrintTabState();
}

class _PrintTabState extends State<_PrintTab> {
  final _printables = Printables(di.sl<OperationsService>(), di.sl<PrintService>());
  String? _busy;

  Future<void> _run(String label, Future<void> Function() job) async {
    if (_busy != null) return;
    setState(() => _busy = label);
    try {
      await job();
    } catch (e) {
      if (mounted) showMessage(context, 'تعذرت الطباعة: $e', error: true);
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _printables;
    final reports = <(String, IconData, Future<void> Function())>[
      ('تقرير المبيعات', Icons.receipt_long_outlined, p.salesReport),
      ('تقرير المشتريات', Icons.shopping_cart_outlined, p.purchasesReport),
      ('أرصدة العملاء (الآجل)', Icons.people_outline, p.customerBalancesReport),
      ('أرصدة الموردين', Icons.local_shipping_outlined, p.supplierBalancesReport),
      ('تقرير المخزون', Icons.inventory_2_outlined, p.stockReport),
      ('حركة الخزينة', Icons.account_balance_outlined, p.treasuryReport),
      ('تقرير المصروفات', Icons.payments_outlined, p.expensesReport),
      ('ملخص الأرباح', Icons.trending_up, p.profitReport),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'لطباعة فاتورة أو كشف حساب: افتحها من تابة الفواتير أو الحسابات.',
          style: AppType.secondary,
        ),
        const SizedBox(height: AppTokens.s2),
        Wrap(
          spacing: AppTokens.s2,
          runSpacing: AppTokens.s2,
          children: [
            for (final (label, icon, job) in reports)
              SizedBox(
                width: 240,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTokens.s2,
                      vertical: 18,
                    ),
                    alignment: AlignmentDirectional.centerStart,
                  ),
                  onPressed: _busy == null ? () => _run(label, job) : null,
                  icon: _busy == label
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(icon),
                  label: Text(label, style: AppType.bodyBold),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
