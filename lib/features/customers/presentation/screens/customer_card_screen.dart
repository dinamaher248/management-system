import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/design/design.dart';
import '../../../../core/di/injection.dart' as di;
import '../../../../core/presentation/form_helpers.dart';
import '../../../../core/presentation/page_data_cubit.dart';
import '../../../../core/services/operations_models.dart';
import '../../../../core/services/operations_service.dart';
import 'forms/collection_form.dart';

/// Customer card: balance, credit (آجل) sales, all sales and collections.
class CustomerCardScreen extends StatelessWidget {
  const CustomerCardScreen({super.key, required this.customerId});

  final int customerId;

  @override
  Widget build(BuildContext context) {
    final ops = di.sl<OperationsService>();
    return BlocProvider(
      create: (_) => PageDataCubit<CustomerCardData>(
        () => ops.customerCard(customerId),
        ops.changes,
      )..load(),
      child: Scaffold(
        backgroundColor: AppTokens.background,
        appBar: AppBar(title: const Text('بطاقة العميل')),
        body: DefaultTabController(
          length: 3,
          child: PageBody<CustomerCardData>(
            builder: (context, data) {
              final c = data.customer;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PageHeader(
                    title: c.name,
                    addLabel: '+ تحصيل',
                    onAdd: () => openForm(context, CollectionForm(customer: c)),
                  ),
                  const SizedBox(height: AppTokens.s2),
                  NumberCardsRow(cards: [
                    NumberCard(title: 'رصيد افتتاحي', value: Fmt.money(c.openingDebt)),
                    NumberCard(title: 'إجمالي المبيعات', value: Fmt.money(c.totalSales)),
                    NumberCard(
                      title: 'المدفوع',
                      value: Fmt.money(c.totalPaid),
                      valueColor: AppTokens.success,
                    ),
                    NumberCard(
                      title: 'الآجل المتبقي',
                      value: Fmt.money(c.balance),
                      valueColor: AppTokens.secondary,
                    ),
                  ]),
                  const SizedBox(height: AppTokens.s2),
                  const PageTabs(tabs: ['الآجل', 'كل الفواتير', 'التحصيلات']),
                  const SizedBox(height: AppTokens.s2),
                  Expanded(
                    child: TabBarView(
                      children: [
                        _SalesTable(rows: data.creditSales, empty: 'لا يوجد آجل على العميل'),
                        _SalesTable(rows: data.sales, empty: 'لا توجد فواتير'),
                        SimpleTable<CollectionRow>(
                          rows: data.collections,
                          emptyText: 'لا توجد تحصيلات',
                          columns: [
                            TableColumnDef(
                              title: 'التاريخ',
                              cell: (_, r) => Text(AppConfig.displayDate(r.date)),
                            ),
                            TableColumnDef(
                              title: 'المبلغ',
                              cell: (_, r) => Text(
                                Fmt.money(r.amount),
                                style: AppType.bodyBold.copyWith(color: AppTokens.success),
                              ),
                            ),
                            TableColumnDef(title: 'ملاحظات', flex: 2, cell: (_, r) => Text(r.notes)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _SalesTable extends StatelessWidget {
  const _SalesTable({required this.rows, required this.empty});
  final List<SaleRow> rows;
  final String empty;

  @override
  Widget build(BuildContext context) {
    return SimpleTable<SaleRow>(
      rows: rows,
      emptyText: empty,
      columns: [
        TableColumnDef(title: 'التاريخ', cell: (_, r) => Text(AppConfig.displayDate(r.date))),
        TableColumnDef(title: 'الصنف', flex: 2, cell: (_, r) => Text(r.productName)),
        TableColumnDef(title: 'الكمية', cell: (_, r) => Text(Fmt.qty(r.quantity))),
        TableColumnDef(title: 'الإجمالي', cell: (_, r) => Text(Fmt.money(r.amount))),
        TableColumnDef(title: 'المدفوع', cell: (_, r) => Text(Fmt.money(r.paid))),
        TableColumnDef(title: 'المتبقي', cell: (_, r) => Text(Fmt.money(r.remaining))),
        TableColumnDef(
          title: 'الحالة',
          cell: (_, r) => Align(
            alignment: AlignmentDirectional.centerStart,
            child: StatusBadge(r.isCash ? PaymentStatus.cash : PaymentStatus.credit),
          ),
        ),
      ],
    );
  }
}
