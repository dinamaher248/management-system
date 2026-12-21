import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/design/design.dart';
import '../../../../core/di/injection.dart' as di;
import '../../../../core/presentation/form_helpers.dart';
import '../../../../core/presentation/page_data_cubit.dart';
import '../../../../core/services/operations_models.dart';
import '../../../../core/services/operations_service.dart';
import '../../../hubs/presentation/screens/hub_form.dart';
import '../../../stock_transfers/presentation/screens/transfers_panel.dart';
import 'opening_balances_panel.dart';
import 'product_form.dart';

/// المخزون — stock is raised by purchases and lowered by sales. Every product
/// can sit in more than one hub: the picker shows one hub's stock, or every
/// hub together, and stock moves between hubs from here.
class StockPage extends StatefulWidget {
  const StockPage({super.key});

  @override
  State<StockPage> createState() => _StockPageState();
}

class _StockPageState extends State<StockPage> {
  /// null = كل المخازن.
  int? _hubId;

  late final OperationsService _ops;
  late final PageDataCubit<StockPageData> _cubit;

  @override
  void initState() {
    super.initState();
    _ops = di.sl<OperationsService>();
    _cubit = PageDataCubit<StockPageData>(
      () => _ops.stockPage(hubId: _hubId),
      _ops.changes,
    )..load();
  }

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  void _selectHub(int? id) {
    setState(() => _hubId = id);
    _cubit.load();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<PageDataCubit<StockPageData>>.value(
      value: _cubit,
      child: PageBody<StockPageData>(
        builder: (context, data) => ScrollingPageBody(
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PageHeader(
                title: 'المخزون',
                addLabel: '+ صنف',
                onAdd: () => openForm(context, const ProductForm()),
                secondaryActions: [
                  SecondaryButton(
                    label: '+ مخزن',
                    onPressed: () => openForm(context, const HubForm()),
                  ),
                  SecondaryButton(
                    label: 'تحويل بين المخازن',
                    onPressed: () => openPanel(context, const StockTransfersPanel()),
                  ),
                  SecondaryButton(
                    label: 'أرصدة افتتاحية / Excel',
                    onPressed: () => openPanel(context, OpeningBalancesPanel(products: data.items)),
                  ),
                ],
              ),
              const SizedBox(height: AppTokens.s2),
              FilterBar(
                hasFilters: _hubId != null,
                onReset: () => _selectHub(null),
                dropdowns: [
                  FilterDropdown(
                    label: 'المخزن',
                    value: _hubId,
                    items: {for (final h in data.hubs) h.id: h.name},
                    onChanged: _selectHub,
                  ),
                ],
              ),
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
            ],
          ),
          tableSlivers: [
            SliverTable<StockRow>(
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
                TableColumnDef(
                  title: 'إجراءات',
                  minWidth: 110,
                  cell: (ctx, r) => Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'تعديل',
                        icon: const Icon(Icons.edit_outlined, size: 20, color: AppTokens.primary),
                        visualDensity: VisualDensity.compact,
                        onPressed: () => openForm(ctx, ProductForm(product: r)),
                      ),
                      IconButton(
                        tooltip: 'حذف',
                        icon: const Icon(Icons.delete_outline, size: 20, color: AppTokens.danger),
                        visualDensity: VisualDensity.compact,
                        onPressed: () => _confirmDelete(ctx, r),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, StockRow product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dCtx) => AlertDialog(
        title: const Text('تأكيد الحذف'),
        content: Text('هل تريد حذف الصنف "${product.label}"؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dCtx).pop(false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTokens.danger),
            onPressed: () => Navigator.of(dCtx).pop(true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await _ops.deleteProduct(product.productId);
      if (context.mounted) {
        showMessage(context, 'تم حذف الصنف');
      }
    } on OperationException catch (e) {
      if (context.mounted) {
        showMessage(context, e.message, error: true);
      }
    } catch (e) {
      if (context.mounted) {
        showMessage(context, 'تعذر الحذف: $e', error: true);
      }
    }
  }
}
