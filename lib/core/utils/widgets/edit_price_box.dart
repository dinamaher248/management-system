import 'package:flutter/material.dart';

class EditPriceBox {
  static void show(
    BuildContext context,
    String title,
    String currentValue,
    Function(String) onSave,
  ) {
    final controller = TextEditingController(text: currentValue);

    bool isSaving = false;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {

          return Dialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            child: Container(
              width: 400,
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.edit, color: Color(0xff1565C0)),
                      const SizedBox(width: 10),
                      Text(
                        "تعديل $title",
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  TextFormField(
                    controller: controller,
                    enabled: !isSaving,
                    keyboardType: TextInputType
                        .number, // إضافة لوحة أرقام لأنك تعدلين "سعر"
                    decoration: InputDecoration(
                      labelText: title,
                      prefixIcon: const Icon(Icons.edit_note),
                      filled: true,
                      fillColor: const Color(0xffF8FAFC),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      OutlinedButton(
                        onPressed: isSaving
                            ? null
                            : () => Navigator.pop(context),
                        child: const Text("إلغاء"),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton(
                        onPressed: isSaving
                            ? null
                            : () async {
                                // ── تفعيل مؤشر التحميل وتعطيل الأزرار ──
                                setState(() => isSaving = true);

                                // ── انتظار اكتمال الحفظ فعلياً قبل القفل ──
                                // (onSave هنا غالباً async وبتحدّث قاعدة
                                // البيانات + تعمل Cubit.load() لتحديث كل
                                // الشاشات المرتبطة، فلازم ننتظرها بالكامل
                                // قبل ما نقفل الـ dialog)
                                await Future.sync(
                                  () => onSave(controller.text),
                                );

                                if (context.mounted) {
                                  Navigator.pop(context);
                                }
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xff1565C0),
                          foregroundColor: Colors.white,
                        ),
                        child: isSaving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    Colors.white,
                                  ),
                                ),
                              )
                            : const Text("حفظ"),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class AddCratesBox {
  static void show(BuildContext context, Function(int addedCrates) onSave) {
    final controller = TextEditingController(text: "0");

    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Container(
          width: 400,
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: const [
                  Icon(Icons.add_box, color: Color(0xff1565C0)),
                  SizedBox(width: 10),
                  Text(
                    "إضافة صناديق",
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              TextFormField(
                controller: controller,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: "عدد الصناديق المضافة",
                  prefixIcon: const Icon(Icons.inventory_2),
                  filled: true,
                  fillColor: const Color(0xffF8FAFC),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),

              const SizedBox(height: 24),

              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text("إلغاء"),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton(
                    onPressed: () {
                      final added = int.tryParse(controller.text) ?? 0;

                      onSave(added);
                      Navigator.pop(context);
                    },
                    child: const Text("إضافة"),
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
