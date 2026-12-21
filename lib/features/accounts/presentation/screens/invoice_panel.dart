import 'package:flutter/material.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/design/design.dart';
import '../../../../core/di/injection.dart' as di;
import '../../../../core/presentation/form_helpers.dart';
import '../../../../core/services/operations_models.dart';
import '../../../../core/services/operations_service.dart';
import '../../../../core/services/print_service.dart';
import '../printables.dart';

/// One invoice shown over the page, with a print button.
class InvoicePanel extends StatelessWidget {
  const InvoicePanel({super.key, required this.invoice});

  final InvoiceRow invoice;

  @override
  Widget build(BuildContext context) {
    final inv = invoice;
    return OverlayPanel(
      title: '${inv.kindLabel} ${inv.number}',
      actions: [PrintButton(onPrint: () => _printables().invoice(inv))],
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.s3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('${inv.isSale ? 'العميل' : 'المورد'}: ${inv.party}', style: AppType.subtitle),
            const SizedBox(height: AppTokens.s1),
            Text('التاريخ: ${AppConfig.displayDate(inv.date)}', style: AppType.body),
            const SizedBox(height: AppTokens.s1),
            Text('طريقة الدفع: ${inv.paymentMethod}', style: AppType.body),
            if (inv.hasReturns) ...[
              const SizedBox(height: AppTokens.s1),
              Text(
                'المرتجع: ${Fmt.qty(inv.returnedQuantity)} بقيمة ${Fmt.money(inv.returnedAmount)}',
                style: AppType.bodyBold.copyWith(color: AppTokens.danger),
              ),
            ],
            if (inv.repName.isNotEmpty) ...[
              const SizedBox(height: AppTokens.s1),
              Text('المندوب: ${inv.repName}', style: AppType.body),
            ],
            const SizedBox(height: AppTokens.s2),
            Text(inv.items, style: AppType.body),
            const SizedBox(height: AppTokens.s3),
            NumberCardsRow(cards: [
              NumberCard(title: 'الإجمالي', value: Fmt.money(inv.total)),
              NumberCard(title: 'المدفوع', value: Fmt.money(inv.paid), valueColor: AppTokens.success),
              NumberCard(
                title: 'المتبقي',
                value: Fmt.money(inv.remaining),
                valueColor: inv.remaining > 0.0001 ? AppTokens.secondary : null,
              ),
            ]),
          ],
        ),
      ),
    );
  }
}

Printables _printables() => Printables(di.sl<OperationsService>(), di.sl<PrintService>());

/// Print button for overlay headers; shows progress while the PDF builds.
class PrintButton extends StatefulWidget {
  const PrintButton({super.key, required this.onPrint, this.label = 'طباعة'});

  final Future<void> Function() onPrint;
  final String label;

  @override
  State<PrintButton> createState() => _PrintButtonState();
}

class _PrintButtonState extends State<PrintButton> {
  bool _busy = false;

  Future<void> _run() async {
    setState(() => _busy = true);
    try {
      await widget.onPrint();
    } catch (e) {
      if (mounted) showMessage(context, 'تعذرت الطباعة: $e', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: AppTokens.s1),
      child: FilledButton.icon(
        onPressed: _busy ? null : _run,
        icon: _busy
            ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
            : const Icon(Icons.print_outlined, size: 18),
        label: Text(widget.label),
      ),
    );
  }
}
