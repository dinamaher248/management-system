import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/di/injection.dart' as di;
import '../../../data/datasources/customers_local_datasource.dart';
import '../../cubit/customers_cubit.dart';
import '../../cubit/customers_state.dart';
import 'add_customer_dialog.dart';
import '../../../../../features/dashboard/presentation/cubit/dashboard_cubit.dart';
import '../../../../../features/inventory/presentation/cubit/inventory_cubit.dart';

// ─────────────────────────────────────────────
//  CustomerDetailsPanel
// ─────────────────────────────────────────────

class CustomerDetailsPanel extends StatelessWidget {
  final dynamic customer;

  const CustomerDetailsPanel({super.key, required this.customer});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xffF8FAFC),
          borderRadius: BorderRadius.circular(24),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _CustomerHeader(customer: customer),
              const SizedBox(height: 20),
              _CustomerInfoCard(customer: customer),
              const SizedBox(height: 20),
              _SummaryCardsSection(customer: customer),
              const SizedBox(height: 20),
              _FinancialStatusCard(customer: customer),
              const SizedBox(height: 20),
              _AccountStatementCard(customer: customer),
              const SizedBox(height: 20),
              _ActivityLogCard(customerId: customer.id),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  1. Customer Header
// ─────────────────────────────────────────────

class _CustomerHeader extends StatelessWidget {
  final dynamic customer;
  const _CustomerHeader({required this.customer});

  @override
  Widget build(BuildContext context) {
    final String name = customer.name ?? '';
    final String initial = name.isNotEmpty ? name.characters.first : '?';

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xff1565C0), Color(0xff1976D2)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xff1565C0).withValues(alpha: .30),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .20),
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: .50),
                width: 2,
              ),
            ),
            alignment: Alignment.center,
            child: Text(
              initial,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 30,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.phone, color: Colors.white70, size: 16),
                    const SizedBox(width: 6),
                    Text(
                      customer.phone ?? '-',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () async {
              await showDialog(
                context: context,
                builder: (_) => MultiBlocProvider(
                  providers: [
                    BlocProvider.value(value: context.read<CustomersCubit>()),
                  ],
                  child: AddCustomerDialog(
                    isMeal: true,
                    customerId: customer.id,
                  ),
                ),
              );
              if (context.mounted) {
                try {
                  context.read<DashboardCubit>().load();
                } catch (_) {}
                try {
                  context.read<InventoryCubit>().load();
                } catch (_) {}
              }
            },
            child: Container(
              height: 50,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .20),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                children: [
                  Icon(Icons.add, color: Colors.white, size: 14),
                  SizedBox(width: 6),
                  Text(
                    'إضافة وجبة',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  2. Customer Information Card
// ─────────────────────────────────────────────

class _CustomerInfoCard extends StatelessWidget {
  final dynamic customer;
  const _CustomerInfoCard({required this.customer});

  @override
  Widget build(BuildContext context) {
    return _DashboardCard(
      title: 'بيانات العميل',
      icon: Icons.person_outline,
      child: Column(
        children: [
          _InfoRow(
            icon: Icons.badge_outlined,
            label: 'الاسم',
            value: customer.name ?? '-',
          ),
          const _Divider(),
          _InfoRow(
            icon: Icons.phone_outlined,
            label: 'رقم الهاتف',
            value: customer.phone ?? '-',
          ),
          const _Divider(),
          _InfoRow(
            icon: Icons.location_on_outlined,
            label: 'العنوان',
            value: customer.address ?? '-',
          ),
          const _Divider(),
          _InfoRow(
            icon: Icons.notes_outlined,
            label: 'ملاحظات',
            value: customer.notes ?? '-',
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: const Color(0xffE3F2FD),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: const Color(0xff1565C0), size: 18),
          ),
          const SizedBox(width: 14),
          SizedBox(
            width: 110,
            child: Text(
              '$label:',
              style: const TextStyle(
                color: Color(0xff64748B),
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Color(0xff1E293B),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();
  @override
  Widget build(BuildContext context) =>
      const Divider(height: 1, color: Color(0xffF1F5F9));
}

// ─────────────────────────────────────────────
//  3. Summary Cards
// ─────────────────────────────────────────────

class _SummaryCardsSection extends StatelessWidget {
  final dynamic customer;
  const _SummaryCardsSection({required this.customer});

  @override
  Widget build(BuildContext context) {
    // ── تحديد إن كان عميل قديم بناءً على بياناته الافتتاحية ──
    final bool isOldCustomer =
        (customer.openingTomatoDebt as double) > 0 ||
        (customer.openingCrates as int) > 0 ||
        (customer.openingDepositPaid as double) > 0;

    return _DashboardCard(
      title: 'ملخص الحساب',
      icon: Icons.dashboard_outlined,
      child: Wrap(
        spacing: 16,
        runSpacing: 16,
        children: [
          _SummaryCard(
            title: 'إجمالي المبيعات',
            value: '${(customer.tomatoAmount as double).toStringAsFixed(0)} ج.م',
            icon: Icons.payments,
            color: const Color(0xff0369A1),
            bgColor: const Color(0xffE0F2FE),
          ),
          _SummaryCard(
            title: 'إجمالي المسدد',
            value: '${(customer.paidAmount as double).toStringAsFixed(0)} ج.م',
            icon: Icons.check_circle_outline,
            color: const Color(0xff16A34A),
            bgColor: const Color(0xffDCFCE7),
          ),
          _SummaryCard(
            title: 'الرصيد المتبقي (مديونية)',
            value: '${(customer.netBalance as double).toStringAsFixed(0)} ج.م',
            icon: Icons.warning_amber_rounded,
            color: (customer.netBalance as double) > 0 ? const Color(0xffDC2626) : const Color(0xff16A34A),
            bgColor: (customer.netBalance as double) > 0 ? const Color(0xffFEE2E2) : const Color(0xffDCFCE7),
          ),
          _SummaryCard(
            title: 'إجمالي الكميات المسلّمة',
            value: '${customer.tomatoQuantity}',
            icon: Icons.local_shipping_outlined,
            color: const Color(0xff7C3AED),
            bgColor: const Color(0xffEDE9FE),
          ),
          if (isOldCustomer)
            _SummaryCard(
              title: 'رصيد افتتاحي سابق',
              value: '${(customer.openingTomatoDebt as double).toStringAsFixed(0)} ج.م',
              icon: Icons.history_edu,
              color: const Color(0xffF59E0B),
              bgColor: const Color(0xffFEF3C7),
            ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final Color bgColor;

  const _SummaryCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    required this.bgColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 160,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xffE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: const TextStyle(
              fontSize: 11,
              color: Color(0xff64748B),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  4. Financial Status Card
//  ── معتمد بالكامل على ديون الطماطم فقط ──
//  لا علاقة له بالرهن إطلاقاً (لا في الحساب ولا في الحالة)
// ─────────────────────────────────────────────

class _FinancialStatusCard extends StatelessWidget {
  final dynamic customer;
  const _FinancialStatusCard({required this.customer});

  @override
  Widget build(BuildContext context) {
    // صافي الحساب = ديون الطماطم فقط (netBalance == customerDebt الآن)
    final double net = customer.netBalance as double;

    final Color statusColor;
    final String statusText;
    final IconData statusIcon;

    if (net > 0) {
      statusColor = const Color(0xffDC2626);
      statusText = 'العميل عليه فلوس';
      statusIcon = Icons.trending_up;
    } else if (net < 0) {
      statusColor = const Color(0xff16A34A);
      statusText = 'للعميل رصيد دائن';
      statusIcon = Icons.trending_down;
    } else {
      statusColor = const Color(0xff0369A1);
      statusText = 'الحساب متوازن';
      statusIcon = Icons.balance;
    }

    return _DashboardCard(
      title: 'الحالة المالية وحساب العميل',
      icon: Icons.account_balance_outlined,
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: .08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: statusColor.withValues(alpha: .25)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(statusIcon, color: statusColor, size: 28),
                const SizedBox(width: 12),
                Text(
                  statusText,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // المديونية
          _FinancialRow(
            label: 'إجمالي المديونية المستحقة',
            amount: customer.customerDebt as double,
            color: const Color(0xffDC2626),
            icon: Icons.arrow_upward,
          ),
          const SizedBox(height: 16),
          const Divider(color: Color(0xffE2E8F0)),
          const SizedBox(height: 16),
          _FinancialRow(
            label: 'صافي رصيد الحساب',
            amount: net.abs(),
            color: statusColor,
            icon: Icons.calculate_outlined,
            isNet: true,
          ),
        ],
      ),
    );
  }
}

class _FinancialRow extends StatelessWidget {
  final String label;
  final num amount;
  final Color color;
  final IconData icon;
  final bool isNet;

  const _FinancialRow({
    required this.label,
    required this.amount,
    required this.color,
    required this.icon,
    this.isNet = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: isNet ? 40 : 32,
          height: isNet ? 40 : 32,
          decoration: BoxDecoration(
            color: color.withValues(alpha: .10),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: color, size: isNet ? 20 : 16),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: isNet ? 16 : 14,
              fontWeight: isNet ? FontWeight.bold : FontWeight.w500,
              color: const Color(0xff334155),
            ),
          ),
        ),
        Text(
          '${amount.toStringAsFixed(2)} ج',
          style: TextStyle(
            fontSize: isNet ? 22 : 16,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────
//  4.5 Deposit Info Card (NEW)
//  ── كارت مستقل بالكامل لحسابات الرهن ──
//  لا يدخل في صافي الحساب أو الربح أبداً
//  مجرد معلومة منفصلة للمتابعة فقط
// ─────────────────────────────────────────────

class _DepositInfoCard extends StatelessWidget {
  final dynamic customer;
  const _DepositInfoCard({required this.customer});

  @override
  Widget build(BuildContext context) {
    final double depositReceived = customer.depositReceived as double;
    final double depositPaid = customer.depositPaid as double;
    final double cratesDepositBalance = customer.cratesDepositBalance as double;
    final double totalDeposit =
        (customer.totalCratesDeposit +
                (customer.openingCrates as int) *
                    (customer.cratePrice as double))
            as double;

    return _DashboardCard(
      // title: '',
      // icon: Icons.inventory_2_outlined,
      accentColor: const Color(0xff7C3AED),
      child: Column(
        children: [
          // ── تنويه واضح للمستخدم ──
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(
              color: const Color(0xffEDE9FE),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xffC4B5FD)),
            ),
            child: const Row(
              children: [
                Icon(Icons.info_outline, color: Color(0xff7C3AED), size: 16),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'متابعة الرهن  (منفصلة — لا تؤثر على صافي الحساب)',
                    style: TextStyle(
                      fontSize: 12,
                      color: Color(0xff6D28D9),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          _StatementRow(
            label: 'إجمالي تأمين الأقفاص (الكلي)',
            value: '${totalDeposit.toStringAsFixed(2)} ج',
            icon: Icons.account_balance_wallet,
            color: const Color(0xff0891B2),
          ),
          _StatementRow(
            label: 'إجمالي الرهن الذي دفعه العميل',
            value: '${depositReceived.toStringAsFixed(2)} ج',
            icon: Icons.account_balance_wallet,
            color: const Color(0xff0891B2),
          ),
          const SizedBox(height: 10),
          _StatementRow(
            label: 'رهن مُصرَف للعميل فعلاً',
            value: '${depositPaid.toStringAsFixed(2)} ج',
            icon: Icons.outbox,
            color: const Color(0xffE65100),
          ),
          const SizedBox(height: 10),
          _StatementRow(
            label: 'رهن الأقفاص المتبقية (عهدة)',
            value: '${cratesDepositBalance.toStringAsFixed(2)} ج',
            icon: Icons.lock_outline,
            color: const Color(0xff7C3AED),
          ),
          // const SizedBox(height: 10),
          // _StatementRow(
          //   label: 'مبلغ استرداد رهن متاح الآن',
          //   value: '${payableDeposit.toStringAsFixed(2)} ج',
          //   icon: Icons.currency_exchange,
          //   color: payableDeposit > 0
          //       ? const Color(0xff16A34A)
          //       : const Color(0xff64748B),
          //   isHighlighted: payableDeposit > 0,
          // ),
          // const SizedBox(height: 10),
          // _StatementRow(
          //   label: 'رهن مستحق غير مصروف',
          //   value: '${unclaimedDeposit.toStringAsFixed(2)} ج',
          //   icon: Icons.assignment_return,
          //   color: unclaimedDeposit > 0
          //       ? const Color(0xff16A34A)
          //       : const Color(0xff64748B),
          // ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  5. Account Statement Card
//  ── الجزء الخاص بديون الطماطم فقط، والرهن منقول لكارته الخاص ──
// ─────────────────────────────────────────────

class _AccountStatementCard extends StatelessWidget {
  final dynamic customer;
  const _AccountStatementCard({required this.customer});

  @override
  Widget build(BuildContext context) {
    // ── إجمالي سعر الطماطم المستحق (يشمل المديونية السابقة) ──
    final double totalTomato = (customer.tomatoAmount as double);
    final double openingDebt = (customer.openingTomatoDebt as double);

    // إجمالي الطماطم الكلي = المديونية السابقة + الطماطم الجديدة
    final double grandTotalTomato = openingDebt + totalTomato;

    // إجمالي المبلغ المحصّل من العميل (تحصيل ديون فقط)
    final double totalPaid = (customer.paidAmount as double);

    // ── ديون الطماطم المتبقية = إجمالي كلي - مدفوع ──
    final double rawRemainingDebt = grandTotalTomato - totalPaid;

    // ديون طماطم متبقية: لا تعرض بالسالب — الحد الأدنى صفر
    final double remainingDebt = rawRemainingDebt < 0 ? 0 : rawRemainingDebt;

    // رصيد دائن: لو دفع زيادة، نعرض الفرق كرصيد في صالح العميل
    final double creditBalance = rawRemainingDebt < 0
        ? rawRemainingDebt.abs()
        : 0;

    // صافي الحساب = ديون الطماطم فقط الآن
    final double net = (customer.netBalance as double);

    return _DashboardCard(
      title: 'كشف الحساب',
      icon: Icons.receipt_long_outlined,
      accentColor: const Color(0xff1565C0),
      child: Column(
        children: [
          // ── إجمالي قيمة الطماطم الجديدة فقط ──
          _StatementRow(
            label: 'إجمالي قيمة الطماطم',
            value: '${totalTomato.toStringAsFixed(2)} ج',
            icon: Icons.eco,
            color: const Color(0xff16A34A),
          ),

          // ── مديونية سابقة (تظهر فقط لو > 0) ──
          if (openingDebt > 0) ...[
            const SizedBox(height: 10),
            _StatementRow(
              label: 'مديونية سابقة',
              value: '${openingDebt.toStringAsFixed(2)} ج',
              icon: Icons.history_edu,
              color: const Color(0xffF59E0B),
            ),
            const SizedBox(height: 10),
            // إجمالي كلي شامل المديونية السابقة
            _StatementRow(
              label: 'إجمالي المستحق (شامل السابق)',
              value: '${grandTotalTomato.toStringAsFixed(2)} ج',
              icon: Icons.calculate,
              color: const Color(0xff7C3AED),
            ),
          ],

          const SizedBox(height: 10),
          // ── إجمالي المحصّل ──
          _StatementRow(
            label: 'إجمالي المحصّل (ديون طماطم)',
            value: '${totalPaid.toStringAsFixed(2)} ج',
            icon: Icons.payments,
            color: const Color(0xff0369A1),
          ),
          const SizedBox(height: 10),

          // ── ديون طماطم متبقية: لا تعرض بالسالب ──
          _StatementRow(
            label: 'ديون طماطم متبقية',
            value: '${remainingDebt.toStringAsFixed(2)} ج',
            icon: Icons.pending_actions,
            color: remainingDebt > 0
                ? const Color(0xffD97706)
                : const Color(0xff16A34A),
          ),

          // ── رصيد دائن: يظهر فقط لو دفع زيادة ──
          if (creditBalance > 0) ...[
            const SizedBox(height: 10),
            _StatementRow(
              label: 'رصيد دائن (دفع زيادة)',
              value: '${creditBalance.toStringAsFixed(2)} ج',
              icon: Icons.account_balance_wallet_outlined,
              color: const Color(0xff16A34A),
              isHighlighted: true,
            ),
          ],

          // const SizedBox(height: 16),

          // const SizedBox(height: 20),
          _DepositInfoCard(customer: customer),
          const SizedBox(height: 16),

          // ── صافي الحساب ──
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xff1565C0), Color(0xff1976D2)],
                begin: Alignment.centerRight,
                end: Alignment.centerLeft,
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.account_balance_wallet,
                  color: Colors.white,
                  size: 24,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'صافي الحساب (طماطم فقط)',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        net > 0
                            ? 'عليه فلوس'
                            : net < 0
                            ? 'له رصيد'
                            : 'متوازن',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '${net.abs().toStringAsFixed(2)} ج',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  6. Activity Log Card (مع فلترة)
// ─────────────────────────────────────────────

class _ActivityLogCard extends StatefulWidget {
  final int customerId;
  const _ActivityLogCard({required this.customerId});

  @override
  State<_ActivityLogCard> createState() => _ActivityLogCardState();
}

class _ActivityLogCardState extends State<_ActivityLogCard> {
  List<Map<String, Object?>> _activities = [];
  bool _loading = true;

  // ── فلترة ──
  String? _selectedAction; // null = الكل
  DateTime? _selectedDate; // null = كل الأيام

  static const _actionLabels = {
    'create_customer': ('إضافة عميل', Icons.person_add, Color(0xff1565C0)),
    'update_customer': ('تعديل بيانات العميل', Icons.edit, Color(0xff0891B2)),
    'add_meal': ('إضافة وجبة', Icons.add_shopping_cart, Color(0xff16A34A)),
    'collect': ('تحصيل مبلغ', Icons.payments, Color(0xff2E7D32)),
    'receiveEmptyCrates': (
      'استلام أقفاص',
      Icons.inventory_2,
      Color(0xff1565C0),
    ),
    'payDeposit': (
      'صرف رهن للعميل',
      Icons.account_balance_wallet,
      Color(0xffE65100),
    ),
    'receiveDepositFromCustomer': (
      'استلام تأمين من العميل',
      Icons.move_to_inbox,
      Color(0xff6A1B9A),
    ),
    'sell': ('بيع طماطم', Icons.eco, Color(0xff16A34A)),
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(_ActivityLogCard old) {
    super.didUpdateWidget(old);
    if (old.customerId != widget.customerId) {
      // عند تغيير العميل → نرجّع الفلاتر للافتراضي
      _selectedAction = null;
      _selectedDate = null;
      _load();
    }
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final ds = di.sl<CustomersLocalDataSource>();
      final data = await ds.getCustomerActivity(widget.customerId);
      if (mounted) {
        setState(() {
          _activities = data;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ── جلب العمليات الفعلية الموجودة في البيانات (للعرض في الـ dropdown) ──
  List<String> get _availableActions {
    final actions = <String>{};
    for (final row in _activities) {
      final action = row['action'] as String? ?? '';
      if (action.isNotEmpty) actions.add(action);
    }
    // العمليات الموجودة في _actionLabels أولاً (مرتّبة)
    final result = _actionLabels.keys.where(actions.contains).toList();
    // ثم أي action تانية مش في الـ map (زي 'بيع طماطم' من invoices)
    for (final a in actions) {
      if (!_actionLabels.containsKey(a)) result.add(a);
    }
    return result;
  }

  // ── الأيام التي فيها عمليات (للتقييد في DatePicker) ──
  List<DateTime> get _availableDates {
    final dates = <DateTime>{};
    for (final row in _activities) {
      final dt = DateTime.tryParse(row['created_at'] as String? ?? '');
      if (dt != null) {
        dates.add(DateTime(dt.year, dt.month, dt.day));
      }
    }
    return dates.toList()..sort();
  }

  // ── البيانات بعد تطبيق الفلاتر ──
  List<Map<String, Object?>> get _filtered {
    return _activities.where((row) {
      // فلتر العملية
      if (_selectedAction != null) {
        final action = row['action'] as String? ?? '';
        if (action != _selectedAction) return false;
      }
      // فلتر التاريخ
      if (_selectedDate != null) {
        final dt = DateTime.tryParse(row['created_at'] as String? ?? '');
        if (dt == null) return false;
        final day = DateTime(dt.year, dt.month, dt.day);
        if (day != _selectedDate) return false;
      }
      return true;
    }).toList();
  }

  String _formatDateTime(String? iso) {
    if (iso == null) return '-';
    try {
      final dt = DateTime.parse(iso).toLocal();
      final d = dt.day.toString().padLeft(2, '0');
      final mo = dt.month.toString().padLeft(2, '0');
      final y = dt.year;
      final h = dt.hour.toString().padLeft(2, '0');
      final mi = dt.minute.toString().padLeft(2, '0');
      return '$d/$mo/$y  $h:$mi';
    } catch (_) {
      return iso;
    }
  }

  String _formatDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  String _buildSubtitle(Map<String, Object?> row) {
    final source = row['source'] as String? ?? '';
    final val = row['new_value'];
    final action = row['action'] as String? ?? '';
    final notes = row['old_value'] as String?;

    if (source == 'opening') {
      final text = val as String? ?? '';
      return text.isEmpty ? 'عميل جديد' : text;
    }
    if (action == 'receiveEmptyCrates') {
      return (val as num?)?.toStringAsFixed(0) ?? '0';
    }
    if (source == 'payment') {
      final amount = (val as num?)?.toStringAsFixed(0) ?? '0';
      final n = (notes?.isNotEmpty == true) ? ' — $notes' : '';
      return '$amount ج$n';
    }
    if (source == 'invoice') {
      final amount = (val as num?)?.toStringAsFixed(0) ?? '0';
      final qty = row['quantity'];
      final price = row['unit_price'];
      final crates = row['crates_delivered'];
      return '$amount ج | كمية: $qty | سعر: $price ج | أقفاص: $crates';
    }
    return notes?.isNotEmpty == true ? notes! : '';
  }

  // ── فتح DatePicker ──
  Future<void> _pickDate(BuildContext context) async {
    final available = _availableDates;
    if (available.isEmpty) return;

    final first = available.first;
    final last = available.last;

    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? last,
      firstDate: first,
      lastDate: last,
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
        () => _selectedDate = DateTime(picked.year, picked.month, picked.day),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<CustomersCubit, CustomersState>(
      listener: (_, state) {
        if (state is CustomersLoaded) _load();
      },
      child: _DashboardCard(
        title: 'سجل العمليات',
        icon: Icons.history,
        child: _loading
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(),
                ),
              )
            : _activities.isEmpty
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'لا توجد عمليات مسجّلة',
                    style: TextStyle(color: Color(0xff64748B)),
                  ),
                ),
              )
            : Column(
                children: [
                  // ── شريط الفلاتر ──────────────────────────────
                  _FilterBar(
                    availableActions: _availableActions,
                    selectedAction: _selectedAction,
                    selectedDate: _selectedDate,
                    actionLabels: _actionLabels,
                    onActionChanged: (v) => setState(() => _selectedAction = v),
                    onDateTap: () => _pickDate(context),
                    onDateCleared: () => setState(() => _selectedDate = null),
                    formatDate: _formatDate,
                    onRefresh: _load,
                  ),
                  const SizedBox(height: 8),

                  // ── عداد النتائج ───────────────────────────────
                  if (_selectedAction != null || _selectedDate != null)
                    Align(
                      alignment: Alignment.centerRight,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          'عرض ${_filtered.length} من ${_activities.length} عملية',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xff64748B),
                          ),
                        ),
                      ),
                    ),

                  // ── الجدول ───────────────────────────────────
                  _filtered.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.symmetric(vertical: 24),
                          child: Column(
                            children: [
                              const Icon(
                                Icons.search_off,
                                size: 48,
                                color: Color(0xffCBD5E1),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'لا توجد نتائج للفلتر المحدد',
                                style: const TextStyle(
                                  color: Color(0xff94A3B8),
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        )
                      : Table(
                          border: TableBorder.all(
                            color: const Color(0xffE2E8F0),
                            width: 0.5,
                          ),
                          defaultVerticalAlignment:
                              TableCellVerticalAlignment.middle,
                          columnWidths: const {
                            0: FlexColumnWidth(2.2),
                            1: FlexColumnWidth(2.0),
                            2: FlexColumnWidth(3.0),
                          },
                          children: [
                            TableRow(
                              decoration: const BoxDecoration(
                                color: Color(0xff1565C0),
                              ),
                              children: [
                                _TH('التاريخ والوقت'),
                                _TH('العملية'),
                                _TH('التفاصيل'),
                              ],
                            ),
                            ..._filtered.asMap().entries.map((entry) {
                              final i = entry.key;
                              final row = entry.value;
                              final action = row['action'] as String? ?? '';
                              final label = _actionLabels[action];
                              final icon = label?.$2 ?? Icons.circle;
                              final color =
                                  label?.$3 ?? const Color(0xff64748B);
                              final labelText = label?.$1 ?? action;
                              final subtitle = _buildSubtitle(row);
                              final dateStr = _formatDateTime(
                                row['created_at'] as String?,
                              );

                              return TableRow(
                                decoration: BoxDecoration(
                                  color: i.isEven
                                      ? Colors.white
                                      : const Color(0xffF8FAFC),
                                ),
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 12,
                                    ),
                                    child: Text(
                                      dateStr,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: Color(0xff475569),
                                        fontFamily: 'monospace',
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 12,
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          width: 28,
                                          height: 28,
                                          decoration: BoxDecoration(
                                            color: color.withValues(
                                              alpha: 0.12,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                          ),
                                          child: Icon(
                                            icon,
                                            color: color,
                                            size: 14,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: Text(
                                            labelText,
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: color,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 12,
                                    ),
                                    child: Text(
                                      subtitle.isEmpty ? '—' : subtitle,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: Color(0xff334155),
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              );
                            }),
                          ],
                        ),
                ],
              ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  Filter Bar Widget
// ─────────────────────────────────────────────

class _FilterBar extends StatelessWidget {
  final List<String> availableActions;
  final String? selectedAction;
  final DateTime? selectedDate;
  final Map<String, (String, IconData, Color)> actionLabels;
  final ValueChanged<String?> onActionChanged;
  final VoidCallback onDateTap;
  final VoidCallback onDateCleared;
  final String Function(DateTime) formatDate;
  final VoidCallback onRefresh;

  const _FilterBar({
    required this.availableActions,
    required this.selectedAction,
    required this.selectedDate,
    required this.actionLabels,
    required this.onActionChanged,
    required this.onDateTap,
    required this.onDateCleared,
    required this.formatDate,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xffF1F5F9),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xffE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── عنوان الفلترة + زر تحديث ──
          Row(
            children: [
              const Icon(
                Icons.filter_list_rounded,
                size: 16,
                color: Color(0xff1565C0),
              ),
              const SizedBox(width: 6),
              const Text(
                'فلترة السجل',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xff1565C0),
                ),
              ),
              const Spacer(),
              // زر مسح الفلاتر (يظهر فقط لو في فلتر مفعّل)
              if (selectedAction != null || selectedDate != null)
                TextButton.icon(
                  onPressed: () {
                    onActionChanged(null);
                    onDateCleared();
                  },
                  icon: const Icon(Icons.clear_all, size: 14),
                  label: const Text('مسح الكل'),
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xffDC2626),
                    textStyle: const TextStyle(fontSize: 11),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
              TextButton.icon(
                onPressed: onRefresh,
                icon: const Icon(Icons.refresh, size: 14),
                label: const Text('تحديث'),
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xff1565C0),
                  textStyle: const TextStyle(fontSize: 11),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // ── صف الفلاتر ──
          Row(
            children: [
              // فلتر العملية
              Expanded(
                flex: 3,
                child: _ActionDropdown(
                  availableActions: availableActions,
                  selectedAction: selectedAction,
                  actionLabels: actionLabels,
                  onChanged: onActionChanged,
                ),
              ),
              const SizedBox(width: 10),
              // فلتر التاريخ
              Expanded(
                flex: 2,
                child: _DateFilterButton(
                  selectedDate: selectedDate,
                  onTap: onDateTap,
                  onClear: onDateCleared,
                  formatDate: formatDate,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  Action Dropdown
// ─────────────────────────────────────────────

class _ActionDropdown extends StatelessWidget {
  final List<String> availableActions;
  final String? selectedAction;
  final Map<String, (String, IconData, Color)> actionLabels;
  final ValueChanged<String?> onChanged;

  const _ActionDropdown({
    required this.availableActions,
    required this.selectedAction,
    required this.actionLabels,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final label = selectedAction != null
        ? (actionLabels[selectedAction]?.$1 ?? selectedAction!)
        : 'كل العمليات';
    final color = selectedAction != null
        ? (actionLabels[selectedAction]?.$3 ?? const Color(0xff1565C0))
        : const Color(0xff64748B);
    final icon = selectedAction != null
        ? (actionLabels[selectedAction]?.$2 ?? Icons.circle)
        : Icons.list_alt_rounded;

    return GestureDetector(
      onTap: () => _showActionPicker(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selectedAction != null
                ? color.withValues(alpha: 0.5)
                : const Color(0xffCBD5E1),
            width: selectedAction != null ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, size: 15, color: color),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: color),
          ],
        ),
      ),
    );
  }

  void _showActionPicker(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              margin: const EdgeInsets.only(top: 8),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xffCBD5E1),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'اختر نوع العملية',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: Color(0xff1E293B),
                ),
              ),
            ),
            const Divider(height: 1),
            // خيار "الكل"
            ListTile(
              leading: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: const Color(0xffE3F2FD),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.list_alt_rounded,
                  color: Color(0xff1565C0),
                  size: 18,
                ),
              ),
              title: const Text(
                'كل العمليات',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              trailing: selectedAction == null
                  ? const Icon(
                      Icons.check_circle,
                      color: Color(0xff1565C0),
                      size: 18,
                    )
                  : null,
              onTap: () {
                onChanged(null);
                Navigator.pop(context);
              },
            ),
            // العمليات المتاحة
            ...availableActions.map((action) {
              final lbl = actionLabels[action];
              final labelText = lbl?.$1 ?? action;
              final actionIcon =
                  lbl?.$2 ??
                  (action.contains('طماطم') || action.contains('بيع')
                      ? Icons.eco
                      : Icons.receipt_long_outlined);
              final actionColor =
                  lbl?.$3 ??
                  (action.contains('طماطم') || action.contains('بيع')
                      ? const Color(0xff16A34A)
                      : const Color(0xff64748B));
              final isSelected = selectedAction == action;

              return ListTile(
                leading: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: actionColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(actionIcon, color: actionColor, size: 18),
                ),
                title: Text(
                  labelText,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: isSelected ? actionColor : const Color(0xff334155),
                  ),
                ),
                trailing: isSelected
                    ? Icon(Icons.check_circle, color: actionColor, size: 18)
                    : null,
                onTap: () {
                  onChanged(action);
                  Navigator.pop(context);
                },
              );
            }),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  Date Filter Button
// ─────────────────────────────────────────────

class _DateFilterButton extends StatelessWidget {
  final DateTime? selectedDate;
  final VoidCallback onTap;
  final VoidCallback onClear;
  final String Function(DateTime) formatDate;

  const _DateFilterButton({
    required this.selectedDate,
    required this.onTap,
    required this.onClear,
    required this.formatDate,
  });

  @override
  Widget build(BuildContext context) {
    final hasDate = selectedDate != null;
    const activeColor = Color(0xff7C3AED);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: hasDate
                ? activeColor.withValues(alpha: 0.5)
                : const Color(0xffCBD5E1),
            width: hasDate ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.calendar_today_rounded,
              size: 15,
              color: hasDate ? activeColor : const Color(0xff64748B),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                hasDate ? formatDate(selectedDate!) : 'كل الأيام',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: hasDate ? activeColor : const Color(0xff64748B),
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (hasDate)
              GestureDetector(
                onTap: onClear,
                child: const Icon(
                  Icons.close_rounded,
                  size: 14,
                  color: activeColor,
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
    );
  }
}

// ── helpers للجدول ──
class _TH extends StatelessWidget {
  final String text;
  const _TH(this.text);
  @override
  Widget build(BuildContext context) => TableCell(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
    ),
  );
}

class _StatementRow extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  // لو true يتلوّن الخلفية بلون مميز (للرصيد الدائن مثلاً)
  final bool isHighlighted;

  const _StatementRow({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.isHighlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        // لو مميّز يأخذ لون الأيقونة بتعتيم خفيف
        color: isHighlighted
            ? color.withValues(alpha: 0.08)
            : const Color(0xffF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isHighlighted
              ? color.withValues(alpha: 0.4)
              : const Color(0xffE2E8F0),
        ),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                color: Color(0xff475569),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  Shared Dashboard Card Shell
// ─────────────────────────────────────────────

class _DashboardCard extends StatelessWidget {
  final String? title;
  final IconData? icon;
  final Widget child;
  final Color accentColor;

  const _DashboardCard({
    this.title,
    this.icon,
    required this.child,
    this.accentColor = const Color(0xff1565C0),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .05),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: .05),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
              ),
              border: Border(
                bottom: BorderSide(color: accentColor.withValues(alpha: .12)),
              ),
            ),
            child: title == null
                ? SizedBox()
                : Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: accentColor.withValues(alpha: .12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(icon, color: accentColor, size: 18),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        title!,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: accentColor,
                        ),
                      ),
                    ],
                  ),
          ),
          Padding(padding: const EdgeInsets.all(3), child: child),
        ],
      ),
    );
  }
}
