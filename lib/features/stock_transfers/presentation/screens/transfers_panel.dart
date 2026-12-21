import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/design/design.dart';
import '../../../../core/di/injection.dart' as di;
import '../../../../core/presentation/form_helpers.dart';
import '../../../../core/presentation/page_data_cubit.dart';
import '../../../../core/services/operations_models.dart';
import '../../../../core/services/operations_service.dart';
import 'stock_transfer_form.dart';

/// الحركة بين المخازن: every transfer between hubs, newest first.
class StockTransfersPanel extends StatelessWidget {
  const StockTransfersPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final ops = di.sl<OperationsService>();
    return BlocProvider(
      create: (_) => PageDataCubit<List<TransferRow>>(ops.stockTransfers, ops.changes)..load(),
      child: OverlayPanel(
        title: 'التحويل بين المخازن',
        child: PageBody<List<TransferRow>>(
          builder: (context, rows) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PageHeader(
                title: 'التحويل بين المخازن',
                addLabel: '+ تحويل',
                onAdd: () => openForm(context, const StockTransferForm()),
              ),
              const SizedBox(height: AppTokens.s2),
              Expanded(
                child: SimpleTable<TransferRow>(
                  rows: rows,
                  emptyText: 'لا توجد تحويلات بين المخازن',
                  columns: [
                    TableColumnDef(
                      title: 'التاريخ',
                      cell: (_, r) => Text(AppConfig.displayDate(r.date)),
                    ),
                    TableColumnDef(title: 'من', cell: (_, r) => Text(r.sourceName)),
                    TableColumnDef(title: 'إلى', cell: (_, r) => Text(r.destName)),
                    TableColumnDef(title: 'الصنف', flex: 2, cell: (_, r) => Text(r.productName)),
                    TableColumnDef(title: 'الكمية', cell: (_, r) => Text(Fmt.qty(r.quantity))),
                    TableColumnDef(title: 'القيمة', cell: (_, r) => Text(Fmt.money(r.value))),
                    TableColumnDef(title: 'ملاحظات', flex: 2, cell: (_, r) => Text(r.notes)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
