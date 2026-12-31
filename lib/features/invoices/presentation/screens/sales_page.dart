import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/design/design.dart';
import '../../../../core/di/injection.dart' as di;
import '../../../../core/presentation/form_helpers.dart';
import '../../../../core/presentation/page_data_cubit.dart';
import '../../../../core/services/operations_models.dart';
import '../../../../core/services/operations_service.dart';
import '../../../../core/services/permissions.dart';
import '../../../../core/services/session_service.dart';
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

  DateTime? _from;
  DateTime? _to;
  int? _customerId;

  /// 1 = مدفوع، 2 = آجل، null = الكل.
  int? _payStatus;

  bool get _hasFilters =>
      _from != null || _to != null || _customerId != null || _payStatus != null;

  void _resetFilters() => setState(() {
        _from = null;
        _to = null;
        _customerId = null;
        _payStatus = null;
      });

  @override
  Widget build(BuildContext context) {
    final ops = di.sl<OperationsService>();
    return BlocProvider(
      create: (_) => PageDataCubit<SalesPageData>(ops.salesPage, ops.changes)..load(),
      child: PageBody<SalesPageData>(
        builder: (context, data) {
          final from = _from == null ? null : AppConfig.isoDate(_from!);
          final to = _to == null ? null : AppConfig.isoDate(_to!);
          final sales = data.sales
              .where((s) => inIsoRange(s.date, from: from, to: to))
              .where((s) => _customerId == null || s.customerId == _customerId)
              .where((s) => matchesPayStatus(s.remaining, _payStatus))
              .toList();
          final returns = data.returns
              .where((r) => inIsoRange(r.date, from: from, to: to))
              .where((r) => _customerId == null || r.customerId == _customerId)
              .toList();
          final returnsTotal = returns.fold<double>(0, (s, r) => s + r.totalAmount);
          final salesTotal = sales.fold<double>(0, (s, x) => s + x.amount) - returnsTotal;
          final collected = sales.fold<double>(0, (s, x) => s + x.paid) -
              returns.where((r) => r.refundCash).fold<double>(0, (s, r) => s + r.totalAmount);
          final credit = sales.fold<double>(0, (s, x) => s + x.remaining);
          // Customer balances are a running figure, not tied to a date range;
          // only the customer filter narrows them.
          final creditVsCollected = _customerId == null
              ? data.creditVsCollected
              : customersCreditTotal(
                  data.customers.where((c) => c.id == _customerId).toList(),
                );

          return ScrollingPageBody(
            content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PageHeader(
                title: 'المبيعات',
                addLabel: '+ فاتورة بيع',
                onAdd: () => _addSale(context, data),
                secondaryActions: [
                  AdminOnlyButton(
                    label: '+ مرتجع من عميل',
                    allowed: di.sl<SessionService>().isAdmin,
                    permission: AppPermission.manageReturns,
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
              if (_hasFilters) ...[
                Text('الأرقام محسوبة على الفلاتر', style: AppType.secondary),
                const SizedBox(height: AppTokens.s1),
              ],
              NumberCardsRow(cards: [
                NumberCard(title: 'إجمالي المبيعات', value: Fmt.money(salesTotal)),
                NumberCard(
                  title: 'المحصل',
                  value: Fmt.money(collected),
                  valueColor: AppTokens.success,
                ),
                NumberCard(
                  title: 'الآجل',
                  value: Fmt.money(credit),
                  valueColor: AppTokens.secondary,
                ),
                NumberCard(
                  title: 'المرتجعات',
                  value: Fmt.money(returnsTotal),
                  valueColor: returnsTotal > 0 ? AppTokens.danger : null,
                ),
                NumberCard(
                  title: 'الفرق بين الآجل والتحصيل',
                  value: Fmt.money(creditVsCollected),
                  valueColor: AppTokens.secondary,
                ),
              ]),
              const SizedBox(height: AppTokens.s2),
              SegmentedTabs(
                tabs: const ['فواتير البيع', 'مرتجعات العملاء'],
                index: _tab,
                onChanged: (i) => setState(() => _tab = i),
              ),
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
                    label: 'العميل',
                    width: 260,
                    value: _customerId,
                    items: {for (final c in data.customers) c.id: c.name},
                    onChanged: (v) => setState(() => _customerId = v),
                  ),
                  if (_tab == 0)
                    FilterDropdown(
                      label: 'الدفع',
                      value: _payStatus,
                      items: const {1: 'مدفوع', 2: 'آجل'},
                      onChanged: (v) => setState(() => _payStatus = v),
                    ),
                ],
              ),
            ],
          ),
          tableSlivers: [
            if (_tab == 0)
              SliverTable<SaleRow>(
                rows: sales,
                emptyText: _hasFilters ? 'لا توجد مبيعات بهذه الفلاتر' : 'لا توجد مبيعات',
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
                  TableColumnDef(
                    title: 'إجراءات',
                    minWidth: 70,
                    cell: (ctx, r) => ReverseIconButton(
                      allowed: di.sl<SessionService>().isAdmin,
                      onPressed: () => _reverseSale(ctx, r),
                    ),
                  ),
                ],
              )
            else
              SliverTable<SaleReturnRow>(
                rows: returns,
                emptyText: _hasFilters ? 'لا توجد مرتجعات بهذه الفلاتر' : 'لا توجد مرتجعات',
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
          );
        },
      ),
    );
  }

  /// Cancels a sale invoice (admin only): stock comes back, the customer
  /// balance and the cash taken with it go back, and the invoice stays on
  /// record as ملغاة.
  Future<void> _reverseSale(BuildContext context, SaleRow sale) async {
    final session = di.sl<SessionService>();
    final ops = di.sl<OperationsService>();
    await confirmReverse(
      context,
      what: 'فاتورة ${sale.number}',
      onConfirm: (reason) async {
        try {
          await ops.reverseInvoice(
            sale.id,
            reason: reason,
            reversedBy: session.user?.id,
            reversedByName: session.userName,
          );
          if (context.mounted) showMessage(context, 'تم إلغاء الفاتورة');
        } on OperationException catch (e) {
          if (context.mounted) showMessage(context, e.message, error: true);
        } catch (e) {
          if (context.mounted) showMessage(context, 'تعذر الإلغاء: $e', error: true);
        }
      },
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
