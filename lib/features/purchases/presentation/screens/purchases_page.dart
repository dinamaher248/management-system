import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/design/design.dart';
import '../../../../core/di/injection.dart' as di;
import '../../../../core/presentation/form_helpers.dart';
import '../../../../core/presentation/page_data_cubit.dart';
import '../../../../core/services/operations_models.dart';
import '../../../../core/services/operations_service.dart';
import 'forms/purchase_form.dart';
import 'forms/supplier_form.dart';
import 'forms/supplier_payment_form.dart';

/// المشتريات — purchase invoices, with the suppliers in a second tab.
class PurchasesPage extends StatelessWidget {
  const PurchasesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final ops = di.sl<OperationsService>();
    return BlocProvider(
      create: (_) => PageDataCubit<PurchasesPageData>(ops.purchasesPage, ops.changes)..load(),
      child: DefaultTabController(
        length: 2,
        child: PageBody<PurchasesPageData>(
          builder: (context, data) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PageHeader(
                title: 'المشتريات',
                addLabel: '+ فاتورة شراء',
                onAdd: () => _addPurchase(context, data),
                secondaryActions: [
                  SecondaryButton(
                    label: '+ مورد',
                    onPressed: () => openForm(context, const SupplierForm()),
                  ),
                  SecondaryButton(
                    label: 'سداد مورد',
                    onPressed: () => _paySupplier(context, data),
                  ),
                ],
              ),
              const SizedBox(height: AppTokens.s2),
              NumberCardsRow(cards: [
                NumberCard(title: 'إجمالي المشتريات', value: Fmt.money(data.totalPurchases)),
                NumberCard(
                  title: 'مستحق للموردين',
                  value: Fmt.money(data.owedToSuppliers),
                  valueColor: AppTokens.danger,
                ),
                NumberCard(
                  title: 'مستحق لنا من الموردين',
                  value: Fmt.money(data.owedBySuppliers),
                  valueColor: AppTokens.success,
                ),
                NumberCard(
                  title: 'صافي مديونية الموردين',
                  value: data.netSupplierDebt >= 0
                      ? Fmt.money(data.netSupplierDebt)
                      : '${Fmt.money(-data.netSupplierDebt)} لنا',
                  valueColor: data.netSupplierDebt >= 0 ? AppTokens.danger : AppTokens.success,
                ),
              ]),
              const SizedBox(height: AppTokens.s2),
              const PageTabs(tabs: ['فواتير الشراء', 'الموردون']),
              const SizedBox(height: AppTokens.s2),
              Expanded(
                child: TabBarView(
                  children: [
                    _PurchasesTable(rows: data.purchases),
                    _SuppliersTable(
                      rows: data.suppliers,
                      onTap: (s) => _paySupplier(context, data, supplier: s),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _addPurchase(BuildContext context, PurchasesPageData data) {
    if (data.suppliers.isEmpty) {
      showMessage(context, 'أضف مورداً أولاً', error: true);
      return;
    }
    openForm(context, PurchaseForm(suppliers: data.suppliers, products: data.products));
  }

  void _paySupplier(BuildContext context, PurchasesPageData data, {SupplierRow? supplier}) {
    if (data.suppliers.isEmpty) {
      showMessage(context, 'لا يوجد موردون', error: true);
      return;
    }
    openForm(context, SupplierPaymentForm(suppliers: data.suppliers, initial: supplier));
  }
}

class _PurchasesTable extends StatelessWidget {
  const _PurchasesTable({required this.rows});
  final List<PurchaseRow> rows;

  @override
  Widget build(BuildContext context) {
    return SimpleTable<PurchaseRow>(
      rows: rows,
      emptyText: 'لا توجد فواتير شراء',
      columns: [
        TableColumnDef(title: 'التاريخ', cell: (_, r) => Text(AppConfig.displayDate(r.date))),
        TableColumnDef(title: 'المورد', flex: 2, cell: (_, r) => Text(r.supplierName)),
        TableColumnDef(title: 'الأصناف', flex: 2, minWidth: 160, cell: (_, r) => Text(r.items)),
        TableColumnDef(title: 'الإجمالي', cell: (_, r) => Text(Fmt.money(r.total))),
        TableColumnDef(title: 'المدفوع', cell: (_, r) => Text(Fmt.money(r.paid))),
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

class _SuppliersTable extends StatelessWidget {
  const _SuppliersTable({required this.rows, required this.onTap});
  final List<SupplierRow> rows;
  final ValueChanged<SupplierRow> onTap;

  @override
  Widget build(BuildContext context) {
    return SimpleTable<SupplierRow>(
      rows: rows,
      onRowTap: onTap,
      emptyText: 'لا يوجد موردون',
      columns: [
        TableColumnDef(title: 'المورد', flex: 2, cell: (_, r) => Text(r.name)),
        TableColumnDef(title: 'الهاتف', cell: (_, r) => Text(r.phone)),
        TableColumnDef(title: 'المشتريات', cell: (_, r) => Text(Fmt.money(r.totalPurchases))),
        TableColumnDef(title: 'المدفوع', cell: (_, r) => Text(Fmt.money(r.totalPaid))),
        TableColumnDef(
          title: 'الرصيد',
          flex: 2,
          minWidth: 160,
          cell: (_, r) => SupplierBalanceText(balance: r.balance),
        ),
      ],
    );
  }
}

/// Positive: we owe the supplier (red). Negative: the supplier owes us (green).
class SupplierBalanceText extends StatelessWidget {
  const SupplierBalanceText({super.key, required this.balance});
  final double balance;

  @override
  Widget build(BuildContext context) {
    if (balance.abs() < 0.005) return Text('0', style: AppType.body);
    final owesUs = balance < 0;
    return Text(
      '${Fmt.money(balance.abs())} ${owesUs ? '(المورد مدين لنا)' : '(علينا)'}',
      style: AppType.bodyBold.copyWith(
        color: owesUs ? AppTokens.success : AppTokens.danger,
      ),
    );
  }
}
