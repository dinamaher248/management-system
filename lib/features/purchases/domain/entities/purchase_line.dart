class PurchaseLine {
  final int id;
  final int purchaseId;
  final int productId;
  final String? productName;
  final String? productUnit;
  final double quantity;
  final double unitCost;
  final double transportCostAllocated;
  final double effectiveUnitCost;
  final double wacBefore;
  final double wacAfter;

  const PurchaseLine({
    required this.id,
    required this.purchaseId,
    required this.productId,
    this.productName,
    this.productUnit,
    required this.quantity,
    required this.unitCost,
    required this.transportCostAllocated,
    required this.effectiveUnitCost,
    required this.wacBefore,
    required this.wacAfter,
  });

  double get lineTotal => quantity * effectiveUnitCost;

  factory PurchaseLine.fromMap(Map<String, dynamic> map) {
    return PurchaseLine(
      id: map['id'] as int,
      purchaseId: map['purchase_id'] as int,
      productId: map['product_id'] as int,
      productName: map['product_name'] as String?,
      productUnit: map['product_unit'] as String?,
      quantity: (map['quantity'] as num).toDouble(),
      unitCost: (map['unit_cost'] as num).toDouble(),
      transportCostAllocated:
          (map['transport_cost_allocated'] as num).toDouble(),
      effectiveUnitCost: (map['effective_unit_cost'] as num).toDouble(),
      wacBefore: (map['wac_before'] as num).toDouble(),
      wacAfter: (map['wac_after'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'purchase_id': purchaseId,
      'product_id': productId,
      'product_name': productName,
      'product_unit': productUnit,
      'quantity': quantity,
      'unit_cost': unitCost,
      'transport_cost_allocated': transportCostAllocated,
      'effective_unit_cost': effectiveUnitCost,
      'wac_before': wacBefore,
      'wac_after': wacAfter,
    };
  }

  PurchaseLine copyWith({
    int? id,
    int? purchaseId,
    int? productId,
    String? productName,
    String? productUnit,
    double? quantity,
    double? unitCost,
    double? transportCostAllocated,
    double? effectiveUnitCost,
    double? wacBefore,
    double? wacAfter,
  }) {
    return PurchaseLine(
      id: id ?? this.id,
      purchaseId: purchaseId ?? this.purchaseId,
      productId: productId ?? this.productId,
      productName: productName ?? this.productName,
      productUnit: productUnit ?? this.productUnit,
      quantity: quantity ?? this.quantity,
      unitCost: unitCost ?? this.unitCost,
      transportCostAllocated:
          transportCostAllocated ?? this.transportCostAllocated,
      effectiveUnitCost: effectiveUnitCost ?? this.effectiveUnitCost,
      wacBefore: wacBefore ?? this.wacBefore,
      wacAfter: wacAfter ?? this.wacAfter,
    );
  }
}
