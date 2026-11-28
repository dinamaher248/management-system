class PurchaseDocument {
  final int id;
  final String documentNumber;
  final int? supplierId;
  final String? supplierName;
  final int hubId;
  final String hubName;
  final String purchaseDate;
  final String status;
  final double totalAmount;
  final double transportCost;
  final double paidAmount;
  final String? notes;
  final int? createdBy;
  final String createdAt;

  const PurchaseDocument({
    required this.id,
    required this.documentNumber,
    this.supplierId,
    this.supplierName,
    required this.hubId,
    required this.hubName,
    required this.purchaseDate,
    required this.status,
    required this.totalAmount,
    required this.transportCost,
    required this.paidAmount,
    this.notes,
    this.createdBy,
    required this.createdAt,
  });

  double get remainingAmount => totalAmount - paidAmount;

  factory PurchaseDocument.fromMap(Map<String, dynamic> map) {
    return PurchaseDocument(
      id: map['id'] as int,
      documentNumber: map['document_number'] as String,
      supplierId: map['supplier_id'] as int?,
      supplierName: map['supplier_name'] as String?,
      hubId: map['hub_id'] as int,
      hubName: map['hub_name'] as String,
      purchaseDate: map['purchase_date'] as String,
      status: map['status'] as String,
      totalAmount: (map['total_amount'] as num).toDouble(),
      transportCost: (map['transport_cost'] as num).toDouble(),
      paidAmount: (map['paid_amount'] as num).toDouble(),
      notes: map['notes'] as String?,
      createdBy: map['created_by'] as int?,
      createdAt: map['created_at'] as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'document_number': documentNumber,
      'supplier_id': supplierId,
      'supplier_name': supplierName,
      'hub_id': hubId,
      'hub_name': hubName,
      'purchase_date': purchaseDate,
      'status': status,
      'total_amount': totalAmount,
      'transport_cost': transportCost,
      'paid_amount': paidAmount,
      'notes': notes,
      'created_by': createdBy,
      'created_at': createdAt,
    };
  }

  PurchaseDocument copyWith({
    int? id,
    String? documentNumber,
    int? supplierId,
    String? supplierName,
    int? hubId,
    String? hubName,
    String? purchaseDate,
    String? status,
    double? totalAmount,
    double? transportCost,
    double? paidAmount,
    String? notes,
    int? createdBy,
    String? createdAt,
  }) {
    return PurchaseDocument(
      id: id ?? this.id,
      documentNumber: documentNumber ?? this.documentNumber,
      supplierId: supplierId ?? this.supplierId,
      supplierName: supplierName ?? this.supplierName,
      hubId: hubId ?? this.hubId,
      hubName: hubName ?? this.hubName,
      purchaseDate: purchaseDate ?? this.purchaseDate,
      status: status ?? this.status,
      totalAmount: totalAmount ?? this.totalAmount,
      transportCost: transportCost ?? this.transportCost,
      paidAmount: paidAmount ?? this.paidAmount,
      notes: notes ?? this.notes,
      createdBy: createdBy ?? this.createdBy,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
