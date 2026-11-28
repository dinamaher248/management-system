class Product {
  final int id;
  final String name;
  final String unit;
  final String? description;
  final double minStockAlert;
  final bool isActive;
  final String createdAt;

  const Product({
    required this.id,
    required this.name,
    required this.unit,
    this.description,
    this.minStockAlert = 0.0,
    required this.isActive,
    required this.createdAt,
  });

  factory Product.fromMap(Map<String, dynamic> map) {
    return Product(
      id: map['id'] as int,
      name: map['name'] as String,
      unit: map['unit'] as String,
      description: map['description'] as String?,
      minStockAlert: (map['min_stock_alert'] as num?)?.toDouble() ?? 0.0,
      isActive: (map['is_active'] as int) == 1,
      createdAt: map['created_at'] as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'unit': unit,
      'description': description,
      'min_stock_alert': minStockAlert,
      'is_active': isActive ? 1 : 0,
      'created_at': createdAt,
    };
  }

  Product copyWith({
    int? id,
    String? name,
    String? unit,
    String? description,
    double? minStockAlert,
    bool? isActive,
    String? createdAt,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      unit: unit ?? this.unit,
      description: description ?? this.description,
      minStockAlert: minStockAlert ?? this.minStockAlert,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Product && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
