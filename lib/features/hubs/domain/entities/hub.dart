class Hub {
  final int id;
  final String name;
  final String hubType;
  final String? description;
  final bool isActive;
  final String createdAt;

  const Hub({
    required this.id,
    required this.name,
    required this.hubType,
    this.description,
    required this.isActive,
    required this.createdAt,
  });

  String get hubTypeLabel => hubType == 'warehouse' ? 'مخزن' : 'سيارة';

  factory Hub.fromMap(Map<String, dynamic> map) {
    return Hub(
      id: map['id'] as int,
      name: map['name'] as String,
      hubType: map['hub_type'] as String,
      description: map['description'] as String?,
      isActive: (map['is_active'] as int) == 1,
      createdAt: map['created_at'] as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'hub_type': hubType,
      'description': description,
      'is_active': isActive ? 1 : 0,
      'created_at': createdAt,
    };
  }

  Hub copyWith({
    int? id,
    String? name,
    String? hubType,
    String? description,
    bool? isActive,
    String? createdAt,
  }) {
    return Hub(
      id: id ?? this.id,
      name: name ?? this.name,
      hubType: hubType ?? this.hubType,
      description: description ?? this.description,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Hub && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
