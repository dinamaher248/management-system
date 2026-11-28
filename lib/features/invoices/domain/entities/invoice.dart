class Invoice {
  final int id;
  final String invoiceNumber;
  final int? customerId;
  final String customerName;
  final String date;
  final String transactionType;
  final int quantity;
  final double unitPrice;
  final int cratesDelivered;
  final int previousBalance;
  final int currentBalance;
  final String? pdfPath;
  final String createdAt;
  final double amount;
  final double discount;
  final double paidAmount;
  final double remainingAmount;
  final String status; // 'paid', 'unpaid', 'partial'
  final String? notes;

  Invoice({
    required this.id,
    required this.invoiceNumber,
    this.customerId,
    required this.customerName,
    required this.date,
    required this.transactionType,
    required this.quantity,
    this.unitPrice = 0.0,
    this.cratesDelivered = 0,
    required this.previousBalance,
    required this.currentBalance,
    this.pdfPath,
    required this.createdAt,
    required this.amount,
    required this.discount,
    required this.paidAmount,
    required this.remainingAmount,
    required this.status,
    this.notes,
  });

  factory Invoice.fromMap(Map<String, dynamic> map) {
    return Invoice(
      id: map['id'] as int,
      invoiceNumber: map['invoice_number'] as String,
      customerId: map['customer_id'] as int?,
      // استخدام c_name من الـ JOIN أو customer_name المخزون
      customerName: (map['c_name'] as String?)?.isNotEmpty == true
          ? map['c_name'] as String
          : (map['customer_name'] as String? ?? ''),
      date: map['date'] as String,
      transactionType: map['transaction_type'] as String,
      quantity: map['quantity'] as int? ?? 0,
      unitPrice: (map['unit_price'] as num?)?.toDouble() ?? 0.0,
      cratesDelivered: map['crates_delivered'] as int? ?? 0,
      previousBalance: map['previous_balance'] as int? ?? 0,
      currentBalance: map['current_balance'] as int? ?? 0,
      pdfPath: map['pdf_path'] as String?,
      createdAt: map['created_at'] as String,
      amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
      discount: (map['discount'] as num?)?.toDouble() ?? 0.0,
      paidAmount: (map['paid_amount'] as num?)?.toDouble() ?? 0.0,
      remainingAmount: (map['remaining_amount'] as num?)?.toDouble() ?? 0.0,
      status: map['status'] as String? ?? 'unpaid',
      notes: map['notes'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'invoice_number': invoiceNumber,
      'customer_id': customerId,
      'customer_name': customerName,
      'date': date,
      'transaction_type': transactionType,
      'quantity': quantity,
      'unit_price': unitPrice,
      'crates_delivered': cratesDelivered,
      'previous_balance': previousBalance,
      'current_balance': currentBalance,
      'pdf_path': pdfPath,
      'created_at': createdAt,
      'amount': amount,
      'discount': discount,
      'paid_amount': paidAmount,
      'remaining_amount': remainingAmount,
      'status': status,
      'notes': notes,
    };
  }

  Invoice copyWith({
    int? id,
    String? invoiceNumber,
    int? customerId,
    String? customerName,
    String? date,
    String? transactionType,
    int? quantity,
    double? unitPrice,
    int? cratesDelivered,
    int? previousBalance,
    int? currentBalance,
    String? pdfPath,
    String? createdAt,
    double? amount,
    double? discount,
    double? paidAmount,
    double? remainingAmount,
    String? status,
    String? notes,
  }) {
    return Invoice(
      id: id ?? this.id,
      invoiceNumber: invoiceNumber ?? this.invoiceNumber,
      customerId: customerId ?? this.customerId,
      customerName: customerName ?? this.customerName,
      date: date ?? this.date,
      transactionType: transactionType ?? this.transactionType,
      quantity: quantity ?? this.quantity,
      unitPrice: unitPrice ?? this.unitPrice,
      cratesDelivered: cratesDelivered ?? this.cratesDelivered,
      previousBalance: previousBalance ?? this.previousBalance,
      currentBalance: currentBalance ?? this.currentBalance,
      pdfPath: pdfPath ?? this.pdfPath,
      createdAt: createdAt ?? this.createdAt,
      amount: amount ?? this.amount,
      discount: discount ?? this.discount,
      paidAmount: paidAmount ?? this.paidAmount,
      remainingAmount: remainingAmount ?? this.remainingAmount,
      status: status ?? this.status,
      notes: notes ?? this.notes,
    );
  }
}
