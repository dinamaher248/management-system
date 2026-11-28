/// كيان المصروف — يمثل عملية صرف مالي واحدة
class Expense {
  final int id;
  final double amount; // المبلغ المصروف
  final String description; // وصف المصروف
  final String date; // تاريخ الصرف (YYYY-MM-DD)
  final String? category; // التصنيف (وقود، إيجار، صيانة...)
  final String createdAt; // وقت الإنشاء الكامل
  final int? relatedBillInvoiceId;
  const Expense({
    required this.id,
    required this.amount,
    required this.description,
    required this.date,
    this.category,
    required this.createdAt,
    this.relatedBillInvoiceId,
  });

  /// التصنيفات المتاحة
  static const List<String> categories = [
    'وقود',
    'إيجار',
    'صيانة',
    'رواتب',
    'مستلزمات',
    'مواصلات',
    'أخرى',
  ];
}
