import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../../core/utils/app_colors.dart';
import '../../../../customers/domain/entities/customer.dart';
import '../../../../customers/presentation/cubit/customers_cubit.dart';
import '../../../../customers/presentation/cubit/customers_state.dart';

class CustomerInfoCard extends StatelessWidget {
  final Customer customer;
  final bool isCreatingInvoice;
  final VoidCallback onCreateInvoice;

  const CustomerInfoCard({
    super.key,
    required this.customer,
    required this.isCreatingInvoice,
    required this.onCreateInvoice,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // ── Header ───────────────────────────────────────
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.primary,
                  AppColors.primary.withValues(alpha: 0.8),
                ],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(20),
              ),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: Colors.white.withValues(alpha: 0.2),
                  child: Text(
                    customer.name.isNotEmpty ? customer.name[0] : '?',
                    style: GoogleFonts.cairo(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    customer.name,
                    style: GoogleFonts.cairo(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => context.read<CustomersCubit>().load(),
                  icon: const Icon(
                    Icons.refresh,
                    color: Colors.white70,
                    size: 18,
                  ),
                  tooltip: 'تحديث',
                ),
                // IconButton(
                //   onPressed: isCreatingInvoice ? null : onCreateInvoice,
                //   icon: isCreatingInvoice
                //       ? const SizedBox(
                //           width: 20,
                //           height: 20,
                //           child: CircularProgressIndicator(
                //             strokeWidth: 2,
                //             color: Colors.white70,
                //           ),
                //         )
                //       : const Icon(
                //           Icons.receipt_long_rounded,
                //           color: Colors.white70,
                //           size: 20,
                //         ),
                //   tooltip: 'إنشاء فاتورة من بيانات العميل',
                // ),
              ],
            ),
          ),

          // ── Stats ─────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.all(16),
            child: BlocBuilder<CustomersCubit, CustomersState>(
              builder: (context, state) {
                Customer latest = customer;
                if (state is CustomersLoaded) {
                  latest = state.customers.firstWhere(
                    (x) => x.id == customer.id,
                    orElse: () => customer,
                  );
                }
                // ── لو الرهن المستلم = الرهن المصروف، نعرض الاتنين بصفر ──
                // (الدورة اتقفلت بالكامل، استعداداً لرهن جديد)
                // البيانات الحقيقية في قاعدة البيانات تفضل كما هي بدون أي تغيير
                final depositCycleClosed =
                    latest.depositReceived == latest.depositPaid;
                final displayDepositReceived = depositCycleClosed
                    ? 0.0
                    : latest.depositReceived;
                final displayDepositPaid = depositCycleClosed
                    ? 0.0
                    : latest.depositPaid;
                return Column(
                  children: [
                    Row(
                      children: [
                        _StatCell(
                          label: 'إجمالي الطماطم',
                          value: '${latest.tomatoAmount.toStringAsFixed(0)} ج',
                          icon: Icons.eco_rounded,
                          color: AppColors.primary,
                        ),
                        _vDivider(),
                        _StatCell(
                          label: 'المحصّل',
                          value: '${latest.paidAmount.toStringAsFixed(0)} ج',
                          icon: Icons.payments_rounded,
                          color: AppColors.success,
                        ),
                        _vDivider(),
                        Expanded(
                          child: Column(
                            children: [
                              Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: const Color(
                                    0xFFC62828,
                                  ).withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.warning_amber_rounded,
                                  color: Color(0xFFC62828),
                                  size: 16,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${latest.customerDebt.toStringAsFixed(0)} ج',
                                style: GoogleFonts.cairo(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xFF0D1F35),
                                ),
                                textAlign: TextAlign.center,
                              ),
                              Text(
                                'المتبقي',
                                style: GoogleFonts.cairo(
                                  fontSize: 9,
                                  color: const Color(0xFF6B7A8D),
                                ),
                                textAlign: TextAlign.center,
                              ),
                              if (displayDepositReceived > 0)
                                Container(
                                  margin: const EdgeInsets.only(top: 4),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF3E5F5),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: const Color(
                                        0xFF6A1B9A,
                                      ).withValues(alpha: 0.3),
                                    ),
                                  ),
                                  child: Text(
                                    'تأمين: ${displayDepositReceived.toStringAsFixed(0)} ج',
                                    style: GoogleFonts.cairo(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w700,
                                      color: const Color(0xFF6A1B9A),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),

                        _vDivider(),
                        _StatCell(
                          label: 'أقفاص عنده',
                          value: '${latest.remainingCrates}',
                          icon: Icons.inventory_2_rounded,
                          color: AppColors.lightBlue,
                        ),
                        _vDivider(),
                        _StatCell(
                          label: 'رهن تم استلامه من العميل',
                          value:
                              '${displayDepositReceived.toStringAsFixed(0)} ج', // ← القيمة المعروضة
                          icon: Icons.inventory_2_rounded,
                          color: const Color(0xFF6A1B9A),
                        ),

                        // _vDivider(),
                        // _StatCell(
                        //   label: 'رهن مستحق \n(أقفاص مرتجعة)',
                        //   value:
                        //       '${latest.payableDeposit.toStringAsFixed(0)} ج',
                        //   icon: Icons.assignment_return_rounded,
                        //   color: AppColors.success,
                        // ),
                        _vDivider(),
                        _StatCell(
                          label: 'رهن مصروف \n(تم دفعه للعميل)',
                          value:
                              '${displayDepositPaid.toStringAsFixed(0)} ج', // ← القيمة المعروضة
                          icon: Icons.outbox_rounded,
                          color: AppColors.orange,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: latest.netBalance > 0
                            ? const Color(0xFFFFEBEE)
                            : latest.netBalance < 0
                            ? const Color(0xFFE8F5E9)
                            : const Color(0xFFE3F2FD),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            latest.netBalance > 0
                                ? 'صافي الحساب: عليه'
                                : latest.netBalance < 0
                                ? 'صافي الحساب: له رصيد'
                                : 'الحساب متوازن',
                            style: GoogleFonts.cairo(
                              fontWeight: FontWeight.w700,
                              color: latest.netBalance > 0
                                  ? Colors.red
                                  : latest.netBalance < 0
                                  ? Colors.green
                                  : Colors.blue,
                            ),
                          ),
                          Text(
                            '${latest.netBalance.abs().toStringAsFixed(0)} ج',
                            style: GoogleFonts.cairo(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: latest.netBalance > 0
                                  ? Colors.red
                                  : latest.netBalance < 0
                                  ? Colors.green
                                  : Colors.blue,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _vDivider() => Container(
    width: 1,
    height: 48,
    color: AppColors.divider,
    margin: const EdgeInsets.symmetric(horizontal: 4),
  );
}

class _StatCell extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCell({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 16),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: GoogleFonts.cairo(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF0D1F35),
            ),
            textAlign: TextAlign.center,
          ),
          Text(
            label,
            style: GoogleFonts.cairo(
              fontSize: 9,
              color: const Color(0xFF6B7A8D),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
