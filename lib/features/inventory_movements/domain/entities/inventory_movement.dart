class InventoryMovement {
  final int id;
  final String movementRef;
  final String movementType;
  final int productId;
  final String? productName;
  final int? sourceHubId;
  final String? sourceHubName;
  final int? destHubId;
  final String? destHubName;
  final double quantity;
  final double wacAtMovement;
  final double valueMoved;
  final int? relatedDocId;
  final String? relatedDocType;
  final String postedDate;
  final int? postedBy;
  final String nodeId;
  final String syncStatus;
  final String createdAt;

  const InventoryMovement({
    required this.id,
    required this.movementRef,
    required this.movementType,
    required this.productId,
    this.productName,
    this.sourceHubId,
    this.sourceHubName,
    this.destHubId,
    this.destHubName,
    required this.quantity,
    required this.wacAtMovement,
    required this.valueMoved,
    this.relatedDocId,
    this.relatedDocType,
    required this.postedDate,
    this.postedBy,
    required this.nodeId,
    required this.syncStatus,
    required this.createdAt,
  });

  String get movementTypeLabel {
    switch (movementType) {
      case 'purchase_in':
        return 'وارد مشتريات';
      case 'sale_out':
        return 'صادر مبيعات';
      case 'transfer_out':
        return 'تحويل صادر';
      case 'transfer_in':
        return 'تحويل وارد';
      case 'adjustment_in':
        return 'تسوية وارد';
      case 'adjustment_out':
        return 'تسوية صادر';
      default:
        return movementType;
    }
  }

  factory InventoryMovement.fromMap(Map<String, dynamic> map) {
    return InventoryMovement(
      id: map['id'] as int,
      movementRef: map['movement_ref'] as String,
      movementType: map['movement_type'] as String,
      productId: map['product_id'] as int,
      productName: map['product_name'] as String?,
      sourceHubId: map['source_hub_id'] as int?,
      sourceHubName: map['source_hub_name'] as String?,
      destHubId: map['dest_hub_id'] as int?,
      destHubName: map['dest_hub_name'] as String?,
      quantity: (map['quantity'] as num).toDouble(),
      wacAtMovement: (map['wac_at_movement'] as num).toDouble(),
      valueMoved: (map['value_moved'] as num).toDouble(),
      relatedDocId: map['related_doc_id'] as int?,
      relatedDocType: map['related_doc_type'] as String?,
      postedDate: map['posted_date'] as String,
      postedBy: map['posted_by'] as int?,
      nodeId: map['node_id'] as String,
      syncStatus: map['sync_status'] as String,
      createdAt: map['created_at'] as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'movement_ref': movementRef,
      'movement_type': movementType,
      'product_id': productId,
      'product_name': productName,
      'source_hub_id': sourceHubId,
      'source_hub_name': sourceHubName,
      'dest_hub_id': destHubId,
      'dest_hub_name': destHubName,
      'quantity': quantity,
      'wac_at_movement': wacAtMovement,
      'value_moved': valueMoved,
      'related_doc_id': relatedDocId,
      'related_doc_type': relatedDocType,
      'posted_date': postedDate,
      'posted_by': postedBy,
      'node_id': nodeId,
      'sync_status': syncStatus,
      'created_at': createdAt,
    };
  }

  InventoryMovement copyWith({
    int? id,
    String? movementRef,
    String? movementType,
    int? productId,
    String? productName,
    int? sourceHubId,
    String? sourceHubName,
    int? destHubId,
    String? destHubName,
    double? quantity,
    double? wacAtMovement,
    double? valueMoved,
    int? relatedDocId,
    String? relatedDocType,
    String? postedDate,
    int? postedBy,
    String? nodeId,
    String? syncStatus,
    String? createdAt,
  }) {
    return InventoryMovement(
      id: id ?? this.id,
      movementRef: movementRef ?? this.movementRef,
      movementType: movementType ?? this.movementType,
      productId: productId ?? this.productId,
      productName: productName ?? this.productName,
      sourceHubId: sourceHubId ?? this.sourceHubId,
      sourceHubName: sourceHubName ?? this.sourceHubName,
      destHubId: destHubId ?? this.destHubId,
      destHubName: destHubName ?? this.destHubName,
      quantity: quantity ?? this.quantity,
      wacAtMovement: wacAtMovement ?? this.wacAtMovement,
      valueMoved: valueMoved ?? this.valueMoved,
      relatedDocId: relatedDocId ?? this.relatedDocId,
      relatedDocType: relatedDocType ?? this.relatedDocType,
      postedDate: postedDate ?? this.postedDate,
      postedBy: postedBy ?? this.postedBy,
      nodeId: nodeId ?? this.nodeId,
      syncStatus: syncStatus ?? this.syncStatus,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
