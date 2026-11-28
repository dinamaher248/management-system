import 'package:flutter/material.dart';

/// واجهة إضافة وجبة جديدة للعميل
/// الحقول:
/// - كمية الطماطم: عدد الأقفاص (كيلو أو وحدة)
/// - سعر الوحدة: سعر الكيلو أو سعر القفص
/// - عدد الأقفاص الخارجة: عدد الأقفاص الفارغة التي ذهبت مع الشحنة
/// - الخصم: إن وجد
/// - الأقفاص المرتجعة: أقفاص رجعت في نفس الوقت
class AddMealWidget extends StatelessWidget {
  final TextEditingController tomatoQuantityController;
  final TextEditingController unitPriceController;
  final TextEditingController cratesDeliveredController;
  final TextEditingController discountController;
  final TextEditingController cratesReturnedController;
  final Function({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    int maxLines,
    bool required,
  })
  buildTextField;

  const AddMealWidget({
    super.key,
    required this.tomatoQuantityController,
    required this.unitPriceController,
    required this.cratesDeliveredController,
    required this.discountController,
    required this.cratesReturnedController,
    required this.buildTextField,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── الصف الأول: كمية الطماطم + سعر الوحدة ─────────────
        Row(
          children: [
            Expanded(
              child: buildTextField(
                controller: tomatoQuantityController,
                label: 'كمية الطماطم (كجم أو قفص)',
                icon: Icons.eco,
                required: true,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: buildTextField(
                controller: unitPriceController,
                label: 'سعر الوحدة (الكيلو/القفص)',
                icon: Icons.attach_money,
                required: true,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // ── الصف الثاني: الأقفاص الخارجة + الخصم ──────────────
        Row(
          children: [
            Expanded(
              child: buildTextField(
                controller: cratesDeliveredController,
                label: 'عدد الأقفاص الخارجة للعميل',
                icon: Icons.inventory_2,
                required: true,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: buildTextField(
                controller: discountController,
                label: 'الخصم (إن وجد)',
                icon: Icons.discount,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // ── الصف الثالث: الأقفاص المرتجعة ──────────────────────
        Row(
          children: [
            Expanded(
              child: buildTextField(
                controller: cratesReturnedController,
                label: 'الأقفاص المرتجعة (إن وجدت)',
                icon: Icons.assignment_return,
              ),
            ),
            const Expanded(child: SizedBox()),
          ],
        ),
        const SizedBox(height: 16),

        // ── ملاحظة توضيحية ──────────────────────────────────────
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xffE3F2FD),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xff1565C0).withValues(alpha: 0.3)),
          ),
          child: const Row(
            children: [
              Icon(Icons.info_outline, color: Color(0xff1565C0), size: 18),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'الإجمالي = الكمية × السعر - الخصم\n'
                  'سيتم تحديث حساب العميل والمخزون تلقائياً',
                  style: TextStyle(fontSize: 12, color: Color(0xff1565C0)),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
