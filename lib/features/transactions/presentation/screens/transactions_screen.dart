// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
// import 'package:flutter_bloc/flutter_bloc.dart';

// import '../../../../core/di/injection.dart' as di;
// import '../../../../core/utils/app_colors.dart';
// import '../../../customers/domain/entities/customer.dart';
// import '../../domain/entities/transaction_model.dart';
// import '../cubit/transactions_cubit.dart';
// import '../cubit/transactions_state.dart';
// import '../../../inventory/presentation/cubit/inventory_cubit.dart';

// class TransactionsScreen extends StatefulWidget {
//   const TransactionsScreen({super.key});

//   @override
//   State<TransactionsScreen> createState() => _TransactionsScreenState();
// }

// class _TransactionsScreenState extends State<TransactionsScreen>
//     with SingleTickerProviderStateMixin {
//   final _qtyController = TextEditingController(text: '1');
//   final _formKey = GlobalKey<FormState>();
//   late AnimationController _animController;
//   late Animation<double> _fadeAnim;

//   String? selectedType;
//   int? selectedCustomerId;
//   bool _isPanelExpanded = true;

//   // Transaction type config
//   static const _typeConfig = {
//     'delivery': (label: 'صرف', icon: Icons.arrow_circle_up_rounded, color: AppColors.primary),
//     'return':   (label: 'مرتجع', icon: Icons.arrow_circle_down_rounded, color: AppColors.success),
//     'damaged':  (label: 'تالف', icon: Icons.broken_image_rounded, color: AppColors.warning),
//     'lost':     (label: 'فاقد', icon: Icons.search_off_rounded, color: AppColors.danger),
//   };

//   @override
//   void initState() {
//     super.initState();
//     _animController = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 400),
//     );
//     _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
//     _animController.forward();
//   }

//   @override
//   void dispose() {
//     _qtyController.dispose();
//     _animController.dispose();
//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) {
//     return BlocProvider(
//       create: (_) => di.sl<TransactionsCubit>()..loadRecent(),
//       child: Directionality(
//         textDirection: TextDirection.rtl,
//         child: Scaffold(
//           backgroundColor: AppColors.background,
//           appBar: _buildAppBar(context),
//           body: FadeTransition(
//             opacity: _fadeAnim,
//             child: Column(
//               children: [
//                 _buildEntryPanel(),
//                 _buildTableSection(),
//               ],
//             ),
//           ),
//         ),
//       ),
//     );
//   }

//   // ─── AppBar ───────────────────────────────────────────────────────────────
//   PreferredSizeWidget _buildAppBar(BuildContext context) {
//     return AppBar(
//       backgroundColor: AppColors.primary,
//       elevation: 0,
//       centerTitle: false,
//       title: Row(
//         children: [
//           Container(
//             padding: const EdgeInsets.all(6),
//             decoration: BoxDecoration(
//               color: Colors.white.withOpacity(0.15),
//               borderRadius: BorderRadius.circular(8),
//             ),
//             child: const Icon(Icons.swap_horiz_rounded, color: Colors.white, size: 20),
//           ),
//           const SizedBox(width: 10),
//           const Text(
//             'حركات الأقفاص',
//             style: TextStyle(
//               color: Colors.white,
//               fontWeight: FontWeight.w700,
//               fontSize: 18,
//               letterSpacing: 0.3,
//             ),
//           ),
//         ],
//       ),
//       actions: [
//         _AppBarAction(
//           icon: Icons.refresh_rounded,
//           onTap: () => di.sl<TransactionsCubit>().loadRecent(),
//           tooltip: 'تحديث',
//         ),
//         _AppBarAction(
//           icon: Icons.filter_list_rounded,
//           onTap: () {},
//           tooltip: 'تصفية',
//         ),
//         const SizedBox(width: 4),
//       ],
//     );
//   }

//   // ─── Entry Panel ──────────────────────────────────────────────────────────
//   Widget _buildEntryPanel() {
//     return AnimatedContainer(
//       duration: const Duration(milliseconds: 300),
//       curve: Curves.easeInOut,
//       margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(16),
//         boxShadow: [
//           BoxShadow(
//             color: AppColors.primary.withOpacity(0.08),
//             blurRadius: 20,
//             offset: const Offset(0, 4),
//           ),
//         ],
//       ),
//       child: Column(
//         children: [
//           // Panel Header
//           InkWell(
//             onTap: () => setState(() => _isPanelExpanded = !_isPanelExpanded),
//             borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
//             child: Padding(
//               padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
//               child: Row(
//                 children: [
//                   Container(
//                     width: 4,
//                     height: 20,
//                     decoration: BoxDecoration(
//                       color: AppColors.primary,
//                       borderRadius: BorderRadius.circular(2),
//                     ),
//                   ),
//                   const SizedBox(width: 10),
//                   const Text(
//                     'إدخال حركة جديدة',
//                     style: TextStyle(
//                       fontWeight: FontWeight.w700,
//                       fontSize: 15,
//                       color: Color(0xff1A1F36),
//                     ),
//                   ),
//                   const Spacer(),
//                   AnimatedRotation(
//                     turns: _isPanelExpanded ? 0.5 : 0,
//                     duration: const Duration(milliseconds: 300),
//                     child: const Icon(
//                       Icons.keyboard_arrow_down_rounded,
//                       color: AppColors.primary,
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//           ),

//           // Panel Body
//           AnimatedCrossFade(
//             firstChild: _buildFormBody(),
//             secondChild: const SizedBox.shrink(),
//             crossFadeState: _isPanelExpanded
//                 ? CrossFadeState.showFirst
//                 : CrossFadeState.showSecond,
//             duration: const Duration(milliseconds: 300),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildFormBody() {
//     return Padding(
//       padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
//       child: Form(
//         key: _formKey,
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             const Divider(height: 1),
//             const SizedBox(height: 14),

//             // Customer Dropdown
//             _buildFieldLabel('العميل', Icons.person_outline_rounded),
//             const SizedBox(height: 6),
//             BlocBuilder<TransactionsCubit, TransactionsState>(
//               builder: (context, state) {
//                 List<Customer> currentCustomers = [];
//                 if (state is TransactionsLoaded) {
//                   currentCustomers = state.customers;
//                 }
//                 return _buildDropdown<int>(
//                   hint: 'اختر العميل...',
//                   value: selectedCustomerId,
//                   items: currentCustomers
//                       .map((c) => DropdownMenuItem(
//                             value: c.id,
//                             child: Row(
//                               children: [
//                                 CircleAvatar(
//                                   radius: 14,
//                                   backgroundColor: AppColors.primary.withOpacity(0.1),
//                                   child: Text(
//                                     c.name.isNotEmpty ? c.name[0] : '?',
//                                     style: const TextStyle(
//                                       fontSize: 12,
//                                       fontWeight: FontWeight.bold,
//                                       color: AppColors.primary,
//                                     ),
//                                   ),
//                                 ),
//                                 const SizedBox(width: 10),
//                                 Text(c.name),
//                               ],
//                             ),
//                           ))
//                       .toList(),
//                   onChanged: (v) => setState(() => selectedCustomerId = v),
//                   validator: (v) => v == null ? 'يرجى اختيار العميل' : null,
//                 );
//               },
//             ),

//             const SizedBox(height: 14),

//             // Type + Quantity Row
//             Row(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Expanded(
//                   flex: 3,
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       _buildFieldLabel('نوع الحركة', Icons.category_outlined),
//                       const SizedBox(height: 6),
//                       _buildTypeSelector(),
//                     ],
//                   ),
//                 ),
//                 const SizedBox(width: 12),
//                 Expanded(
//                   flex: 2,
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       _buildFieldLabel('الكمية', Icons.inventory_2_outlined),
//                       const SizedBox(height: 6),
//                       _buildQtyField(),
//                     ],
//                   ),
//                 ),
//               ],
//             ),

//             const SizedBox(height: 16),

//             // Save Button
//             BlocBuilder<TransactionsCubit, TransactionsState>(
//               builder: (context, state) {
//                 final isLoading = state is TransactionsLoading;
//                 return SizedBox(
//                   width: double.infinity,
//                   height: 48,
//                   child: ElevatedButton.icon(
//                     onPressed: isLoading ? null : () => _onSave(context),
//                     icon: isLoading
//                         ? const SizedBox(
//                             width: 18,
//                             height: 18,
//                             child: CircularProgressIndicator(
//                               strokeWidth: 2,
//                               color: Colors.white,
//                             ),
//                           )
//                         : const Icon(Icons.save_rounded, size: 20),
//                     label: Text(
//                       isLoading ? 'جارٍ الحفظ...' : 'حفظ الحركة',
//                       style: const TextStyle(
//                         fontWeight: FontWeight.w700,
//                         fontSize: 15,
//                       ),
//                     ),
//                     style: ElevatedButton.styleFrom(
//                       backgroundColor: AppColors.primary,
//                       foregroundColor: Colors.white,
//                       disabledBackgroundColor: AppColors.primary.withOpacity(0.5),
//                       shape: RoundedRectangleBorder(
//                         borderRadius: BorderRadius.circular(12),
//                       ),
//                       elevation: 0,
//                     ),
//                   ),
//                 );
//               },
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   Widget _buildTypeSelector() {
//     return Wrap(
//       spacing: 8,
//       runSpacing: 8,
//       children: _typeConfig.entries.map((e) {
//         final isSelected = selectedType == e.key;
//         final cfg = e.value;
//         return GestureDetector(
//           onTap: () => setState(() => selectedType = e.key),
//           child: AnimatedContainer(
//             duration: const Duration(milliseconds: 200),
//             padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
//             decoration: BoxDecoration(
//               color: isSelected ? cfg.color : cfg.color.withOpacity(0.08),
//               borderRadius: BorderRadius.circular(10),
//               border: Border.all(
//                 color: isSelected ? cfg.color : cfg.color.withOpacity(0.2),
//                 width: isSelected ? 1.5 : 1,
//               ),
//             ),
//             child: Row(
//               mainAxisSize: MainAxisSize.min,
//               children: [
//                 Icon(
//                   cfg.icon,
//                   size: 16,
//                   color: isSelected ? Colors.white : cfg.color,
//                 ),
//                 const SizedBox(width: 5),
//                 Text(
//                   cfg.label,
//                   style: TextStyle(
//                     color: isSelected ? Colors.white : cfg.color,
//                     fontWeight: FontWeight.w600,
//                     fontSize: 13,
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         );
//       }).toList(),
//     );
//   }

//   Widget _buildQtyField() {
//     return TextFormField(
//       controller: _qtyController,
//       keyboardType: TextInputType.number,
//       inputFormatters: [FilteringTextInputFormatter.digitsOnly],
//       textAlign: TextAlign.center,
//       style: const TextStyle(
//         fontWeight: FontWeight.w700,
//         fontSize: 18,
//         color: Color(0xff1A1F36),
//       ),
//       decoration: InputDecoration(
//         contentPadding: const EdgeInsets.symmetric(vertical: 12),
//         filled: true,
//         fillColor: const Color(0xffF8FAFF),
//         border: OutlineInputBorder(
//           borderRadius: BorderRadius.circular(12),
//           borderSide: const BorderSide(color: Color(0xffE2E8F0)),
//         ),
//         enabledBorder: OutlineInputBorder(
//           borderRadius: BorderRadius.circular(12),
//           borderSide: const BorderSide(color: Color(0xffE2E8F0)),
//         ),
//         focusedBorder: OutlineInputBorder(
//           borderRadius: BorderRadius.circular(12),
//           borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
//         ),
//         prefixIcon: IconButton(
//           icon: const Icon(Icons.remove, size: 18),
//           onPressed: () {
//             final val = int.tryParse(_qtyController.text) ?? 1;
//             if (val > 1) _qtyController.text = '${val - 1}';
//           },
//           color: AppColors.primary,
//         ),
//         suffixIcon: IconButton(
//           icon: const Icon(Icons.add, size: 18),
//           onPressed: () {
//             final val = int.tryParse(_qtyController.text) ?? 0;
//             _qtyController.text = '${val + 1}';
//           },
//           color: AppColors.primary,
//         ),
//       ),
//       validator: (v) {
//         final n = int.tryParse(v ?? '');
//         if (n == null || n <= 0) return 'كمية غير صالحة';
//         return null;
//       },
//     );
//   }

//   // ─── Table Section ────────────────────────────────────────────────────────
//   Widget _buildTableSection() {
//     return Expanded(
//       child: Container(
//         margin: const EdgeInsets.all(16),
//         decoration: BoxDecoration(
//           color: Colors.white,
//           borderRadius: BorderRadius.circular(16),
//           boxShadow: [
//             BoxShadow(
//               color: AppColors.primary.withOpacity(0.06),
//               blurRadius: 20,
//               offset: const Offset(0, 4),
//             ),
//           ],
//         ),
//         child: Column(
//           children: [
//             // Table header
//             Padding(
//               padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
//               child: Row(
//                 children: [
//                   Container(
//                     width: 4,
//                     height: 20,
//                     decoration: BoxDecoration(
//                       color: AppColors.success,
//                       borderRadius: BorderRadius.circular(2),
//                     ),
//                   ),
//                   const SizedBox(width: 10),
//                   const Text(
//                     'آخر الحركات',
//                     style: TextStyle(
//                       fontWeight: FontWeight.w700,
//                       fontSize: 15,
//                       color: Color(0xff1A1F36),
//                     ),
//                   ),
//                   const Spacer(),
//                   BlocBuilder<TransactionsCubit, TransactionsState>(
//                     builder: (_, state) {
//                       if (state is TransactionsLoaded) {
//                         return Container(
//                           padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
//                           decoration: BoxDecoration(
//                             color: AppColors.primary.withOpacity(0.08),
//                             borderRadius: BorderRadius.circular(20),
//                           ),
//                           child: Text(
//                             '${state.transactions.length} حركة',
//                             style: const TextStyle(
//                               color: AppColors.primary,
//                               fontWeight: FontWeight.w600,
//                               fontSize: 12,
//                             ),
//                           ),
//                         );
//                       }
//                       return const SizedBox();
//                     },
//                   ),
//                 ],
//               ),
//             ),
//             const Divider(height: 1),

//             // Table content
//             Expanded(
//               child: BlocBuilder<TransactionsCubit, TransactionsState>(
//                 builder: (context, state) {
//                   if (state is TransactionsLoading) {
//                     return const Center(
//                       child: CircularProgressIndicator(color: AppColors.primary),
//                     );
//                   }

//                   if (state is TransactionsError) {
//                     return _buildErrorState(context, state.message);
//                   }

//                   if (state is TransactionsLoaded) {
//                     final list = state.transactions;
//                     if (list.isEmpty) return _buildEmptyState();
//                     return _buildTable(list);
//                   }

//                   return const SizedBox();
//                 },
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   Widget _buildTable(List<TransactionModel> list) {
//     return SingleChildScrollView(
//       scrollDirection: Axis.vertical,
//       child: SingleChildScrollView(
//         scrollDirection: Axis.horizontal,
//         child: DataTable(
//           headingRowColor: WidgetStateProperty.all(const Color(0xffF8FAFF)),
//           headingTextStyle: const TextStyle(
//             fontWeight: FontWeight.w700,
//             fontSize: 12,
//             color: Color(0xff64748B),
//           ),
//           dataTextStyle: const TextStyle(
//             fontSize: 13,
//             color: Color(0xff1A1F36),
//           ),
//           columnSpacing: 24,
//           horizontalMargin: 16,
//           dividerThickness: 0.5,
//           columns: const [
//             DataColumn(label: Text('رقم الحركة')),
//             DataColumn(label: Text('العميل')),
//             DataColumn(label: Text('النوع')),
//             DataColumn(label: Text('الكمية'), numeric: true),
//             DataColumn(label: Text('الرصيد السابق'), numeric: true),
//             DataColumn(label: Text('الرصيد الجديد'), numeric: true),
//             DataColumn(label: Text('التاريخ')),
//           ],
//           rows: list.asMap().entries.map((entry) {
//             final idx = entry.key;
//             final t = entry.value;
//             final isEven = idx.isEven;
//             return DataRow(
//               color: WidgetStateProperty.resolveWith<Color?>((states) {
//                 if (states.contains(WidgetState.hovered)) {
//                   return AppColors.primary.withOpacity(0.04);
//                 }
//                 return isEven ? Colors.white : const Color(0xffFAFCFF);
//               }),
//               cells: [
//                 DataCell(
//                   Text(
//                     t.transactionNumber,
//                     style: const TextStyle(
//                       fontFamily: 'monospace',
//                       fontSize: 12,
//                       color: Color(0xff64748B),
//                     ),
//                   ),
//                 ),
//                 DataCell(
//                   Row(
//                     mainAxisSize: MainAxisSize.min,
//                     children: [
//                       CircleAvatar(
//                         radius: 14,
//                         backgroundColor: AppColors.primary.withOpacity(0.1),
//                         child: Text(
//                           (t.customerName?.isNotEmpty == true)
//                               ? t.customerName![0]
//                               : '?',
//                           style: const TextStyle(
//                             fontSize: 11,
//                             fontWeight: FontWeight.bold,
//                             color: AppColors.primary,
//                           ),
//                         ),
//                       ),
//                       const SizedBox(width: 8),
//                       Text(t.customerName ?? '—'),
//                     ],
//                   ),
//                 ),
//                 DataCell(_buildTypeChip(t.type)),
//                 DataCell(_buildQtyCell(t.type, t.quantity)),
//                 DataCell(Text('${t.previousBalance}',
//                     style: const TextStyle(color: Color(0xff64748B)))),
//                 DataCell(_buildBalanceChange(t.previousBalance, t.newBalance)),
//                 DataCell(Text(
//                   _formatDate(t.createdAt),
//                   style: const TextStyle(fontSize: 12, color: Color(0xff94A3B8)),
//                 )),
//               ],
//             );
//           }).toList(),
//         ),
//       ),
//     );
//   }

//   Widget _buildQtyCell(String type, int qty) {
//     final cfg = _typeConfig[type];
//     final color = cfg?.color ?? Colors.grey;
//     final prefix = type == 'delivery' ? '+' : '-';
//     return Text(
//       '$prefix$qty',
//       style: TextStyle(
//         fontWeight: FontWeight.w700,
//         color: color,
//         fontSize: 14,
//       ),
//     );
//   }

//   Widget _buildBalanceChange(int prev, int next) {
//     final diff = next - prev;
//     final isPositive = diff >= 0;
//     return Row(
//       mainAxisSize: MainAxisSize.min,
//       children: [
//         Icon(
//           isPositive ? Icons.trending_up_rounded : Icons.trending_down_rounded,
//           size: 14,
//           color: isPositive ? AppColors.success : AppColors.danger,
//         ),
//         const SizedBox(width: 4),
//         Text(
//           '$next',
//           style: TextStyle(
//             fontWeight: FontWeight.w700,
//             color: isPositive ? AppColors.success : AppColors.danger,
//           ),
//         ),
//       ],
//     );
//   }

//   Widget _buildTypeChip(String type) {
//     final cfg = _typeConfig[type];
//     if (cfg == null) return Text(type);
//     return Container(
//       padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
//       decoration: BoxDecoration(
//         color: cfg.color.withOpacity(0.1),
//         borderRadius: BorderRadius.circular(20),
//         border: Border.all(color: cfg.color.withOpacity(0.3)),
//       ),
//       child: Row(
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           Icon(cfg.icon, size: 12, color: cfg.color),
//           const SizedBox(width: 5),
//           Text(
//             cfg.label,
//             style: TextStyle(
//               color: cfg.color,
//               fontSize: 12,
//               fontWeight: FontWeight.w600,
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   // ─── Empty / Error States ─────────────────────────────────────────────────
//   Widget _buildEmptyState() {
//     return Center(
//       child: Column(
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           Container(
//             padding: const EdgeInsets.all(20),
//             decoration: BoxDecoration(
//               color: AppColors.primary.withOpacity(0.06),
//               shape: BoxShape.circle,
//             ),
//             child: const Icon(
//               Icons.inbox_outlined,
//               size: 48,
//               color: AppColors.primary,
//             ),
//           ),
//           const SizedBox(height: 16),
//           const Text(
//             'لا توجد حركات بعد',
//             style: TextStyle(
//               fontWeight: FontWeight.w600,
//               fontSize: 16,
//               color: Color(0xff1A1F36),
//             ),
//           ),
//           const SizedBox(height: 6),
//           const Text(
//             'أضف أول حركة باستخدام النموذج أعلاه',
//             style: TextStyle(fontSize: 13, color: Color(0xff94A3B8)),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildErrorState(BuildContext context, String msg) {
//     return Center(
//       child: Column(
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           Container(
//             padding: const EdgeInsets.all(16),
//             decoration: BoxDecoration(
//               color: AppColors.danger.withOpacity(0.08),
//               shape: BoxShape.circle,
//             ),
//             child: const Icon(Icons.error_outline, size: 40, color: AppColors.danger),
//           ),
//           const SizedBox(height: 12),
//           const Text(
//             'حدث خطأ',
//             style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: AppColors.danger),
//           ),
//           const SizedBox(height: 4),
//           Text(
//             msg,
//             style: const TextStyle(fontSize: 12, color: Color(0xff94A3B8)),
//             textAlign: TextAlign.center,
//           ),
//           const SizedBox(height: 16),
//           ElevatedButton.icon(
//             onPressed: () => context.read<TransactionsCubit>().loadRecent(),
//             icon: const Icon(Icons.refresh_rounded, size: 16),
//             label: const Text('إعادة المحاولة'),
//             style: ElevatedButton.styleFrom(
//               backgroundColor: AppColors.danger,
//               foregroundColor: Colors.white,
//               shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   // ─── Helpers ──────────────────────────────────────────────────────────────
//   Widget _buildFieldLabel(String label, IconData icon) {
//     return Row(
//       children: [
//         Icon(icon, size: 14, color: const Color(0xff64748B)),
//         const SizedBox(width: 5),
//         Text(
//           label,
//           style: const TextStyle(
//             fontSize: 12,
//             fontWeight: FontWeight.w600,
//             color: Color(0xff64748B),
//           ),
//         ),
//       ],
//     );
//   }

//   Widget _buildDropdown<T>({
//     required String hint,
//     required T? value,
//     required List<DropdownMenuItem<T>> items,
//     required ValueChanged<T?> onChanged,
//     String? Function(T?)? validator,
//   }) {
//     return DropdownButtonFormField<T>(
//       value: value,
//       items: items,
//       onChanged: onChanged,
//       validator: validator,
//       decoration: InputDecoration(
//         hintText: hint,
//         hintStyle: const TextStyle(color: Color(0xffA0AEC0), fontSize: 13),
//         filled: true,
//         fillColor: const Color(0xffF8FAFF),
//         contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
//         border: OutlineInputBorder(
//           borderRadius: BorderRadius.circular(12),
//           borderSide: const BorderSide(color: Color(0xffE2E8F0)),
//         ),
//         enabledBorder: OutlineInputBorder(
//           borderRadius: BorderRadius.circular(12),
//           borderSide: const BorderSide(color: Color(0xffE2E8F0)),
//         ),
//         focusedBorder: OutlineInputBorder(
//           borderRadius: BorderRadius.circular(12),
//           borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
//         ),
//         errorBorder: OutlineInputBorder(
//           borderRadius: BorderRadius.circular(12),
//           borderSide: const BorderSide(color: AppColors.danger),
//         ),
//       ),
//       icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.primary),
//       dropdownColor: Colors.white,
//       borderRadius: BorderRadius.circular(12),
//     );
//   }

//   Future<void> _onSave(BuildContext context) async {
//     if (!_formKey.currentState!.validate()) return;
//     if (selectedType == null) {
//       _showSnack(context, 'يرجى اختيار نوع الحركة', isError: true);
//       return;
//     }
//     await context.read<TransactionsCubit>().create({
//       'transaction_number': 'T${DateTime.now().millisecondsSinceEpoch}',
//       'type': selectedType,
//       'customer_id': selectedCustomerId,
//       'quantity': int.tryParse(_qtyController.text) ?? 0,
//       'created_by': 1,
//       'created_at': DateTime.now().toIso8601String(),
//     });

//     if (context.mounted) {
//       context.read<InventoryCubit>().load();
//     }

//     // Reset form
//     setState(() {
//       selectedType = null;
//       selectedCustomerId = null;
//       _qtyController.text = '1';
//     });
//   }

//   void _showSnack(BuildContext context, String msg, {bool isError = false}) {
//     ScaffoldMessenger.of(context).showSnackBar(
//       SnackBar(
//         content: Row(
//           children: [
//             Icon(
//               isError ? Icons.error_outline : Icons.check_circle_outline,
//               color: Colors.white,
//               size: 18,
//             ),
//             const SizedBox(width: 8),
//             Text(msg),
//           ],
//         ),
//         backgroundColor: isError ? AppColors.danger : AppColors.success,
//         behavior: SnackBarBehavior.floating,
//         shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
//         margin: const EdgeInsets.all(16),
//       ),
//     );
//   }

//   String _formatDate(String iso) {
//     try {
//       final dt = DateTime.parse(iso).toLocal();
//       return '${dt.year}/${dt.month.toString().padLeft(2, '0')}/${dt.day.toString().padLeft(2, '0')}';
//     } catch (_) {
//       return iso;
//     }
//   }
// }

// // ─── AppBar Action Button ────────────────────────────────────────────────────
// class _AppBarAction extends StatelessWidget {
//   final IconData icon;
//   final VoidCallback onTap;
//   final String tooltip;

//   const _AppBarAction({
//     required this.icon,
//     required this.onTap,
//     required this.tooltip,
//   });

//   @override
//   Widget build(BuildContext context) {
//     return Tooltip(
//       message: tooltip,
//       child: InkWell(
//         onTap: onTap,
//         borderRadius: BorderRadius.circular(8),
//         child: Container(
//           margin: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
//           padding: const EdgeInsets.all(6),
//           decoration: BoxDecoration(
//             color: Colors.white.withOpacity(0.15),
//             borderRadius: BorderRadius.circular(8),
//           ),
//           child: Icon(icon, color: Colors.white, size: 20),
//         ),
//       ),
//     );
//   }
// }
