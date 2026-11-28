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
import '../printables.dart';
import 'invoice_panel.dart';
import 'statement_panel.dart';

/// الفواتير والحسابات — every invoice, customer and supplier accounts
/// (statements), and printing.
class AccountsPage extends StatelessWidget {
  const AccountsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final ops = di.sl<OperationsService>();
    return BlocProvider(
      create: (_) => PageDataCubit<AccountsPageData>(ops.accountsPage, ops.changes)..load(),
      child: DefaultTabController(
        length: 4,
        child: PageBody<AccountsPageData>(
          builder: (context, data) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const PageHeader(title: 'الفواتير والحسابات'),
              const SizedBox(height: AppTokens.s2),
              const PageTabs(tabs: ['الفواتير', 'حسابات العملاء', 'حسابات الموردين', 'الطباعة']),
              const SizedBox(height: AppTokens.s2),
              Expanded(
                child: TabBarView(
                  children: [
                    _InvoicesTab(rows: data.invoices),
                    _CustomerAccountsTab(rows: data.customers),
                    _SupplierAccountsTab(rows: data.suppliers),
                    const _PrintTab(),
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

class _InvoicesTab extends StatelessWidget {
  const _InvoicesTab({required this.rows});
  final List<InvoiceRow> rows;

  @override
  Widget build(BuildContext context) {
    return SimpleTable<InvoiceRow>(
      rows: rows,
      emptyText: 'لا توجد فواتير',
      onRowTap: (inv) => openPanel(context, InvoicePanel(invoice: inv)),
      columns: [
        TableColumnDef(title: 'التاريخ', cell: (_, r) => Text(AppConfig.displayDate(r.date))),
        TableColumnDef(
          title: 'النوع',
          cell: (_, r) => Text(
            r.kindLabel,
            style: AppType.bodyBold.copyWith(color: r.isSale ? AppTokens.success : AppTokens.primary),
          ),
        ),
        TableColumnDef(title: 'العميل / المورد', flex: 2, cell: (_, r) => Text(r.party)),
        TableColumnDef(title: 'البيان', flex: 2, minWidth: 160, cell: (_, r) => Text(r.items)),
        TableColumnDef(title: 'الإجمالي', cell: (_, r) => Text(Fmt.money(r.total))),
        TableColumnDef(title: 'المتبقي', cell: (_, r) => Text(Fmt.money(r.remaining))),
        TableColumnDef(
          title: 'الحالة',
          cell: (_, r) => Align(
            alignment: AlignmentDirectional.centerStart,
            child: StatusBadge(r.remaining <= 0.0001 ? PaymentStatus.cash : PaymentStatus.credit),
          ),
        ),
      ],
    );
  }
}

class _CustomerAccountsTab extends StatelessWidget {
  const _CustomerAccountsTab({required this.rows});
  final List<CustomerRow> rows;

  @override
  Widget build(BuildContext context) {
    return SimpleTable<CustomerRow>(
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
            style: AppType.bodyBold.copyWith(color: r.balance > 0 ? AppTokens.secondary : AppTokens.text),
          ),
        ),
        TableColumnDef(title: '', cell: (_, r) => Text('كشف الحساب ←', style: AppType.secondary)),
      ],
    );
  }
}

class _SupplierAccountsTab extends StatelessWidget {
  const _SupplierAccountsTab({required this.rows});
  final List<SupplierRow> rows;

  @override
  Widget build(BuildContext context) {
    return SimpleTable<SupplierRow>(
      rows: rows,
      emptyText: 'لا يوجد موردون',
      onRowTap: (s) => openPanel(context, StatementPanel(supplierId: s.id)),
      columns: [
        TableColumnDef(title: 'المورد', flex: 2, cell: (_, r) => Text(r.name)),
        TableColumnDef(title: 'المشتريات', cell: (_, r) => Text(Fmt.money(r.totalPurchases))),
        TableColumnDef(title: 'المدفوع', cell: (_, r) => Text(Fmt.money(r.totalPaid))),
        TableColumnDef(title: 'الرصيد', flex: 2, minWidth: 160, cell: (_, r) => SupplierBalanceText(balance: r.balance)),
        TableColumnDef(title: '', cell: (_, r) => Text('كشف الحساب ←', style: AppType.secondary)),
      ],
    );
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
    return SingleChildScrollView(
      child: Column(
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
                      padding: const EdgeInsets.symmetric(horizontal: AppTokens.s2, vertical: 18),
                      alignment: AlignmentDirectional.centerStart,
                    ),
                    onPressed: _busy == null ? () => _run(label, job) : null,
                    icon: _busy == label
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : Icon(icon),
                    label: Text(label, style: AppType.bodyBold),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
