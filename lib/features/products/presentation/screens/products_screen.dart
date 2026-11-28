import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/product.dart';
import '../cubit/products_cubit.dart';
import '../cubit/products_state.dart';

class ProductsScreen extends StatelessWidget {
  const ProductsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xffF8FAFC),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Action bar ───────────────────────────────────────
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              color: Colors.white,
              child: Row(
                children: [
                  const Icon(Icons.inventory_2_rounded,
                      color: Color(0xff1565C0), size: 24),
                  const SizedBox(width: 10),
                  const Text('المنتجات',
                      style: TextStyle(
                          fontSize: 20, fontWeight: FontWeight.bold)),
                  const Spacer(),
                  ElevatedButton.icon(
                    onPressed: () => _showAddDialog(context),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('إضافة منتج'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xff1565C0),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 12),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            // ── Table ────────────────────────────────────────────
            Expanded(
              child: BlocBuilder<ProductsCubit, ProductsState>(
                builder: (context, state) {
                  if (state is ProductsLoading) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (state is ProductsError) {
                    return Center(child: Text('خطأ: ${state.message}'));
                  }
                  if (state is ProductsLoaded) {
                    if (state.products.isEmpty) {
                      return const Center(
                          child: Text('لا توجد منتجات مسجّلة'));
                    }
                    return SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: Card(
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        child: DataTable(
                          columns: const [
                            DataColumn(label: Text('الاسم')),
                            DataColumn(label: Text('الوحدة')),
                            DataColumn(label: Text('الوصف')),
                            DataColumn(label: Text('الحالة')),
                            DataColumn(label: Text('إجراءات')),
                          ],
                          rows: state.products.map((p) {
                            return DataRow(cells: [
                              DataCell(Text(p.name)),
                              DataCell(Text(p.unit)),
                              DataCell(Text(p.description ?? '—')),
                              DataCell(
                                Chip(
                                  label: Text(
                                      p.isActive ? 'نشط' : 'غير نشط'),
                                  backgroundColor: p.isActive
                                      ? Colors.green.shade100
                                      : Colors.red.shade100,
                                  labelStyle: TextStyle(
                                    color: p.isActive
                                        ? Colors.green.shade800
                                        : Colors.red.shade800,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                              DataCell(Row(children: [
                                IconButton(
                                  icon: const Icon(Icons.edit_outlined,
                                      size: 18, color: Color(0xff1565C0)),
                                  tooltip: 'تعديل',
                                  onPressed: () =>
                                      _showEditDialog(context, p),
                                ),
                                if (p.isActive)
                                  IconButton(
                                    icon: Icon(Icons.block,
                                        size: 18,
                                        color: Colors.red.shade400),
                                    tooltip: 'إيقاف',
                                    onPressed: () =>
                                        _confirmDeactivate(context, p),
                                  ),
                              ])),
                            ]);
                          }).toList(),
                        ),
                      ),
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => _ProductFormDialog(
        onSave: (values) =>
            context.read<ProductsCubit>().addProduct(values),
      ),
    );
  }

  void _showEditDialog(BuildContext context, Product p) {
    showDialog(
      context: context,
      builder: (_) => _ProductFormDialog(
        initial: p,
        onSave: (values) =>
            context.read<ProductsCubit>().updateProduct(p.id, values),
      ),
    );
  }

  void _confirmDeactivate(BuildContext context, Product p) {
    showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('تأكيد الإيقاف'),
          content: Text('هل تريد إيقاف المنتج "${p.name}"؟'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('إلغاء')),
            ElevatedButton(
              onPressed: () {
                context.read<ProductsCubit>().deactivateProduct(p.id);
                Navigator.pop(ctx);
              },
              style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red.shade400,
                  foregroundColor: Colors.white),
              child: const Text('إيقاف'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductFormDialog extends StatefulWidget {
  final Product? initial;
  final Future<void> Function(Map<String, Object?>) onSave;
  const _ProductFormDialog({this.initial, required this.onSave});

  @override
  State<_ProductFormDialog> createState() => _ProductFormDialogState();
}

class _ProductFormDialogState extends State<_ProductFormDialog> {
  late final TextEditingController _name;
  late final TextEditingController _description;
  late String _unit;
  bool _saving = false;
  String? _nameError;

  static const _units = ['كرتون', 'كيس', 'كيلو', 'قطعة'];

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.initial?.name ?? '');
    _description =
        TextEditingController(text: widget.initial?.description ?? '');
    _unit = _units.contains(widget.initial?.unit)
        ? widget.initial!.unit
        : _units.first;
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.initial != null;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Dialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: SizedBox(
          width: 460,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(isEdit ? 'تعديل منتج' : 'إضافة منتج',
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 20),
                TextField(
                  controller: _name,
                  decoration: InputDecoration(
                    labelText: 'اسم المنتج *',
                    errorText: _nameError,
                    border: const OutlineInputBorder(),
                  ),
                  onChanged: (_) =>
                      setState(() => _nameError = null),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  value: _unit,
                  decoration: const InputDecoration(
                      labelText: 'الوحدة', border: OutlineInputBorder()),
                  items: _units
                      .map((u) =>
                          DropdownMenuItem(value: u, child: Text(u)))
                      .toList(),
                  onChanged: (v) => setState(() => _unit = v!),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _description,
                  decoration: const InputDecoration(
                      labelText: 'الوصف (اختياري)',
                      border: OutlineInputBorder()),
                  maxLines: 2,
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton(
                        onPressed:
                            _saving ? null : () => Navigator.pop(context),
                        child: const Text('إلغاء')),
                    const SizedBox(width: 12),
                    ElevatedButton(
                      onPressed: _saving ? null : _submit,
                      style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xff1565C0),
                          foregroundColor: Colors.white),
                      child: _saving
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white))
                          : const Text('حفظ'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (_name.text.trim().isEmpty) {
      setState(() => _nameError = 'اسم المنتج مطلوب');
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.onSave({
        'name': _name.text.trim(),
        'unit': _unit,
        'description': _description.text.trim().isEmpty
            ? null
            : _description.text.trim(),
      });
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('خطأ: $e')));
        setState(() => _saving = false);
      }
    }
  }
}

