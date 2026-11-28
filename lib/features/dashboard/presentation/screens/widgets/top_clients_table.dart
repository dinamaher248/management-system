import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/database/database_service.dart';
import '../../../../../core/di/injection.dart' as di;
import '../../../../customers/presentation/cubit/customers_cubit.dart';
import '../../../../customers/presentation/cubit/customers_state.dart';

class TopClientsTable extends StatefulWidget {
  const TopClientsTable({super.key});

  @override
  State<TopClientsTable> createState() => _TopClientsTableState();
}

class _TopClientsTableState extends State<TopClientsTable> {
  Map<int, String> _lastInvoiceDates = {};
  bool _datesLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadDates();
  }

  Future<void> _loadDates() async {
    final db = di.sl<DatabaseService>();
    final map = await db.getLastInvoiceDatePerCustomer();
    if (mounted) {
      setState(() {
        _lastInvoiceDates = map;
        _datesLoaded = true;
      });
    }
  }

  /// عدد الأيام منذ آخر معاملة (فاتورة) للعميل، أو منذ إنشاء سجله لو ملوش فواتير
  int _daysHolding(int customerId, String createdAt) {
    final dateStr = _lastInvoiceDates[customerId] ?? createdAt.substring(0, 10);
    final date = DateTime.tryParse(dateStr) ?? DateTime.now();
    final diff = DateTime.now().difference(date).inDays;
    return diff < 0 ? 0 : diff;
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => di.sl<CustomersCubit>()..load(),
      child: BlocBuilder<CustomersCubit, CustomersState>(
        builder: (context, state) {
          if (state is CustomersLoading || !_datesLoaded) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state is CustomersError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, color: Colors.red, size: 48),
                  const SizedBox(height: 8),
                  Text(state.message),
                  TextButton(
                    onPressed: () => context.read<CustomersCubit>().load(),
                    child: const Text('إعادة المحاولة'),
                  ),
                ],
              ),
            );
          }

          if (state is! CustomersLoaded || state.customers.isEmpty) {
            return const SizedBox();
          }

          // أفضل 50 عملاء احتفاظاً بالأقفاص
          final topClients =
              state.customers.where((c) => c.remainingCrates > 0).toList()
                ..sort(
                  (a, b) => b.remainingCrates.compareTo(a.remainingCrates),
                );

          final displayClients = topClients.take(50).toList();

          return Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: .05),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.leaderboard_rounded,
                      color: Colors.orange,
                      size: 28,
                    ),
                    const SizedBox(width: 12),
                    const Text(
                      'أكثر 50 عميلاً لديهم أقفاص',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.refresh_rounded),
                      onPressed: () {
                        context.read<CustomersCubit>().load();
                        _loadDates();
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                if (displayClients.isEmpty)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(40),
                      child: Text(
                        'لا يوجد عملاء لديهم أقفاص حالياً',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                  )
                else
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      headingRowColor: WidgetStateProperty.all(
                        Colors.grey.shade100,
                      ),
                      headingRowHeight: 50,
                      dataRowMinHeight: 52,
                      dataRowMaxHeight: 60,
                      columns: const [
                        DataColumn(label: Text('م')),
                        DataColumn(label: Text('اسم العميل')),
                        DataColumn(label: Text('المنطقة')),
                        DataColumn(label: Text('مُسلّم'), numeric: true),
                        DataColumn(label: Text('مُرتجع'), numeric: true),
                        DataColumn(label: Text('متبقي'), numeric: true),
                        DataColumn(
                          label: Text('أيام الاحتفاظ'),
                          numeric: true,
                        ), // ← بدل نسبة الاحتفاظ
                        DataColumn(label: Text('التحصيل'), numeric: true),
                        DataColumn(label: Text('صافي الحساب'), numeric: true),
                        DataColumn(label: Text('رهن مصروف'), numeric: true),
                        DataColumn(label: Text('الحالة \n(حسب ايام الاحتفاظ)')),
                      ],
                      rows: List.generate(displayClients.length, (i) {
                        final c = displayClients[i];
                        final remaining = c.remainingCrates;
                        final daysHolding = _daysHolding(c.id, c.createdAt);

                        return DataRow(
                          color: WidgetStateProperty.all(
                            i.isEven ? Colors.grey.shade50 : Colors.white,
                          ),
                          cells: [
                            DataCell(Text('${i + 1}')),
                            DataCell(
                              Text(
                                c.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            DataCell(Text(c.address ?? '-')),
                            DataCell(
                              Text('${c.openingCrates + c.cratesTaken}'),
                            ),
                            DataCell(
                              Text(
                                '${c.cratesReturned}',
                                style: const TextStyle(color: Colors.green),
                              ),
                            ),
                            DataCell(
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: remaining >= 30
                                      ? Colors.red.shade50
                                      : Colors.orange.shade50,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Text(
                                  '$remaining',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                            DataCell(
                              Text(
                                '$daysHolding يوم',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: daysHolding >= 15
                                      ? Colors.red
                                      : daysHolding >= 7
                                      ? Colors.orange
                                      : Colors.black87,
                                ),
                              ),
                            ),
                            DataCell(
                              Text('${c.paidAmount.toStringAsFixed(0)} ج'),
                            ),
                            DataCell(
                              Text(
                                '${c.netBalance.toStringAsFixed(0)} ج',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: c.netBalance > 0
                                      ? Colors.red
                                      : Colors.green,
                                ),
                              ),
                            ),
                            DataCell(
                              Text('${c.depositPaid.toStringAsFixed(0)} ج'),
                            ),
                            DataCell(_statusBadge(daysHolding)),
                          ],
                        );
                      }),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  /// الحالة على حسب عدد أيام احتفاظ العميل بالصناديق:
  /// < 7 أيام  → جيد (طبيعي، العميل لسه في وقته)
  /// 7-14 يوم  → متابعة (لازم تتابعي معاه يرجع الصناديق)
  /// 15+ يوم   → حرج (تأخير كبير، يحتاج تواصل عاجل)
  Widget _statusBadge(int daysHolding) {
    if (daysHolding >= 15) {
      return _badge('حرج', Colors.red);
    } else if (daysHolding >= 7) {
      return _badge('متابعة', Colors.orange);
    } else {
      return _badge('جيد', Colors.green);
    }
  }

  Widget _badge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
    );
  }
}
