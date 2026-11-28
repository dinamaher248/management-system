import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'dart:ui' as ui;

import '../../../../core/utils/app_colors.dart';
import '../../../../core/utils/widgets/app_bar_widget.dart';
import '../../../customers/domain/entities/customer.dart';
import '../../../customers/presentation/cubit/customers_cubit.dart';
import '../../../customers/presentation/cubit/customers_state.dart';
import '../../../dashboard/presentation/cubit/dashboard_cubit.dart';
import '../../../inventory/presentation/cubit/inventory_cubit.dart';
import '../../../invoices/presentation/cubit/invoices_cubit.dart';
import '../cubit/payments_cubit.dart';
import '../cubit/payments_state.dart';

import 'widgets/activity_tables_section.dart';
import 'widgets/customer_info_card.dart';
import 'widgets/customer_search_bar.dart';
import 'widgets/operation_buttons.dart';
import 'widgets/operation_dialog.dart';
import 'widgets/operation_type.dart';
import 'widgets/payment_tile.dart';
import 'widgets/sum_card.dart';

class PaymentsCollectionsScreen extends StatefulWidget {
  const PaymentsCollectionsScreen({super.key});

  @override
  State<PaymentsCollectionsScreen> createState() =>
      _PaymentsCollectionsScreenState();
}

class _PaymentsCollectionsScreenState extends State<PaymentsCollectionsScreen>
    with SingleTickerProviderStateMixin {
  Customer? _selectedCustomer;
  late TabController _tabController;
  bool _isCreatingInvoice = false;

  // ── فلترة سجل العمليات الكامل (تاريخ + اسم عميل) ──
  DateTime? _recordsFilterDate; // null = كل الأيام
  String _recordsFilterCustomerName = ''; // فاضي = كل العملاء

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<PaymentsCubit>().load();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  String _formatDate(String? isoDate) {
    if (isoDate == null) return '';
    try {
      final dt = DateTime.parse(isoDate);
      return DateFormat('dd/MM/yyyy').format(dt);
    } catch (_) {
      return isoDate;
    }
  }

  // ── تطبيق فلتر التاريخ واسم العميل على قائمة المدفوعات الخام ──
  List<Map<String, Object?>> _applyRecordsFilter(
    List<Map<String, Object?>> payments,
  ) {
    return payments.where((p) {
      if (_recordsFilterCustomerName.trim().isNotEmpty) {
        final name = (p['customer_name'] as String? ?? '').toLowerCase();
        if (!name.contains(_recordsFilterCustomerName.trim().toLowerCase())) {
          return false;
        }
      }
      if (_recordsFilterDate != null) {
        final dt = DateTime.tryParse(p['created_at'] as String? ?? '');
        if (dt == null) return false;
        final day = DateTime(dt.year, dt.month, dt.day);
        if (day != _recordsFilterDate) return false;
      }
      return true;
    }).toList();
  }

  List<DateTime> _availableRecordDates(List<Map<String, Object?>> payments) {
    final dates = <DateTime>{};
    for (final p in payments) {
      final dt = DateTime.tryParse(p['created_at'] as String? ?? '');
      if (dt != null) dates.add(DateTime(dt.year, dt.month, dt.day));
    }
    return dates.toList()..sort();
  }

  Future<void> _pickRecordsDate(
    BuildContext context,
    List<Map<String, Object?>> payments,
  ) async {
    final available = _availableRecordDates(payments);
    if (available.isEmpty) return;

    final picked = await showDatePicker(
      context: context,
      initialDate: _recordsFilterDate ?? available.last,
      firstDate: available.first,
      lastDate: available.last,
      locale: const Locale('ar'),
      helpText: 'اختر التاريخ',
      cancelText: 'إلغاء',
      confirmText: 'تأكيد',
      selectableDayPredicate: (day) {
        final d = DateTime(day.year, day.month, day.day);
        return available.contains(d);
      },
    );

    if (picked != null) {
      setState(
        () => _recordsFilterDate = DateTime(
          picked.year,
          picked.month,
          picked.day,
        ),
      );
    }
  }

  List<Map<String, String>> _buildCollectionRows(
    List<Map<String, Object?>> payments,
  ) {
    return payments
        .where((p) => (p['type'] as String?) == 'collect' || p['type'] == null)
        .map(
          (p) => {
            'number': (p['payment_number'] as String?) ?? '',
            'customer': (p['customer_name'] as String?) ?? 'غير محدد',
            'amount': (p['amount'] as num?)?.toStringAsFixed(0) ?? '0',
            'date': _formatDate(p['created_at'] as String?),
            'notes': (p['notes'] as String?) ?? '',
            'remaining':
                (p['remaining_debt'] as num?)?.toStringAsFixed(0) ?? '0',
          },
        )
        .toList();
  }

  List<Map<String, String>> _buildCrateReturnRows(
    List<Map<String, Object?>> payments,
    double cratePrice,
  ) {
    return payments
        .where((p) => (p['type'] as String?) == 'receiveEmptyCrates')
        .map((p) {
          final crates = (p['amount'] as num?)?.toInt() ?? 0;
          final depositValue = crates * cratePrice;
          return {
            'customer': (p['customer_name'] as String?) ?? 'غير محدد',
            'crates': '$crates',
            'deposit': depositValue.toStringAsFixed(0),
            'date': _formatDate(p['created_at'] as String?),
            'notes': (p['notes'] as String?) ?? '',
          };
        })
        .toList();
  }

  List<Map<String, String>> _buildDepositRows(
    List<Map<String, Object?>> payments,
  ) {
    return payments
        .where((p) => (p['type'] as String?) == 'payDeposit')
        .map(
          (p) => {
            'customer': (p['customer_name'] as String?) ?? 'غير محدد',
            'amount': (p['amount'] as num?)?.toStringAsFixed(0) ?? '0',
            'date': _formatDate(p['created_at'] as String?),
            'notes': (p['notes'] as String?) ?? '',
          },
        )
        .toList();
  }

  List<Map<String, String>> _buildReceivedDepositsRows(
    List<Map<String, Object?>> payments,
  ) {
    return payments
        .where((p) => (p['type'] as String?) == 'receiveDepositFromCustomer')
        .map(
          (p) => {
            'customer': (p['customer_name'] as String?) ?? '',
            'amount': (p['amount'] as num?)?.toStringAsFixed(0) ?? '0',
            'date': _formatDate(p['created_at'] as String?),
            'notes': (p['notes'] as String?) ?? '',
          },
        )
        .toList();
  }

  void _openOperationDialog(OperationType type) {
    if (_selectedCustomer == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('يرجى اختيار عميل أولاً'),
          backgroundColor: AppColors.primary,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
      return;
    }
    showDialog(
      context: context,
      builder: (_) => OperationDialog(
        customer: _selectedCustomer!,
        type: type,
        onSave: (data) async {
          final amount =
              double.tryParse(data['amount']?.toString() ?? '0') ?? 0.0;
          final typeName = data['type'] as String;

          final currentDebt = _selectedCustomer!.customerDebt;
          final remainingDebt = typeName == 'collect'
              ? (currentDebt - amount).clamp(0.0, double.infinity)
              : 0.0;

          final values = {
            'customer_id': _selectedCustomer!.id,
            'payment_number': 'P${DateTime.now().millisecondsSinceEpoch}',
            'method': 'cash',
            'notes': data['notes'] ?? '',
            'type': typeName,
            'created_by': 1,
            'created_at': DateTime.now().toIso8601String(),
            'amount': amount,
            'remaining_debt': remainingDebt,
          };

          await context.read<PaymentsCubit>().create(values);

          if (context.mounted) {
            context.read<CustomersCubit>().load();
            context.read<InventoryCubit>().load();
            try {
              context.read<DashboardCubit>().load();
            } catch (_) {}
          }
          if (context.mounted) Navigator.pop(context);
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Text('تمت العملية بنجاح ✓ '),
                backgroundColor: AppColors.success,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            );
          }
        },
      ),
    );
  }

  Future<void> _createInvoiceFromCustomerData() async {
    if (_isCreatingInvoice || _selectedCustomer == null) return;

    final customer = _selectedCustomer!;
    if (customer.tomatoAmount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('لا توجد بيانات مبيعات لهذا العميل'),
          backgroundColor: Colors.orange,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isCreatingInvoice = true);

    try {
      final now = DateTime.now();
      final invoiceData = {
        'invoice_number': 'INV${now.millisecondsSinceEpoch}',
        'customer_id': customer.id,
        'customer_name': customer.name,
        'date': now.toIso8601String().substring(0, 10),
        'transaction_type': 'بيع طماطم',
        'quantity': customer.tomatoQuantity.toInt(),
        'unit_price': customer.tomatoQuantity > 0
            ? customer.tomatoAmount / customer.tomatoQuantity
            : 0.0,
        'crates_delivered': customer.cratesTaken,
        'previous_balance': customer.openingCrates,
        'current_balance': customer.remainingCrates,
        'amount': customer.tomatoAmount,
        'discount': 0.0,
        'paid_amount': customer.paidAmount,
        'remaining_amount': customer.customerDebt,
        'status': customer.customerDebt <= 0
            ? 'paid'
            : customer.paidAmount > 0
            ? 'partial'
            : 'unpaid',
        'notes': '',
        'created_at': now.toIso8601String(),
      };

      await context.read<InvoicesCubit>().createInvoice(invoiceData);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'تم إنشاء الفاتورة بمبلغ ${customer.tomatoAmount.toStringAsFixed(2)} ج ✓',
            ),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('خطأ: ${e.toString()}'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isCreatingInvoice = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<CustomersCubit, CustomersState>(
      listener: (context, state) {
        if (state is CustomersLoaded && _selectedCustomer != null) {
          final updated = state.customers.where(
            (c) => c.id == _selectedCustomer!.id,
          );
          if (updated.isNotEmpty) {
            setState(() => _selectedCustomer = updated.first);
          }
        }
      },
      child: Directionality(
        textDirection: ui.TextDirection.rtl,
        child: Scaffold(
          backgroundColor: AppColors.background,
          appBar: SharedAppBar(
            title: 'الواردات والتحصيلات',
            icon: Icons.payments_rounded,
            actions: [
              AppBarActionButton(
                icon: Icons.refresh_rounded,
                tooltip: 'تحديث',
                onPressed: () => context.read<PaymentsCubit>().load(),
              ),
            ],
          ),
          body: NestedScrollView(
            headerSliverBuilder: (context, innerBoxIsScrolled) {
              return [
                SliverToBoxAdapter(
                  child: CustomerSearchBar(
                    selectedCustomer: _selectedCustomer,
                    onSelected: (customer) =>
                        setState(() => _selectedCustomer = customer),
                  ),
                ),

                SliverToBoxAdapter(
                  child: _selectedCustomer != null
                      ? CustomerInfoCard(
                          customer: _selectedCustomer!,
                          isCreatingInvoice: _isCreatingInvoice,
                          onCreateInvoice: _createInvoiceFromCustomerData,
                        )
                      : const SizedBox.shrink(),
                ),

                SliverToBoxAdapter(
                  child: _selectedCustomer != null
                      ? OperationButtons(onOperationTap: _openOperationDialog)
                      : const SizedBox.shrink(),
                ),

                SliverToBoxAdapter(child: _buildTabBar()),
              ];
            },
            // ── المفتاح هنا: ──
            // NestedScrollView.body بيدّي للـ TabBarView ارتفاع محدد فعلي تلقائيًا
            // فـ Column + Expanded جوّاه يشتغل صح بدون أي Sliver إضافي يلخبط القياس
            body: _buildTabContent(),
          ),
        ),
      ),
    );
  }

  Widget _buildTabBar() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TabBar(
        controller: _tabController,
        labelStyle: GoogleFonts.cairo(
          fontWeight: FontWeight.w700,
          fontSize: 13,
        ),
        unselectedLabelStyle: GoogleFonts.cairo(fontSize: 13),
        labelColor: Colors.white,
        unselectedLabelColor: AppColors.textSecondary,
        indicator: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(12),
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        padding: const EdgeInsets.all(4),
        tabs: const [
          Tab(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.payments_rounded, size: 16),
                SizedBox(width: 6),
                Text('التحصيلات'),
              ],
            ),
          ),
          Tab(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.table_rows_rounded, size: 16),
                SizedBox(width: 6),
                Text('السجلات الكاملة'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabContent() {
    return TabBarView(
      controller: _tabController,
      children: [
        _buildSummaryTab(),
        BlocBuilder<PaymentsCubit, PaymentsState>(
          builder: (context, state) {
            if (state is PaymentsLoading) {
              return const Center(child: CircularProgressIndicator());
            }
            if (state is PaymentsError) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: Colors.red,
                      size: 48,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      state.message,
                      style: GoogleFonts.cairo(color: Colors.red),
                    ),
                    TextButton(
                      onPressed: () => context.read<PaymentsCubit>().load(),
                      child: Text('إعادة المحاولة', style: GoogleFonts.cairo()),
                    ),
                  ],
                ),
              );
            }
            if (state is! PaymentsLoaded || state.payments.isEmpty) {
              return Center(
                child: Text(
                  'لا توجد سجلات بعد',
                  style: GoogleFonts.cairo(color: AppColors.textSecondary),
                ),
              );
            }

            double cratePrice = 50.0;
            final custState = context.read<CustomersCubit>().state;
            if (custState is CustomersLoaded &&
                custState.customers.isNotEmpty) {
              cratePrice = custState.customers.first.cratePrice;
            }

            // ── تطبيق الفلترة على السجلات الخام قبل التحويل لصفوف عرض ──
            final filteredPayments = _applyRecordsFilter(state.payments);
            final hasActiveFilter =
                _recordsFilterDate != null ||
                _recordsFilterCustomerName.trim().isNotEmpty;

            // ── Column + Expanded عادي: TabBarView بيضمن ارتفاع محدد للـ body ──
            // وده كافٍ لتشغيل ActivityTablesSection (والـ ListView جوّاها) صحيح
            return Column(
              children: [
                _RecordsFilterBar(
                  filterDate: _recordsFilterDate,
                  customerName: _recordsFilterCustomerName,
                  onDateTap: () => _pickRecordsDate(context, state.payments),
                  onDateCleared: () =>
                      setState(() => _recordsFilterDate = null),
                  onNameChanged: (v) =>
                      setState(() => _recordsFilterCustomerName = v),
                  onClearAll: () => setState(() {
                    _recordsFilterDate = null;
                    _recordsFilterCustomerName = '';
                  }),
                  resultCount: filteredPayments.length,
                  totalCount: state.payments.length,
                  hasActiveFilter: hasActiveFilter,
                ),
                Expanded(
                  child: filteredPayments.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.search_off,
                                size: 48,
                                color: Color(0xffCBD5E1),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'لا توجد نتائج للفلتر المحدد',
                                style: GoogleFonts.cairo(
                                  color: const Color(0xff94A3B8),
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        )
                      : ActivityTablesSection(
                          collections: _buildCollectionRows(filteredPayments),
                          crateReturns: _buildCrateReturnRows(
                            filteredPayments,
                            cratePrice,
                          ),
                          depositPayouts: _buildDepositRows(filteredPayments),
                          receivedDeposits: _buildReceivedDepositsRows(
                            filteredPayments,
                          ),
                        ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildSummaryTab() {
    return BlocBuilder<PaymentsCubit, PaymentsState>(
      builder: (context, state) {
        if (state is PaymentsLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        if (state is! PaymentsLoaded) {
          return Center(
            child: Text(
              'لا توجد بيانات',
              style: GoogleFonts.cairo(color: AppColors.textSecondary),
            ),
          );
        }

        final payments = state.payments;
        final totalCollected = payments
            .where((p) => (p['type'] as String?) == 'collect')
            .fold(
              0.0,
              (sum, p) => sum + ((p['amount'] as num?)?.toDouble() ?? 0),
            );

        final totalCratesReceived = payments
            .where((p) => (p['type'] as String?) == 'receiveEmptyCrates')
            .fold(0, (sum, p) => sum + ((p['amount'] as num?)?.toInt() ?? 0));

        final totalDeposits = payments
            .where((p) => (p['type'] as String?) == 'payDeposit')
            .fold(
              0.0,
              (sum, p) => sum + ((p['amount'] as num?)?.toDouble() ?? 0),
            );

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                children: [
                  SumCard(
                    title: 'إجمالي التحصيلات',
                    value: '${totalCollected.toStringAsFixed(0)} ج',
                    icon: Icons.payments_rounded,
                    color: AppColors.success,
                  ),
                  const SizedBox(width: 12),
                  SumCard(
                    title: 'أقفاص مستلمة',
                    value: '$totalCratesReceived',
                    icon: Icons.inventory_2_rounded,
                    color: AppColors.blue,
                  ),
                  const SizedBox(width: 12),
                  SumCard(
                    title: 'رهون مصروفة',
                    value: '${totalDeposits.toStringAsFixed(0)} ج',
                    icon: Icons.account_balance_wallet_rounded,
                    color: AppColors.orange,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(16),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                        child: Text(
                          'آخر العمليات',
                          style: GoogleFonts.cairo(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                      ),
                      const Divider(height: 1),
                      ...payments.take(10).map((p) => PaymentTile(payment: p)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────
//  شريط فلترة سجل العمليات الكامل (تاريخ + اسم عميل)
// ─────────────────────────────────────────────

class _RecordsFilterBar extends StatelessWidget {
  final DateTime? filterDate;
  final String customerName;
  final VoidCallback onDateTap;
  final VoidCallback onDateCleared;
  final ValueChanged<String> onNameChanged;
  final VoidCallback onClearAll;
  final int resultCount;
  final int totalCount;
  final bool hasActiveFilter;

  const _RecordsFilterBar({
    required this.filterDate,
    required this.customerName,
    required this.onDateTap,
    required this.onDateCleared,
    required this.onNameChanged,
    required this.onClearAll,
    required this.resultCount,
    required this.totalCount,
    required this.hasActiveFilter,
  });

  String _formatDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xffF1F5F9),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xffE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.filter_list_rounded,
                size: 16,
                color: AppColors.primary,
              ),
              const SizedBox(width: 6),
              Text(
                'فلترة السجل',
                style: GoogleFonts.cairo(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
              const Spacer(),
              if (hasActiveFilter)
                TextButton.icon(
                  onPressed: onClearAll,
                  icon: const Icon(Icons.clear_all, size: 14),
                  label: Text(
                    'مسح الكل',
                    style: GoogleFonts.cairo(fontSize: 11),
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.red,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),

          Row(
            children: [
              Expanded(
                flex: 3,
                child: Container(
                  height: 42,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: customerName.trim().isNotEmpty
                          ? AppColors.primary.withValues(alpha: 0.5)
                          : const Color(0xffCBD5E1),
                      width: customerName.trim().isNotEmpty ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.search,
                        size: 16,
                        color: Color(0xff64748B),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          onChanged: onNameChanged,
                          textDirection: ui.TextDirection.rtl,
                          style: GoogleFonts.cairo(fontSize: 13),
                          decoration: InputDecoration(
                            isDense: true,
                            border: InputBorder.none,
                            hintText: 'بحث باسم العميل...',
                            hintStyle: GoogleFonts.cairo(
                              fontSize: 12,
                              color: const Color(0xff94A3B8),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: GestureDetector(
                  onTap: onDateTap,
                  child: Container(
                    height: 42,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: filterDate != null
                            ? const Color(0xff7C3AED).withValues(alpha: 0.5)
                            : const Color(0xffCBD5E1),
                        width: filterDate != null ? 1.5 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.calendar_today_rounded,
                          size: 15,
                          color: filterDate != null
                              ? const Color(0xff7C3AED)
                              : const Color(0xff64748B),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            filterDate != null
                                ? _formatDate(filterDate!)
                                : 'كل الأيام',
                            style: GoogleFonts.cairo(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: filterDate != null
                                  ? const Color(0xff7C3AED)
                                  : const Color(0xff64748B),
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (filterDate != null)
                          GestureDetector(
                            onTap: onDateCleared,
                            child: const Icon(
                              Icons.close_rounded,
                              size: 14,
                              color: Color(0xff7C3AED),
                            ),
                          )
                        else
                          const Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 16,
                            color: Color(0xff64748B),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),

          if (hasActiveFilter)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'عرض $resultCount من $totalCount عملية',
                style: GoogleFonts.cairo(
                  fontSize: 11,
                  color: const Color(0xff64748B),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
