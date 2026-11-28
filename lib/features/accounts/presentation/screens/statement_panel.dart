import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/design/design.dart';
import '../../../../core/di/injection.dart' as di;
import '../../../../core/presentation/page_data_cubit.dart';
import '../../../../core/services/operations_models.dart';
import '../../../../core/services/operations_service.dart';
import '../../../../core/services/print_service.dart';
import '../printables.dart';
import 'invoice_panel.dart' show PrintButton;

/// كشف حساب (customer or supplier) over the page, with a print button.
class StatementPanel extends StatelessWidget {
  const StatementPanel({super.key, this.customerId, this.supplierId})
      : assert((customerId == null) != (supplierId == null));

  final int? customerId;
  final int? supplierId;

  @override
  Widget build(BuildContext context) {
    final ops = di.sl<OperationsService>();
    final customer = customerId;
    final supplier = supplierId;
    return BlocProvider(
      create: (_) => PageDataCubit<AccountStatement>(
        () => customer != null ? ops.customerStatement(customer) : ops.supplierStatement(supplier!),
        ops.changes,
      )..load(),
      child: BlocBuilder<PageDataCubit<AccountStatement>, PageDataState<AccountStatement>>(
        builder: (context, state) {
          final st = state is PageDataLoaded<AccountStatement> ? state.data : null;
          return OverlayPanel(
            title: st == null ? 'كشف حساب' : 'كشف حساب ${st.name}',
            actions: [
              if (st != null)
                PrintButton(
                  label: 'طباعة الكشف',
                  onPrint: () => Printables(ops, di.sl<PrintService>()).statement(st),
                ),
            ],
            child: PageBody<AccountStatement>(builder: (context, st) => _Body(st: st)),
          );
        },
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.st});
  final AccountStatement st;

  @override
  Widget build(BuildContext context) {
    final String balanceTitle;
    final String balanceValue;
    final Color balanceColor;
    if (st.isCustomer) {
      balanceTitle = 'الآجل المتبقي';
      balanceValue = Fmt.money(st.balance);
      balanceColor = AppTokens.secondary;
    } else if (st.balance < 0) {
      balanceTitle = 'المورد مدين لنا';
      balanceValue = Fmt.money(-st.balance);
      balanceColor = AppTokens.success;
    } else {
      balanceTitle = 'علينا للمورد';
      balanceValue = Fmt.money(st.balance);
      balanceColor = AppTokens.danger;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        NumberCardsRow(cards: [
          NumberCard(title: st.isCustomer ? 'إجمالي المبيعات' : 'إجمالي المشتريات', value: Fmt.money(st.totalDebit)),
          NumberCard(title: 'إجمالي المدفوع', value: Fmt.money(st.totalCredit)),
          NumberCard(title: balanceTitle, value: balanceValue, valueColor: balanceColor),
        ]),
        const SizedBox(height: AppTokens.s2),
        Expanded(
          child: SimpleTable<StatementLine>(
            rows: st.lines,
            columns: [
              TableColumnDef(title: 'التاريخ', cell: (_, l) => Text(l.date.isEmpty ? '' : AppConfig.displayDate(l.date))),
              TableColumnDef(title: 'البيان', flex: 3, minWidth: 200, cell: (_, l) => Text(l.description)),
              TableColumnDef(
                title: st.isCustomer ? 'مبيعات' : 'مشتريات',
                cell: (_, l) => Text(l.debit == 0 ? '' : Fmt.money(l.debit)),
              ),
              TableColumnDef(
                title: 'مدفوع',
                cell: (_, l) => Text(
                  l.credit == 0 ? '' : Fmt.money(l.credit),
                  style: AppType.body.copyWith(color: AppTokens.success),
                ),
              ),
              TableColumnDef(
                title: 'الرصيد',
                cell: (_, l) => Text(Fmt.money(l.balance), style: AppType.bodyBold),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
