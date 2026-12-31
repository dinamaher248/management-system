import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/design/design.dart';
import '../../../../core/di/injection.dart' as di;
import '../../../../core/presentation/form_helpers.dart';
import '../../../../core/presentation/page_data_cubit.dart';
import '../../../../core/services/operations_models.dart';
import '../../../../core/services/operations_service.dart';
import 'customer_card_screen.dart';
import 'forms/customer_form.dart';

/// العملاء — each row opens the customer's card with the credit details.
/// The toggle shows only the customers who still owe credit (عليهم آجل).
class CustomersPage extends StatefulWidget {
  const CustomersPage({super.key});

  @override
  State<CustomersPage> createState() => _CustomersPageState();
}

class _CustomersPageState extends State<CustomersPage> {
  final _search = TextEditingController();

  /// 1 = عليهم آجل، 2 = بدون آجل، 3 = لهم رصيد عندنا، null = الكل.
  int? _creditState;
  DateTime? _from;
  DateTime? _to;

  bool get _hasFilters =>
      _search.text.trim().isNotEmpty ||
      _creditState != null ||
      _from != null ||
      _to != null;

  void _resetFilters() => setState(() {
        _search.clear();
        _creditState = null;
        _from = null;
        _to = null;
      });

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ops = di.sl<OperationsService>();
    return BlocProvider(
      create: (_) => PageDataCubit<List<CustomerRow>>(ops.customers, ops.changes)..load(),
      child: PageBody<List<CustomerRow>>(
        builder: (context, all) {
          final from = _from == null ? null : AppConfig.isoDate(_from!);
          final to = _to == null ? null : AppConfig.isoDate(_to!);
          final rows = all
              .where((c) => customerMatchesFilter(
                    c,
                    query: _search.text,
                    creditState: _creditState,
                    from: from,
                    to: to,
                  ))
              .toList();
          final credit = all.fold<double>(0, (s, c) => c.balance > 0 ? s + c.balance : s);
          return ScrollingPageBody(
            content: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PageHeader(
                  title: 'العملاء',
                  addLabel: '+ عميل',
                  onAdd: () => openForm(context, const CustomerForm()),
                ),
                const SizedBox(height: AppTokens.s2),
                NumberCardsRow(cards: [
                  NumberCard(title: 'عدد العملاء', value: Fmt.qty(all.length)),
                  NumberCard(
                    title: 'إجمالي الآجل',
                    value: Fmt.money(credit),
                    valueColor: AppTokens.secondary,
                  ),
                  NumberCard(
                    title: 'الفرق بين الآجل والتحصيل',
                    value: Fmt.money(customersCreditTotal(all)),
                    valueColor: AppTokens.secondary,
                  ),
                ]),
                const SizedBox(height: AppTokens.s2),
                FilterBar(
                  from: _from,
                  to: _to,
                  onFromChanged: (d) => setState(() => _from = d),
                  onToChanged: (d) => setState(() => _to = d),
                  hasFilters: _hasFilters,
                  onReset: _resetFilters,
                  dropdowns: [
                    SizedBox(
                      width: 240,
                      child: TextField(
                        controller: _search,
                        style: AppType.body,
                        decoration: const InputDecoration(
                          labelText: 'بحث بالاسم أو التليفون',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    FilterDropdown(
                      label: 'الحالة',
                      width: 190,
                      value: _creditState,
                      items: const {
                        1: 'عليهم آجل',
                        2: 'بدون آجل',
                        3: 'لهم رصيد عندنا',
                      },
                      onChanged: (v) => setState(() => _creditState = v),
                    ),
                  ],
                ),
                if (_hasFilters) ...[
                  const SizedBox(height: AppTokens.s1),
                  Text(
                    'الأرقام فوق على كل العملاء، والجدول على الفلاتر',
                    style: AppType.secondary,
                  ),
                ],
              ],
            ),
            tableSlivers: [
              SliverTable<CustomerRow>(
                rows: rows,
                emptyText: _hasFilters ? 'لا يوجد عملاء بهذه الفلاتر' : 'لا يوجد عملاء',
                onRowTap: (c) => openPanel(context, CustomerCardScreen(customerId: c.id)),
                columns: [
                  TableColumnDef(title: 'العميل', flex: 2, cell: (_, r) => Text(r.name)),
                  TableColumnDef(title: 'الهاتف', cell: (_, r) => Text(r.phone)),
                  TableColumnDef(
                    title: 'المبيعات',
                    cell: (_, r) => Text(Fmt.money(r.totalSales)),
                  ),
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
            ],
          );
        },
      ),
    );
  }
}
