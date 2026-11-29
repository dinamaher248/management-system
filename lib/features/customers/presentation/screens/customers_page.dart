import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/design/design.dart';
import '../../../../core/di/injection.dart' as di;
import '../../../../core/presentation/form_helpers.dart';
import '../../../../core/presentation/page_data_cubit.dart';
import '../../../../core/services/operations_models.dart';
import '../../../../core/services/operations_service.dart';
import 'customer_card_screen.dart';
import 'forms/customer_form.dart';

/// العملاء — each row opens the customer's card with the credit details.
class CustomersPage extends StatelessWidget {
  const CustomersPage({super.key});

  @override
  Widget build(BuildContext context) {
    final ops = di.sl<OperationsService>();
    return BlocProvider(
      create: (_) => PageDataCubit<List<CustomerRow>>(ops.customers, ops.changes)..load(),
      child: PageBody<List<CustomerRow>>(
        builder: (context, rows) {
          final credit = rows.fold<double>(0, (s, c) => c.balance > 0 ? s + c.balance : s);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PageHeader(
                title: 'العملاء',
                addLabel: '+ عميل',
                onAdd: () => openForm(context, const CustomerForm()),
              ),
              const SizedBox(height: AppTokens.s2),
              NumberCardsRow(cards: [
                NumberCard(title: 'عدد العملاء', value: Fmt.qty(rows.length)),
                NumberCard(
                  title: 'إجمالي الآجل',
                  value: Fmt.money(credit),
                  valueColor: AppTokens.secondary,
                ),
                NumberCard(
                  title: 'الفرق بين الآجل والتحصيل',
                  value: Fmt.money(customersCreditTotal(rows)),
                  valueColor: AppTokens.secondary,
                ),
              ]),
              const SizedBox(height: AppTokens.s2),
              Expanded(
                child: SimpleTable<CustomerRow>(
                  rows: rows,
                  emptyText: 'لا يوجد عملاء',
                  onRowTap: (c) => openPanel(context, CustomerCardScreen(customerId: c.id)),
                  columns: [
                    TableColumnDef(title: 'العميل', flex: 2, cell: (_, r) => Text(r.name)),
                    TableColumnDef(title: 'الهاتف', cell: (_, r) => Text(r.phone)),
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
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
