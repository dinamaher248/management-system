import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/utils/app_colors.dart';
import '../../../../../core/utils/widgets/kpi_card.dart';
import '../../../../customers/domain/entities/customer.dart';
import '../../../../customers/presentation/cubit/customers_cubit.dart';
import '../../../../customers/presentation/cubit/customers_state.dart';
import '../../../../hubs/presentation/cubit/hubs_cubit.dart';
import '../../../../products/presentation/cubit/products_cubit.dart';
import '../../../domain/entities/invoice.dart';
import '../../cubit/invoices_cubit.dart';
import '../../cubit/invoices_state.dart';
import 'create_sales_invoice_dialog.dart';
import 'invoice_preview_dialog.dart';
import 'invoice_status_chip.dart';

/// تاب فواتير المبيعات (classic invoices)
class ClassicInvoicesTab extends StatefulWidget {
  const ClassicInvoicesTab({super.key});

  @override
  State<ClassicInvoicesTab> createState() => _ClassicInvoicesTabState();
}

class _ClassicInvoicesTabState extends State<ClassicInvoicesTab> {
  final _searchController = TextEditingController();
  DateTime? _fromDate;
  String _selectedStatus = 'all';
  Customer? _selectedCustomer;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _applyFilters() {
    final cubit = context.read<InvoicesCubit>();
    if (cubit.state is InvoicesInitial) {
      cubit.load().then((_) {
        cubit.filterInvoices(
          search: _searchController.text,
          customerId: _selectedCustomer?.id,
          fromDate: _fromDate,
          status: _selectedStatus,
        );
      });
      return;
    }
    cubit.filterInvoices(
      search: _searchController.text,
      customerId: _selectedCustomer?.id,
      fromDate: _fromDate,
      status: _selectedStatus,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'فواتير مبيعات التوزيع',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              ElevatedButton.icon(
                onPressed: () => _showCreateInvoiceDialog(context),
                icon: const Icon(Icons.add_shopping_cart, size: 18),
                label: const Text('إنشاء فاتورة مبيعات جديدة'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
        ),
        _ClassicKpiCards(),
        _InvoiceFiltersBar(
          fromDate: _fromDate,
          selectedStatus: _selectedStatus,
          selectedCustomer: _selectedCustomer,
          onCustomerSelected: (c) {
            setState(() => _selectedCustomer = c);
            _applyFilters();
          },
          onCustomerCleared: () {
            setState(() => _selectedCustomer = null);
            _applyFilters();
          },
          onDatePicked: (d) {
            setState(() => _fromDate = d);
            _applyFilters();
          },
          onStatusChanged: (s) {
            setState(() => _selectedStatus = s);
            _applyFilters();
          },
        ),
        Expanded(child: _InvoicesTable(onShowPreview: _showInvoicePreview)),
      ],
    );
  }

  void _showInvoicePreview(Invoice invoice) {
    final cubit = context.read<InvoicesCubit>();
    showDialog(
      context: context,
      builder: (_) => InvoicePreviewDialog(
        invoice: invoice,
        onPrint: () => cubit.exportToPDF(invoice),
      ),
    );
  }

  void _showCreateInvoiceDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => MultiBlocProvider(
        providers: [
          BlocProvider.value(value: context.read<InvoicesCubit>()),
          BlocProvider.value(value: context.read<CustomersCubit>()),
          BlocProvider.value(value: context.read<HubsCubit>()),
          BlocProvider.value(value: context.read<ProductsCubit>()),
        ],
        child: const CreateSalesInvoiceDialog(),
      ),
    );
  }
}

// ── KPI Cards ─────────────────────────────────────────────────
class _ClassicKpiCards extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return BlocBuilder<InvoicesCubit, InvoicesState>(
      builder: (context, state) {
        final kpiData = context.read<InvoicesCubit>().getKPIData();
        return Padding(
          padding: const EdgeInsets.all(16),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final itemWidth = (constraints.maxWidth - 36) / 4 > 200
                  ? (constraints.maxWidth - 36) / 4
                  : 200.0;
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    SizedBox(
                      width: itemWidth,
                      child: KpiCard(
                        isExpanded: false,
                        title: 'إجمالي الفواتير',
                        value: '${kpiData['totalInvoices']}',
                        icon: Icons.receipt_long,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: itemWidth,
                      child: KpiCard(
                        isExpanded: false,
                        title: 'فواتير اليوم',
                        value: '${kpiData['todayInvoices']}',
                        icon: Icons.today,
                        color: AppColors.success,
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: itemWidth,
                      child: KpiCard(
                        isExpanded: false,
                        title: 'إجمالي المبيعات',
                        value:
                            '${(kpiData['totalSales'] as double).toStringAsFixed(0)} ج',
                        icon: Icons.currency_exchange,
                        color: AppColors.warning,
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: itemWidth,
                      child: KpiCard(
                        isExpanded: false,
                        title: 'مستحقة',
                        value:
                            '${(kpiData['totalDue'] as double).toStringAsFixed(0)} ج',
                        icon: Icons.warning_amber_rounded,
                        color: AppColors.danger,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }
}

// ── Filters Bar ───────────────────────────────────────────────
class _InvoiceFiltersBar extends StatelessWidget {
  final DateTime? fromDate;
  final String selectedStatus;
  final Customer? selectedCustomer;
  final ValueChanged<Customer> onCustomerSelected;
  final VoidCallback onCustomerCleared;
  final ValueChanged<DateTime> onDatePicked;
  final ValueChanged<String> onStatusChanged;

  const _InvoiceFiltersBar({
    required this.fromDate,
    required this.selectedStatus,
    required this.selectedCustomer,
    required this.onCustomerSelected,
    required this.onCustomerCleared,
    required this.onDatePicked,
    required this.onStatusChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                children: [
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: BlocBuilder<CustomersCubit, CustomersState>(
                      builder: (context, state) {
                        final customers = state is CustomersLoaded
                            ? state.customers
                            : <Customer>[];
                        return Autocomplete<Customer>(
                          displayStringForOption: (c) => c.name,
                          optionsBuilder: (tv) {
                            final q = tv.text.toLowerCase();
                            if (q.isEmpty) return customers;
                            return customers.where(
                              (c) => c.name.toLowerCase().contains(q),
                            );
                          },
                          onSelected: onCustomerSelected,
                          fieldViewBuilder: (ctx, ctrl, focus, _) {
                            return TextFormField(
                              controller: ctrl,
                              focusNode: focus,
                              decoration: InputDecoration(
                                hintText: 'بحث باسم العميل...',
                                prefixIcon: const Icon(Icons.person_search),
                                suffixIcon: selectedCustomer != null
                                    ? IconButton(
                                        icon: const Icon(Icons.clear, size: 18),
                                        onPressed: () {
                                          ctrl.clear();
                                          onCustomerCleared();
                                        },
                                      )
                                    : null,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            );
                          },
                          optionsViewBuilder: (ctx, onSel, opts) => Align(
                            alignment: Alignment.topLeft,
                            child: Material(
                              elevation: 4,
                              borderRadius: BorderRadius.circular(12),
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxHeight: 200,
                                ),
                                child: ListView.builder(
                                  shrinkWrap: true,
                                  itemCount: opts.length,
                                  itemBuilder: (ctx, i) {
                                    final c = opts.elementAt(i);
                                    return ListTile(
                                      dense: true,
                                      title: Text(c.name),
                                      subtitle: Text(
                                        'متبقي: ${c.customerDebt.toStringAsFixed(0)} ج',
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                      onTap: () => onSel(c),
                                    );
                                  },
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _DatePickerField(
                      label: 'تاريخ اليوم',
                      value: fromDate,
                      onPick: onDatePicked,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  const Text(
                    'الحالة:',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(width: 4),
                  _StatusChip(
                    label: 'الكل',
                    value: 'all',
                    selectedStatus: selectedStatus,
                    onChanged: onStatusChanged,
                  ),
                  _StatusChip(
                    label: 'مدفوعة',
                    value: 'paid',
                    selectedStatus: selectedStatus,
                    onChanged: onStatusChanged,
                  ),
                  _StatusChip(
                    label: 'غير مدفوعة',
                    value: 'unpaid',
                    selectedStatus: selectedStatus,
                    onChanged: onStatusChanged,
                  ),
                  _StatusChip(
                    label: 'جزئية',
                    value: 'partial',
                    selectedStatus: selectedStatus,
                    onChanged: onStatusChanged,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DatePickerField extends StatelessWidget {
  final String label;
  final DateTime? value;
  final ValueChanged<DateTime> onPick;

  const _DatePickerField({
    required this.label,
    required this.value,
    required this.onPick,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: value ?? DateTime.now(),
          firstDate: DateTime(2024),
          lastDate: DateTime.now().add(const Duration(days: 365)),
        );
        if (picked != null) onPick(picked);
      },
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
        child: Text(
          value != null
              ? '${value!.day}/${value!.month}/${value!.year}'
              : 'اختر',
          style: const TextStyle(fontSize: 13),
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String label;
  final String value;
  final String selectedStatus;
  final ValueChanged<String> onChanged;

  const _StatusChip({
    required this.label,
    required this.value,
    required this.selectedStatus,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isSelected = selectedStatus == value;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => onChanged(value),
      backgroundColor: Colors.white,
      selectedColor: AppColors.primary.withValues(alpha: 0.15),
      labelStyle: TextStyle(
        color: isSelected ? AppColors.primary : Colors.black87,
        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
      ),
    );
  }
}

// ── Invoices DataTable ─────────────────────────────────────────
class _InvoicesTable extends StatelessWidget {
  final ValueChanged<Invoice> onShowPreview;

  const _InvoicesTable({required this.onShowPreview});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: AppColors.primary.withValues(alpha: 0.06), blurRadius: 20),
        ],
      ),
      child: BlocBuilder<InvoicesCubit, InvoicesState>(
        builder: (context, state) {
          if (state is InvoicesLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is InvoicesError) {
            return Center(child: Text(state.message));
          }

          final invoices = state is InvoicesLoaded
              ? (state.filteredInvoices ?? state.invoices)
              : <Invoice>[];

          if (invoices.isEmpty) {
            return const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.receipt_long, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    'لا توجد فواتير',
                    style: TextStyle(color: Colors.grey, fontSize: 16),
                  ),
                ],
              ),
            );
          }

          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SingleChildScrollView(
              child: DataTable(
                headingRowColor: WidgetStateProperty.all(
                  const Color(0xffF8FAFF),
                ),
                columns: const [
                  DataColumn(label: Text('رقم الفاتورة')),
                  DataColumn(label: Text('العميل')),
                  DataColumn(label: Text('التاريخ')),
                  DataColumn(label: Text('النوع')),
                  DataColumn(label: Text('الكمية'), numeric: true),
                  DataColumn(label: Text('سعر الوحدة'), numeric: true),
                  DataColumn(label: Text('الإجمالي'), numeric: true),
                  DataColumn(label: Text('المدفوع'), numeric: true),
                  DataColumn(label: Text('المتبقي'), numeric: true),
                  DataColumn(label: Text('الحالة')),
                  DataColumn(label: Text('إجراءات')),
                ],
                rows: invoices
                    .map((inv) => _buildDataRow(context, inv, onShowPreview))
                    .toList(),
              ),
            ),
          );
        },
      ),
    );
  }

  DataRow _buildDataRow(
    BuildContext context,
    Invoice invoice,
    ValueChanged<Invoice> onShowPreview,
  ) {
    return DataRow(
      cells: [
        DataCell(
          Text(
            invoice.invoiceNumber,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
          ),
        ),
        DataCell(Text(invoice.customerName)),
        DataCell(
          Text(
            invoice.date.length >= 10
                ? invoice.date.substring(0, 10)
                : invoice.date,
          ),
        ),
        DataCell(Text(invoice.transactionType)),
        DataCell(Text('${invoice.quantity}')),
        DataCell(Text('${invoice.unitPrice.toStringAsFixed(0)} ج')),
        DataCell(
          Text(
            '${invoice.amount.toStringAsFixed(0)} ج',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        DataCell(
          Text(
            '${invoice.paidAmount.toStringAsFixed(0)} ج',
            style: const TextStyle(color: Colors.green),
          ),
        ),
        DataCell(
          Text(
            '${invoice.remainingAmount.toStringAsFixed(0)} ج',
            style: TextStyle(
              color: invoice.remainingAmount > 0 ? Colors.red : Colors.green,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        DataCell(InvoiceStatusChip(status: invoice.status)),
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.visibility, size: 20),
                onPressed: () => onShowPreview(invoice),
                tooltip: 'عرض',
              ),
              IconButton(
                icon: const Icon(Icons.picture_as_pdf, size: 20),
                onPressed: () =>
                    context.read<InvoicesCubit>().exportToPDF(invoice),
                tooltip: 'طباعة',
              ),
              if (invoice.status != 'paid')
                IconButton(
                  icon: const Icon(
                    Icons.delete_outline,
                    size: 20,
                    color: Colors.red,
                  ),
                  onPressed: () => _deleteInvoice(context, invoice.id),
                  tooltip: 'حذف',
                ),
            ],
          ),
        ),
      ],
    );
  }

  void _deleteInvoice(BuildContext context, int id) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('تأكيد الحذف'),
        content: const Text('هل أنت متأكد أنك تريد حذف هذه الفاتورة؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await context.read<InvoicesCubit>().deleteInvoice(id);
            },
            child: const Text('حذف', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
