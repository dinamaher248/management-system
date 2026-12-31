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
import 'forms/supplier_settle_form.dart';

/// المشتريات — purchase invoices, with the suppliers in a second tab.
/// The invoices tab filters by date, supplier and item.
class PurchasesPage extends StatefulWidget {
  const PurchasesPage({super.key});

  @override
  State<PurchasesPage> createState() => _PurchasesPageState();
}

class _PurchasesPageState extends State<PurchasesPage> {
  int _tab = 0;

  DateTime? _from;
  DateTime? _to;
  int? _supplierId;
  int? _productId;

  bool get _hasFilters =>
      _from != null || _to != null || _supplierId != null || _productId != null;

  void _resetFilters() => setState(() {
        _from = null;
        _to = null;
        _supplierId = null;
        _productId = null;
      });

  @override
  Widget build(BuildContext context) {
    final ops = di.sl<OperationsService>();
    return BlocProvider(
      create: (_) => PageDataCubit<PurchasesPageData>(ops.purchasesPage, ops.changes)..load(),
      child: PageBody<PurchasesPageData>(
        builder: (context, data) {
          final from = _from == null ? null : AppConfig.isoDate(_from!);
          final to = _to == null ? null : AppConfig.isoDate(_to!);
          final purchases = data.purchases
              .where((p) => inIsoRange(p.date, from: from, to: to))
              .where((p) => _supplierId == null || p.supplierId == _supplierId)
              .where((p) => _productId == null || p.productIds.contains(_productId))
              .toList();

          return ScrollingPageBody(
            content: Column(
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
                    SecondaryButton(
                      label: 'تسوية رصيد مورد',
                      onPressed: () => _settleSupplier(context, data),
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
                    valueColor:
                        data.netSupplierDebt >= 0 ? AppTokens.danger : AppTokens.success,
                  ),
                ]),
                const SizedBox(height: AppTokens.s2),
                SegmentedTabs(
                  tabs: const ['فواتير الشراء', 'الموردون'],
                  index: _tab,
                  onChanged: (i) => setState(() => _tab = i),
                ),
                if (_tab == 0) ...[
                  const SizedBox(height: AppTokens.s2),
                  FilterBar(
                    from: _from,
                    to: _to,
                    onFromChanged: (d) => setState(() => _from = d),
                    onToChanged: (d) => setState(() => _to = d),
                    hasFilters: _hasFilters,
                    onReset: _resetFilters,
                    dropdowns: [
                      FilterDropdown(
                        label: 'المورد',
                        value: _supplierId,
                        items: {
                          for (final s in data.suppliers) s.id: s.name,
                        },
                        onChanged: (v) => setState(() => _supplierId = v),
                      ),
                      FilterDropdown(
                        label: 'الصنف',
                        value: _productId,
                        items: {
                          for (final p in data.products) p.id: p.name,
                        },
                        onChanged: (v) => setState(() => _productId = v),
                      ),
                    ],
                  ),
                ],
              ],
            ),
            tableSlivers: [
              if (_tab == 0)
                SliverTable<PurchaseRow>(
                  rows: purchases,
                  emptyText: _hasFilters
                      ? 'لا توجد فواتير شراء بهذه الفلاتر'
                      : 'لا توجد فواتير شراء',
                  columns: [
                    TableColumnDef(
                      title: 'التاريخ',
                      cell: (_, r) => Text(AppConfig.displayDate(r.date)),
                    ),
                    TableColumnDef(title: 'المورد', flex: 2, cell: (_, r) => Text(r.supplierName)),
                    TableColumnDef(
                      title: 'الأصناف',
                      flex: 2,
                      cell: (_, r) => Text(r.items),
                    ),
                    TableColumnDef(title: 'الإجمالي', cell: (_, r) => Text(Fmt.money(r.total))),
                    TableColumnDef(title: 'المدفوع', cell: (_, r) => Text(Fmt.money(r.paid))),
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
                )
              else
                SliverTable<SupplierRow>(
                  rows: data.suppliers,
                  emptyText: 'لا يوجد موردون',
                  onRowTap: (s) => _paySupplier(context, data, supplier: s),
                  columns: [
                    TableColumnDef(title: 'المورد', flex: 2, cell: (_, r) => Text(r.name)),
                    TableColumnDef(title: 'الهاتف', cell: (_, r) => Text(r.phone)),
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
                    TableColumnDef(
                      title: 'إجراءات',
                      minWidth: 90,
                      cell: (ctx, r) => IconButton(
                        tooltip: r.balance >= 0 ? 'سداد' : 'تسوية كمشتريات',
                        icon: const Icon(
                          Icons.handshake_outlined,
                          size: 20,
                          color: AppTokens.primary,
                        ),
                        visualDensity: VisualDensity.compact,
                        onPressed: () => _settleSupplier(context, data, supplier: r),
                      ),
                    ),
                  ],
                ),
            ],
          );
        },
      ),
    );
  }

  void _addPurchase(BuildContext context, PurchasesPageData data) {
    if (data.suppliers.isEmpty) {
      showMessage(context, 'أضف مورداً أولاً', error: true);
      return;
    }
    openForm(
      context,
      PurchaseForm(
        suppliers: data.suppliers,
        products: data.products,
        hubs: data.hubs,
      ),
    );
  }

  void _settleSupplier(
    BuildContext context,
    PurchasesPageData data, {
    SupplierRow? supplier,
  }) {
    if (data.suppliers.isEmpty) {
      showMessage(context, 'لا يوجد موردون', error: true);
      return;
    }
    openForm(
      context,
      SupplierSettleForm(
        suppliers: data.suppliers,
        products: data.products,
        hubs: data.hubs,
        initial: supplier,
      ),
    );
  }

  void _paySupplier(BuildContext context, PurchasesPageData data, {SupplierRow? supplier}) {
    if (data.suppliers.isEmpty) {
      showMessage(context, 'لا يوجد موردون', error: true);
      return;
    }
    openForm(context, SupplierPaymentForm(suppliers: data.suppliers, initial: supplier));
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
