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

/// المبيعات — the customer is picked inside the sale; tapping a sale opens the
/// customer's card with the credit (آجل) details. Each sale can carry a rep
/// (المندوب) from the تيم, and the page scrolls as a whole.
class SalesPage extends StatelessWidget {
  const SalesPage({super.key});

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
                  title: 'الفرق بين الآجل والتحصيل',
                  value: Fmt.money(data.creditVsCollected),
                  valueColor: AppTokens.secondary,
                ),
              ]),
            ],
          ),
          tableSlivers: [
            SliverTable<SaleRow>(
              rows: data.sales,
              emptyText: 'لا توجد مبيعات',
              onRowTap: (s) {
                final id = s.customerId;
                if (id != null) openPanel(context, CustomerCardScreen(customerId: id));
              },
              columns: [
                TableColumnDef(title: 'التاريخ', cell: (_, r) => Text(AppConfig.displayDate(r.date))),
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
                  title: 'الحالة',
                  cell: (_, r) => Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: StatusBadge(r.isCash ? PaymentStatus.cash : PaymentStatus.credit),
                  ),
                ),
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
      SaleForm(customers: data.customers, products: data.products, reps: data.reps),
    );
  }
}
