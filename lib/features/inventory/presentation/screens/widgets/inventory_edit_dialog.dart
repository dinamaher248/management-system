import 'package:flutter/material.dart';
import '../../../../../core/utils/app_colors.dart';

class InventoryEditDialog extends StatefulWidget {
  final int currentDamaged;
  final int currentLost;
  const InventoryEditDialog({
    super.key,
    required this.currentDamaged,
    required this.currentLost,
  });

  @override
  State<InventoryEditDialog> createState() => _InventoryEditDialogState();
}

class _InventoryEditDialogState extends State<InventoryEditDialog> {
  late TextEditingController _damagedCtrl;
  late TextEditingController _lostCtrl;

  @override
  void initState() {
    super.initState();
    _damagedCtrl = TextEditingController(
      text: widget.currentDamaged.toString(),
    );
    _lostCtrl = TextEditingController(text: widget.currentLost.toString());
  }

  @override
  void dispose() {
    _damagedCtrl.dispose();
    _lostCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.edit, color: AppColors.primary),
            SizedBox(width: 8),
            Text('تعديل الخسائر'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _damagedCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'أقفاص تالفة',
                prefixIcon: const Icon(Icons.broken_image_rounded),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _lostCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'أقفاص مفقودة',
                prefixIcon: const Icon(Icons.search_off_rounded),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () {
              final damaged =
                  int.tryParse(_damagedCtrl.text) ?? widget.currentDamaged;
              final lost = int.tryParse(_lostCtrl.text) ?? widget.currentLost;
              Navigator.pop(context, {'damaged': damaged, 'lost': lost});
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }
}
