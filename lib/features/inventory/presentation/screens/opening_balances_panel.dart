import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/design/design.dart';
import '../../../../core/di/injection.dart' as di;
import '../../../../core/presentation/form_helpers.dart';
import '../../../../core/services/opening_stock_import.dart';
import '../../../../core/services/operations_models.dart';
import '../../../../core/services/operations_service.dart';

/// الأرصدة الافتتاحية (19/11/2026): stock from the client's Excel sheet or
/// one product at a time. Opening cash, customers and suppliers are explained
/// at the top since they are entered on their own pages.
class OpeningBalancesPanel extends StatefulWidget {
  const OpeningBalancesPanel({super.key, required this.products});

  final List<StockRow> products;

  @override
  State<OpeningBalancesPanel> createState() => _OpeningBalancesPanelState();
}

class _OpeningBalancesPanelState extends State<OpeningBalancesPanel> {
  OpeningStockParse? _parsed;
  String? _fileName;
  bool _busy = false;

  Future<void> _pickExcel() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['xlsx'],
    );
    if (result == null || result.files.isEmpty) return;
    final path = result.files.first.path;
    if (path == null) return;
    setState(() => _busy = true);
    try {
      final bytes = await File(path).readAsBytes();
      final parsed = parseOpeningStockTable(readExcelTable(bytes));
      setState(() {
        _parsed = parsed;
        _fileName = result.files.first.name;
      });
    } catch (e) {
      if (mounted) showMessage(context, 'تعذرت قراءة الملف: $e', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _import() async {
    final lines = _parsed?.lines ?? const <OpeningStockLine>[];
    if (lines.isEmpty) return;
    setState(() => _busy = true);
    try {
      final n = await di.sl<OperationsService>().importOpeningStock(lines);
      if (!mounted) return;
      showMessage(context, 'تم استيراد $n صنف في المخزن الرئيسي');
      setState(() {
        _parsed = null;
        _fileName = null;
      });
    } catch (e) {
      if (mounted) showMessage(context, e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final parsed = _parsed;
    return OverlayPanel(
      title: 'الأرصدة الافتتاحية — ${AppConfig.displayDate(AppConfig.openingDateIso)}',
      actions: [
        SecondaryButton(
          label: '+ رصيد صنف',
          onPressed: () => openForm(context, OpeningStockForm(products: widget.products)),
        ),
      ],
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.s2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '• رصيد الخزنة وكل شخص: من صفحة المصروفات ← "إيداع / سحب" بتاريخ يوم الافتتاح واختيار الحساب.\n'
              '• أرصدة العملاء والموردين: في خانة الرصيد الافتتاحي عند إضافة العميل أو المورد.\n'
              '• المخزون: اختاري ملف Excel فيه أعمدة "الصنف" و"الكمية" (واختياري: اللون، المقاس، التكلفة، الوحدة).',
              style: AppType.secondary,
            ),
            const SizedBox(height: AppTokens.s2),
            Row(
              children: [
                FilledButton.icon(
                  onPressed: _busy ? null : _pickExcel,
                  icon: const Icon(Icons.upload_file),
                  label: const Text('اختيار ملف Excel'),
                ),
                const SizedBox(width: AppTokens.s2),
                if (_fileName != null) Expanded(child: Text(_fileName!, style: AppType.bodyBold)),
                if (_busy) const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
              ],
            ),
            const SizedBox(height: AppTokens.s2),
            if (parsed != null) ...[
              for (final note in parsed.skipped.take(5))
                Text(note, style: AppType.secondary.copyWith(color: AppTokens.danger)),
              if (parsed.skipped.length > 5)
                Text('و ${parsed.skipped.length - 5} سطر آخر تم تخطيه', style: AppType.secondary),
              const SizedBox(height: AppTokens.s1),
              Expanded(
                child: SimpleTable<OpeningStockLine>(
                  rows: parsed.lines,
                  emptyText: 'لا توجد أصناف صالحة في الملف',
                  columns: [
                    TableColumnDef(title: 'الصنف', flex: 2, cell: (_, r) => Text(r.name)),
                    TableColumnDef(title: 'اللون', cell: (_, r) => Text(r.color)),
                    TableColumnDef(title: 'المقاس', cell: (_, r) => Text(r.size)),
                    TableColumnDef(title: 'الكمية', cell: (_, r) => Text(Fmt.qty(r.quantity))),
                    TableColumnDef(title: 'التكلفة', cell: (_, r) => Text(Fmt.money(r.unitCost))),
                    TableColumnDef(title: 'القيمة', cell: (_, r) => Text(Fmt.money(r.quantity * r.unitCost))),
                  ],
                ),
              ),
              const SizedBox(height: AppTokens.s2),
              FilledButton(
                onPressed: _busy || parsed.lines.isEmpty ? null : _import,
                child: Text('استيراد ${parsed.lines.length} صنف للمخزن الرئيسي'),
              ),
            ] else
              const Spacer(),
          ],
        ),
      ),
    );
  }
}

/// رصيد افتتاحي لصنف واحد.
class OpeningStockForm extends StatefulWidget {
  const OpeningStockForm({super.key, required this.products});

  final List<StockRow> products;

  @override
  State<OpeningStockForm> createState() => _OpeningStockFormState();
}

class _OpeningStockFormState extends State<OpeningStockForm> with FormSaver {
  int? _productId;
  final _qty = TextEditingController();
  final _cost = TextEditingController();

  @override
  void dispose() {
    _qty.dispose();
    _cost.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppFormScreen(
      title: 'رصيد افتتاحي لصنف',
      saving: saving,
      error: error,
      onSave: () => save(
        () => di.sl<OperationsService>().addOpeningStock(
          productId: requireValue(_productId, 'اختر الصنف'),
          quantity: numberOf(_qty),
          unitCost: numberOf(_cost),
        ),
      ),
      fields: [
        AppDropdownField<int>(
          label: 'الصنف',
          value: _productId,
          items: {for (final p in widget.products) p.productId: p.label},
          onChanged: (v) => setState(() => _productId = v),
        ),
        Row(
          children: [
            Expanded(child: AppTextField(label: 'الكمية', controller: _qty, isNumber: true)),
            const SizedBox(width: AppTokens.s2),
            Expanded(child: AppTextField(label: 'تكلفة الوحدة', controller: _cost, isNumber: true)),
          ],
        ),
      ],
    );
  }
}
