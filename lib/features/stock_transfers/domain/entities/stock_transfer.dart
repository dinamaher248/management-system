class StockTransfer {
  final int id;
  final String transferRef;
  final int sourceHubId;
  final String sourceHubName;
  final int destHubId;
  final String destHubName;
  final int productId;
  final String productName;
  final String productUnit;
  final double quantity;
  final double wacAtTransfer;
  final double valueTransferred;
  final String transferDate;
  final String status;
  final String? notes;
  final int? createdBy;
  final String createdAt;

  const StockTransfer({
    required this.id,
    required this.transferRef,
    required this.sourceHubId,
    required this.sourceHubName,
    required this.destHubId,
    required this.destHubName,
    required this.productId,
    required this.productName,
    required this.productUnit,
    required this.quantity,
    required this.wacAtTransfer,
    required this.valueTransferred,
    required this.transferDate,
    required this.status,
    this.notes,
    this.createdBy,
    required this.createdAt,
  });

  factory StockTransfer.fromMap(Map<String, dynamic> map) {
    return StockTransfer(
      id: map['id'] as int,
      transferRef: map['transfer_ref'] as String,
      sourceHubId: map['source_hub_id'] as int,
      sourceHubName: map['source_hub_name'] as String,
      destHubId: map['dest_hub_id'] as int,
      destHubName: map['dest_hub_name'] as String,
      productId: map['product_id'] as int,
      productName: map['product_name'] as String,
      productUnit: map['product_unit'] as String,
      quantity: (map['quantity'] as num).toDouble(),
      wacAtTransfer: (map['wac_at_transfer'] as num).toDouble(),
      valueTransferred: (map['value_transferred'] as num).toDouble(),
      transferDate: map['transfer_date'] as String,
      status: map['status'] as String,
      notes: map['notes'] as String?,
      createdBy: map['created_by'] as int?,
      createdAt: map['created_at'] as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'transfer_ref': transferRef,
      'source_hub_id': sourceHubId,
      'source_hub_name': sourceHubName,
      'dest_hub_id': destHubId,
      'dest_hub_name': destHubName,
      'product_id': productId,
      'product_name': productName,
      'product_unit': productUnit,
      'quantity': quantity,
      'wac_at_transfer': wacAtTransfer,
      'value_transferred': valueTransferred,
      'transfer_date': transferDate,
      'status': status,
      'notes': notes,
      'created_by': createdBy,
      'created_at': createdAt,
    };
  }

  StockTransfer copyWith({
    int? id,
    String? transferRef,
    int? sourceHubId,
    String? sourceHubName,
    int? destHubId,
    String? destHubName,
    int? productId,
    String? productName,
    String? productUnit,
    double? quantity,
    double? wacAtTransfer,
    double? valueTransferred,
    String? transferDate,
    String? status,
    String? notes,
    int? createdBy,
    String? createdAt,
  }) {
    return StockTransfer(
      id: id ?? this.id,
      transferRef: transferRef ?? this.transferRef,
      sourceHubId: sourceHubId ?? this.sourceHubId,
      sourceHubName: sourceHubName ?? this.sourceHubName,
      destHubId: destHubId ?? this.destHubId,
      destHubName: destHubName ?? this.destHubName,
      productId: productId ?? this.productId,
      productName: productName ?? this.productName,
      productUnit: productUnit ?? this.productUnit,
      quantity: quantity ?? this.quantity,
      wacAtTransfer: wacAtTransfer ?? this.wacAtTransfer,
      valueTransferred: valueTransferred ?? this.valueTransferred,
      transferDate: transferDate ?? this.transferDate,
      status: status ?? this.status,
      notes: notes ?? this.notes,
      createdBy: createdBy ?? this.createdBy,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
