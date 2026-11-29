import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/design/design.dart';
import '../../../../core/di/injection.dart' as di;
import '../../../../core/presentation/form_helpers.dart';
import '../../../../core/presentation/page_data_cubit.dart';
import '../../../../core/services/operations_models.dart';
import '../../../../core/services/operations_service.dart';
import 'opening_balances_panel.dart';
import 'product_form.dart';

/// المخزون — stock is raised by purchases and lowered by sales.
/// Every line sits in the main warehouse for now.
class StockPage extends StatelessWidget {
  const StockPage({super.key});

  @override
  Widget build(BuildContext context) {
    final ops = di.sl<OperationsService>();
    return BlocProvider(
      create: (_) => PageDataCubit<StockPageData>(ops.stockPage, ops.changes)..load(),
      child: PageBody<StockPageData>(
        builder: (context, data) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PageHeader(
              title: 'المخزون',
              addLabel: '+ صنف',
              onAdd: () => openForm(context, const ProductForm()),
              secondaryActions: [
                SecondaryButton(
                  label: 'أرصدة افتتاحية / Excel',
                  onPressed: () => openPanel(context, OpeningBalancesPanel(products: data.items)),
                ),
              ],
            ),
            const SizedBox(height: AppTokens.s1),
            Text('كل الأصناف في المخزن الرئيسي', style: AppType.secondary),
            const SizedBox(height: AppTokens.s2),
            NumberCardsRow(cards: [
              NumberCard(title: 'عدد الأصناف', value: Fmt.qty(data.items.length)),
              NumberCard(title: 'إجمالي الكمية', value: Fmt.qty(data.totalQuantity)),
              NumberCard(title: 'قيمة المخزون', value: Fmt.money(data.totalValue)),
              NumberCard(
                title: 'أصناف تحت الحد',
                value: Fmt.qty(data.lowCount),
                valueColor: data.lowCount > 0 ? AppTokens.secondary : null,
              ),
            ]),
            const SizedBox(height: AppTokens.s2),
            Expanded(
              child: SimpleTable<StockRow>(
                rows: data.items,
                emptyText: 'لا توجد أصناف',
                columns: [
                  TableColumnDef(title: 'الصنف', flex: 2, cell: (_, r) => Text(r.name)),
                  TableColumnDef(title: 'اللون', cell: (_, r) => Text(r.color)),
                  TableColumnDef(title: 'المقاس', cell: (_, r) => Text(r.size)),
                  TableColumnDef(title: 'الوحدة', cell: (_, r) => Text(r.unit)),
                  TableColumnDef(
                    title: 'الكمية',
                    cell: (_, r) => Text(
                      Fmt.qty(r.quantity),
                      style: AppType.bodyBold.copyWith(
                        color: r.isLow ? AppTokens.secondary : AppTokens.text,
                      ),
                    ),
                  ),
                  TableColumnDef(title: 'متوسط التكلفة', cell: (_, r) => Text(Fmt.money(r.wac))),
                  TableColumnDef(title: 'القيمة', cell: (_, r) => Text(Fmt.money(r.value))),
                  TableColumnDef(
                    title: 'تنبيه',
                    cell: (_, r) => Text(
                      r.isLow ? 'تحت الحد' : '',
                      style: AppType.bodyBold.copyWith(color: AppTokens.secondary),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
