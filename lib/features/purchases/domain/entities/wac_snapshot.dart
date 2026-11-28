class WacSnapshot {
  final int id;
  final int productId;
  final double wacBefore;
  final double wacAfter;
  final double qtyBefore;
  final double qtyAdded;
  final double costPerUnit;
  final String triggerRef;
  final String triggerType;
  final String recordedAt;

  const WacSnapshot({
    required this.id,
    required this.productId,
    required this.wacBefore,
    required this.wacAfter,
    required this.qtyBefore,
    required this.qtyAdded,
    required this.costPerUnit,
    required this.triggerRef,
    required this.triggerType,
    required this.recordedAt,
  });

  factory WacSnapshot.fromMap(Map<String, dynamic> map) {
    return WacSnapshot(
      id: map['id'] as int,
      productId: map['product_id'] as int,
      wacBefore: (map['wac_before'] as num).toDouble(),
      wacAfter: (map['wac_after'] as num).toDouble(),
      qtyBefore: (map['qty_before'] as num).toDouble(),
      qtyAdded: (map['qty_added'] as num).toDouble(),
      costPerUnit: (map['cost_per_unit'] as num).toDouble(),
      triggerRef: map['trigger_ref'] as String,
      triggerType: map['trigger_type'] as String,
      recordedAt: map['recorded_at'] as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'product_id': productId,
      'wac_before': wacBefore,
      'wac_after': wacAfter,
      'qty_before': qtyBefore,
      'qty_added': qtyAdded,
      'cost_per_unit': costPerUnit,
      'trigger_ref': triggerRef,
      'trigger_type': triggerType,
      'recorded_at': recordedAt,
    };
  }

  WacSnapshot copyWith({
    int? id,
    int? productId,
    double? wacBefore,
    double? wacAfter,
    double? qtyBefore,
    double? qtyAdded,
    double? costPerUnit,
    String? triggerRef,
    String? triggerType,
    String? recordedAt,
  }) {
    return WacSnapshot(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      wacBefore: wacBefore ?? this.wacBefore,
      wacAfter: wacAfter ?? this.wacAfter,
      qtyBefore: qtyBefore ?? this.qtyBefore,
      qtyAdded: qtyAdded ?? this.qtyAdded,
      costPerUnit: costPerUnit ?? this.costPerUnit,
      triggerRef: triggerRef ?? this.triggerRef,
      triggerType: triggerType ?? this.triggerType,
      recordedAt: recordedAt ?? this.recordedAt,
    );
  }
}
