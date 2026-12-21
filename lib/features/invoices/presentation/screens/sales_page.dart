import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/design/design.dart';
import '../../../../core/di/injection.dart' as di;
import '../../../../core/presentation/form_helpers.dart';
import '../../../../core/presentation/page_data_cubit.dart';
import '../../../../core/services/operations_models.dart';
import '../../../../core/services/operations_service.dart';
import '../../../customers/presentation/screens/customer_card_screen.dart';
import '../../../customers/presentation/screens/forms/customer_form.dart';
import '../../../reps/presentation/screens/rep_form.dart';
import 'sale_form.dart';
import 'sale_return_form.dart';

/// المبيعات — a sale is recorded from a hub with its payment method
/// (كاش / تحويل / آجل); a customer return (مرتجع) is recorded against its
/// original invoice. Tapping a sale opens the customer's card.
class SalesPage extends StatefulWidget {
  const SalesPage({super.key});

  @override
  State<SalesPage> createState() => _SalesPageState();
}

class _SalesPageState extends State<SalesPage> {
  /// 0 = فواتير البيع، 1 = مرتجعات العملاء.
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final ops = di.sl<OperationsService>();
    return BlocProvider(
      create: (_) => PageDataCubit<SalesPageData>(ops.salesPage, ops.changes)..load(),
      child: PageBody<SalesPageData>(
        builder: (context, data) => ScrollingPageBody(
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PageHeader(
                title: 'المبيعات',
                addLabel: '+ فاتورة بيع',
                onAdd: () => _addSale(context, data),
                secondaryActions: [
                  SecondaryButton(
                    label: '+ مرتجع من عميل',
                    onPressed: () => _addReturn(context, data),
                  ),
                  SecondaryButton(
                    label: '+ عميل',
                    onPressed: () => openForm(context, const CustomerForm()),
                  ),
                  SecondaryButton(
                    label: '+ مندوب',
                    onPressed: () => openForm(context, const RepForm()),
                  ),
                ],
              ),
              const SizedBox(height: AppTokens.s2),
              NumberCardsRow(cards: [
                NumberCard(title: 'إجمالي المبيعات', value: Fmt.money(data.totalSales)),
                NumberCard(
                  title: 'المحصل',
                  value: Fmt.money(data.totalCollected),
                  valueColor: AppTokens.success,
                ),
                NumberCard(
                  title: 'الآجل',
                  value: Fmt.money(data.totalCredit),
                  valueColor: AppTokens.secondary,
                ),
                NumberCard(
                  title: 'المرتجعات',
                  value: Fmt.money(data.totalReturns),
                  valueColor: data.totalReturns > 0 ? AppTokens.danger : null,
                ),
                NumberCard(
                  title: 'الفرق بين الآجل والتحصيل',
                  value: Fmt.money(data.creditVsCollected),
                  valueColor: AppTokens.secondary,
                ),
              ]),
              const SizedBox(height: AppTokens.s2),
              SegmentedTabs(
                tabs: const ['فواتير البيع', 'مرتجعات العملاء'],
                index: _tab,
                onChanged: (i) => setState(() => _tab = i),
              ),
            ],
          ),
          tableSlivers: [
            if (_tab == 0)
              SliverTable<SaleRow>(
                rows: data.sales,
                emptyText: 'لا توجد مبيعات',
                onRowTap: (s) {
                  final id = s.customerId;
                  if (id != null) openPanel(context, CustomerCardScreen(customerId: id));
                },
                columns: [
                  TableColumnDef(
                    title: 'التاريخ',
                    cell: (_, r) => Text(AppConfig.displayDate(r.date)),
                  ),
                  TableColumnDef(title: 'العميل', flex: 2, cell: (_, r) => Text(r.customerName)),
                  TableColumnDef(title: 'الصنف', flex: 2, cell: (_, r) => Text(r.productName)),
                  TableColumnDef(
                    title: 'المندوب',
                    cell: (_, r) => Text(r.repName.isEmpty ? '—' : r.repName),
                  ),
                  TableColumnDef(title: 'الكمية', cell: (_, r) => Text(Fmt.qty(r.quantity))),
                  TableColumnDef(title: 'السعر', cell: (_, r) => Text(Fmt.money(r.unitPrice))),
                  TableColumnDef(title: 'الإجمالي', cell: (_, r) => Text(Fmt.money(r.amount))),
                  TableColumnDef(title: 'المتبقي', cell: (_, r) => Text(Fmt.money(r.remaining))),
                  TableColumnDef(
                    title: 'الدفع',
                    cell: (_, r) => Text(
                      r.paymentMethodLabel,
                      style: AppType.bodyBold.copyWith(
                        color: r.paymentMethodLabel == 'آجل'
                            ? AppTokens.secondary
                            : AppTokens.success,
                      ),
                    ),
                  ),
                  TableColumnDef(
                    title: 'مرتجع',
                    cell: (_, r) => Text(
                      r.hasReturns ? Fmt.qty(r.returnedQuantity) : '—',
                      style: AppType.bodyBold.copyWith(
                        color: r.hasReturns ? AppTokens.danger : AppTokens.textSecondary,
                      ),
                    ),
                  ),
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
              SliverTable<SaleReturnRow>(
                rows: data.returns,
                emptyText: 'لا توجد مرتجعات',
                columns: [
                  TableColumnDef(
                    title: 'التاريخ',
                    cell: (_, r) => Text(AppConfig.displayDate(r.date)),
                  ),
                  TableColumnDef(title: 'رقم المرتجع', cell: (_, r) => Text(r.number)),
                  TableColumnDef(title: 'العميل', flex: 2, cell: (_, r) => Text(r.customerName)),
                  TableColumnDef(
                    title: 'الفاتورة',
                    cell: (_, r) => Text(r.invoiceNumber.isEmpty ? '—' : r.invoiceNumber),
                  ),
                  TableColumnDef(title: 'الصنف', flex: 2, cell: (_, r) => Text(r.productName)),
                  TableColumnDef(title: 'الكمية', cell: (_, r) => Text(Fmt.qty(r.quantity))),
                  TableColumnDef(title: 'السعر', cell: (_, r) => Text(Fmt.money(r.unitPrice))),
                  TableColumnDef(
                    title: 'الإجمالي',
                    cell: (_, r) => Text(
                      Fmt.money(r.totalAmount),
                      style: AppType.bodyBold.copyWith(color: AppTokens.danger),
                    ),
                  ),
                  TableColumnDef(
                    title: 'التسوية',
                    cell: (_, r) => Text(r.refundCash ? 'استرداد نقدي' : 'خصم من الحساب'),
                  ),
                  TableColumnDef(title: 'المخزن', cell: (_, r) => Text(r.hubName)),
                ],
              ),
          ],
        ),
      ),
    );
  }

  void _addSale(BuildContext context, SalesPageData data) {
    if (data.customers.isEmpty) {
      showMessage(context, 'أضف عميلاً أولاً', error: true);
      return;
    }
    openForm(
      context,
      SaleForm(
        customers: data.customers,
        hubs: data.hubs,
        reps: data.reps,
        initialHubId: data.hubs.isEmpty ? null : data.hubs.first.id,
      ),
    );
  }

  void _addReturn(BuildContext context, SalesPageData data) {
    if (data.sales.isEmpty) {
      showMessage(context, 'لا توجد فواتير بيع بعد', error: true);
      return;
    }
    openForm(
      context,
      SaleReturnForm(customers: data.customers, sales: data.sales, hubs: data.hubs),
    );
  }
}
