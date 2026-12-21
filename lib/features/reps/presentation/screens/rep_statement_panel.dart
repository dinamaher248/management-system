import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/design/design.dart';
import '../../../../core/di/injection.dart' as di;
import '../../../../core/presentation/page_data_cubit.dart';
import '../../../../core/services/operations_models.dart';
import '../../../../core/services/operations_service.dart';
import '../../../../core/services/print_service.dart';
import '../../../accounts/presentation/printables.dart';
import '../../../accounts/presentation/screens/invoice_panel.dart' show PrintButton;

/// كشف مندوب: his invoices and totals, so the client can settle him.
class RepStatementPanel extends StatelessWidget {
  const RepStatementPanel({super.key, required this.rep});

  final RepRow rep;

  @override
  Widget build(BuildContext context) {
    final ops = di.sl<OperationsService>();
    return BlocProvider(
      create: (_) => PageDataCubit<List<SaleRow>>(
        () => ops.repSales(rep.id),
        ops.changes,
      )..load(),
      child: BlocBuilder<PageDataCubit<List<SaleRow>>, PageDataState<List<SaleRow>>>(
        builder: (context, state) {
          final sales = state is PageDataLoaded<List<SaleRow>> ? state.data : null;
          return OverlayPanel(
            title: 'كشف مندوب: ${rep.name}',
            actions: [
              if (sales != null)
                PrintButton(
                  label: 'طباعة الكشف',
                  onPrint: () => Printables(ops, di.sl<PrintService>()).repStatement(rep, sales),
                ),
            ],
            child: PageBody<List<SaleRow>>(
              builder: (context, rows) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  NumberCardsRow(cards: [
                    NumberCard(title: 'عدد الفواتير', value: Fmt.qty(rows.length)),
                    NumberCard(title: 'إجمالي المبيعات', value: Fmt.money(rep.totalSales)),
                    NumberCard(
                      title: 'المحصّل',
                      value: Fmt.money(rep.totalPaid),
                      valueColor: AppTokens.success,
                    ),
                    NumberCard(
                      title: 'الآجل المتبقي',
                      value: Fmt.money(rep.totalRemaining),
                      valueColor: AppTokens.secondary,
                    ),
                  ]),
                  const SizedBox(height: AppTokens.s2),
                  Expanded(
                    child: SimpleTable<SaleRow>(
                      rows: rows,
                      emptyText: 'لا توجد فواتير لهذا المندوب',
                      columns: [
                        TableColumnDef(
                          title: 'التاريخ',
                          cell: (_, r) => Text(AppConfig.displayDate(r.date)),
                        ),
                        TableColumnDef(
                          title: 'العميل',
                          flex: 2,
                          cell: (_, r) => Text(r.customerName),
                        ),
                        TableColumnDef(
                          title: 'الصنف',
                          flex: 2,
                          cell: (_, r) => Text(r.productName),
                        ),
                        TableColumnDef(
                          title: 'الإجمالي',
                          cell: (_, r) => Text(Fmt.money(r.amount)),
                        ),
                        TableColumnDef(
                          title: 'المدفوع',
                          cell: (_, r) => Text(Fmt.money(r.paid)),
                        ),
                        TableColumnDef(
                          title: 'المتبقي',
                          cell: (_, r) => Text(
                            Fmt.money(r.remaining),
                            style: AppType.bodyBold.copyWith(
                              color: r.remaining > 0.0001
                                  ? AppTokens.secondary
                                  : AppTokens.text,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
