import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/entities/customer.dart';
import '../../cubit/customers_cubit.dart';

class CustomerActionsDialog extends StatelessWidget {
  final Customer customer;
  final BuildContext parentContext;

  const CustomerActionsDialog({
    super.key,
    required this.customer,
    required this.parentContext,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('تأكيد العملية'),
      content: Text(
        'هل أنت متأكد من حذف العميل "${customer.name}"؟\n'
        'سيتم حذف جميع بياناته.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('إلغاء'),
        ),
        TextButton(
          onPressed: () {
            Navigator.pop(context);
            Future.delayed(Duration.zero, () {
              _showPermanentDeleteDialog(parentContext, customer);
            });
          },
          child: const Text('حذف نهائي', style: TextStyle(color: Colors.red)),
        ),
      ],
    );
  }
}

Future<void> _showPermanentDeleteDialog(
  BuildContext context,
  Customer customer,
) async {
  final confirm = await showDialog<bool>(
    context: context,
    builder: (_) => AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: Colors.red),
          SizedBox(width: 8),
          Text('حذف نهائي'),
        ],
      ),
      content: const Text(
        'سيتم حذف العميل وجميع الفواتير والمدفوعات والحركات المرتبطة به نهائياً.\n\n'
        'لا يمكن التراجع عن هذه العملية.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('إلغاء'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: Colors.red),
          onPressed: () => Navigator.pop(context, true),
          child: const Text('متابعة'),
        ),
      ],
    ),
  );

  if (confirm != true || !context.mounted) return;

  await _showFinalDeleteConfirmation(context, customer);
}

Future<void> _showFinalDeleteConfirmation(
  BuildContext context,
  Customer customer,
) async {
  final controller = TextEditingController();
  final cubit = context.read<CustomersCubit>();
  await showDialog(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (innerContext, setState) {
          final isValid = controller.text.trim() == customer.name.trim();

          return AlertDialog(
            title: const Text('تأكيد الحذف النهائي'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'اكتب اسم العميل التالي للتأكيد:',
                  style: TextStyle(color: Colors.grey.shade700),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    customer.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.red,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: controller,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    hintText: 'اكتب الاسم هنا',
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('إلغاء'),
              ),
              FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: Colors.red),
                onPressed: isValid
                    ? () async {
                        Navigator.pop(dialogContext);

                        await cubit.permanentDeleteCustomer(customer.id);

                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              backgroundColor: Colors.red,
                              content: Text('تم حذف ${customer.name} نهائياً'),
                            ),
                          );
                        }
                      }
                    : null,
                icon: const Icon(Icons.delete_forever),
                label: const Text('حذف نهائي'),
              ),
            ],
          );
        },
      );
    },
  );
}
