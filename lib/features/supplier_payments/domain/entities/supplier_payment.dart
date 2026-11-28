class SupplierPayment {
  final int id;
  final String paymentRef;
  final int supplierId;
  final String? supplierName;
  final int? purchaseId;
  final String? purchaseNumber;
  final double amount;
  final String paymentDate;
  final String method;
  final String? notes;
  final int? createdBy;
  final String createdAt;

  const SupplierPayment({
    required this.id,
    required this.paymentRef,
    required this.supplierId,
    this.supplierName,
    this.purchaseId,
    this.purchaseNumber,
    required this.amount,
    required this.paymentDate,
    required this.method,
    this.notes,
    this.createdBy,
    required this.createdAt,
  });

  factory SupplierPayment.fromMap(Map<String, dynamic> map) {
    return SupplierPayment(
      id: map['id'] as int,
      paymentRef: map['payment_ref'] as String,
      supplierId: map['supplier_id'] as int,
      supplierName: map['supplier_name'] as String?,
      purchaseId: map['purchase_id'] as int?,
      purchaseNumber: map['purchase_number'] as String?,
      amount: (map['amount'] as num).toDouble(),
      paymentDate: map['payment_date'] as String,
      method: map['method'] as String,
      notes: map['notes'] as String?,
      createdBy: map['created_by'] as int?,
      createdAt: map['created_at'] as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'payment_ref': paymentRef,
      'supplier_id': supplierId,
      'supplier_name': supplierName,
      'purchase_id': purchaseId,
      'purchase_number': purchaseNumber,
      'amount': amount,
      'payment_date': paymentDate,
      'method': method,
      'notes': notes,
      'created_by': createdBy,
      'created_at': createdAt,
    };
  }

  SupplierPayment copyWith({
    int? id,
    String? paymentRef,
    int? supplierId,
    String? supplierName,
    int? purchaseId,
    String? purchaseNumber,
    double? amount,
    String? paymentDate,
    String? method,
    String? notes,
    int? createdBy,
    String? createdAt,
  }) {
    return SupplierPayment(
      id: id ?? this.id,
      paymentRef: paymentRef ?? this.paymentRef,
      supplierId: supplierId ?? this.supplierId,
      supplierName: supplierName ?? this.supplierName,
      purchaseId: purchaseId ?? this.purchaseId,
      purchaseNumber: purchaseNumber ?? this.purchaseNumber,
      amount: amount ?? this.amount,
      paymentDate: paymentDate ?? this.paymentDate,
      method: method ?? this.method,
      notes: notes ?? this.notes,
      createdBy: createdBy ?? this.createdBy,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
