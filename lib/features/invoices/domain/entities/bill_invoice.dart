/// كيان الفاتورة الاحترافي — يحتوي على جميع بيانات الفاتورة الوارد/الصادر
class BillInvoice {
  final int id;
  final String invoiceNumber;
  final String invoiceType; // 'incoming' وارد | 'outgoing' صادر
  final String customerName;
  final double grossTotal; // إجمالي البضاعة
  final double nowlon; // النولون
  final double heba; // الهبة
  final double commission; // العمولة
  final double workers; // العمال
  final double netTotal; // صافي الفاتورة
  final String invoiceDate;
  final String? itemsSummary; // ملخص البنود كـ JSON text
  final String createdAt;

  const BillInvoice({
    required this.id,
    required this.invoiceNumber,
    required this.invoiceType,
    required this.customerName,
    required this.grossTotal,
    required this.nowlon,
    required this.heba,
    required this.commission,
    required this.workers,
    required this.netTotal,
    required this.invoiceDate,
    this.itemsSummary,
    required this.createdAt,
  });

  factory BillInvoice.fromMap(Map<String, dynamic> map) {
    return BillInvoice(
      id: map['id'] as int,
      invoiceNumber: map['invoice_number'] as String? ?? '',
      invoiceType: map['invoice_type'] as String? ?? 'outgoing',
      customerName: map['customer_name'] as String? ?? '',
      grossTotal: (map['gross_total'] as num?)?.toDouble() ?? 0.0,
      nowlon: (map['nowlon'] as num?)?.toDouble() ?? 0.0,
      heba: (map['heba'] as num?)?.toDouble() ?? 0.0,
      commission: (map['commission'] as num?)?.toDouble() ?? 0.0,
      workers: (map['workers'] as num?)?.toDouble() ?? 0.0,
      netTotal: (map['net_total'] as num?)?.toDouble() ?? 0.0,
      invoiceDate: map['invoice_date'] as String? ?? '',
      itemsSummary: map['items_summary'] as String?,
      createdAt: map['created_at'] as String? ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'invoice_number': invoiceNumber,
      'invoice_type': invoiceType,
      'customer_name': customerName,
      'gross_total': grossTotal,
      'nowlon': nowlon,
      'heba': heba,
      'commission': commission,
      'workers': workers,
      'net_total': netTotal,
      'invoice_date': invoiceDate,
      'items_summary': itemsSummary,
      'created_at': createdAt,
    };
  }

  String get invoiceTypeLabel => invoiceType == 'incoming' ? 'وارد' : 'صادر';
}
