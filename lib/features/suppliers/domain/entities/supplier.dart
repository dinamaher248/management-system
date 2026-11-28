class Supplier {
  final int id;
  final String name;
  final String? phone;
  final String? address;
  final String? notes;
  final double openingBalance;
  final double totalPurchases;
  final double totalPaid;
  final double currentBalance;
  final bool isActive;
  final String createdAt;

  const Supplier({
    required this.id,
    required this.name,
    this.phone,
    this.address,
    this.notes,
    required this.openingBalance,
    this.totalPurchases = 0.0,
    this.totalPaid = 0.0,
    this.currentBalance = 0.0,
    required this.isActive,
    required this.createdAt,
  });

  factory Supplier.fromMap(Map<String, dynamic> map) {
    final opening = (map['opening_balance'] as num?)?.toDouble() ?? 0.0;
    final purchases = (map['total_purchases'] as num?)?.toDouble() ?? 0.0;
    final paid = (map['total_paid'] as num?)?.toDouble() ?? 0.0;
    final balance = opening + purchases - paid;

    return Supplier(
      id: map['id'] as int,
      name: map['name'] as String,
      phone: map['phone'] as String?,
      address: map['address'] as String?,
      notes: map['notes'] as String?,
      openingBalance: opening,
      totalPurchases: purchases,
      totalPaid: paid,
      currentBalance: balance,
      isActive: (map['is_active'] as int) == 1,
      createdAt: map['created_at'] as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'address': address,
      'notes': notes,
      'opening_balance': openingBalance,
      'is_active': isActive ? 1 : 0,
      'created_at': createdAt,
    };
  }

  Supplier copyWith({
    int? id,
    String? name,
    String? phone,
    String? address,
    String? notes,
    double? openingBalance,
    double? totalPurchases,
    double? totalPaid,
    double? currentBalance,
    bool? isActive,
    String? createdAt,
  }) {
    return Supplier(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      notes: notes ?? this.notes,
      openingBalance: openingBalance ?? this.openingBalance,
      totalPurchases: totalPurchases ?? this.totalPurchases,
      totalPaid: totalPaid ?? this.totalPaid,
      currentBalance: currentBalance ?? this.currentBalance,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Supplier && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
