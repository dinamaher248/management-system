class HubStock {
  final int id;
  final int hubId;
  final int productId;
  final double quantity;
  final String updatedAt;
  final String? hubName;
  final String? productName;
  final String? productUnit;
  final double? currentWac;

  const HubStock({
    required this.id,
    required this.hubId,
    required this.productId,
    required this.quantity,
    required this.updatedAt,
    this.hubName,
    this.productName,
    this.productUnit,
    this.currentWac,
  });

  factory HubStock.fromMap(Map<String, dynamic> map) {
    return HubStock(
      id: map['id'] as int,
      hubId: map['hub_id'] as int,
      productId: map['product_id'] as int,
      quantity: (map['quantity'] as num).toDouble(),
      updatedAt: map['updated_at'] as String,
      hubName: map['hub_name'] as String?,
      productName: map['product_name'] as String?,
      productUnit: map['product_unit'] as String?,
      currentWac: map['current_wac'] != null
          ? (map['current_wac'] as num).toDouble()
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'hub_id': hubId,
      'product_id': productId,
      'quantity': quantity,
      'updated_at': updatedAt,
      'hub_name': hubName,
      'product_name': productName,
      'product_unit': productUnit,
      'current_wac': currentWac,
    };
  }

  HubStock copyWith({
    int? id,
    int? hubId,
    int? productId,
    double? quantity,
    String? updatedAt,
    String? hubName,
    String? productName,
    String? productUnit,
    double? currentWac,
  }) {
    return HubStock(
      id: id ?? this.id,
      hubId: hubId ?? this.hubId,
      productId: productId ?? this.productId,
      quantity: quantity ?? this.quantity,
      updatedAt: updatedAt ?? this.updatedAt,
      hubName: hubName ?? this.hubName,
      productName: productName ?? this.productName,
      productUnit: productUnit ?? this.productUnit,
      currentWac: currentWac ?? this.currentWac,
    );
  }
}
