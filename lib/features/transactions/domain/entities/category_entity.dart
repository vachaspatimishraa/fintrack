/// Immutable domain entity representing a transaction category.
class CategoryEntity {
  final String uuid;
  final String userId;
  final String name;
  final String type;
  final String icon;
  final String color;
  final bool isDefault;
  final bool isDeleted;
  final bool isSynced;
  final int order;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int syncVersion;

  const CategoryEntity({
    this.uuid = '',
    this.userId = '',
    required this.name,
    this.type = 'expense',
    this.icon = 'category',
    this.color = '#9E9E9E',
    this.isDefault = false,
    this.isDeleted = false,
    this.isSynced = false,
    this.order = 0,
    required this.createdAt,
    required this.updatedAt,
    this.syncVersion = 1,
  });

  CategoryEntity copyWith({
    String? uuid,
    String? userId,
    String? name,
    String? type,
    String? icon,
    String? color,
    bool? isDefault,
    bool? isDeleted,
    bool? isSynced,
    int? order,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? syncVersion,
  }) {
    return CategoryEntity(
      uuid: uuid ?? this.uuid,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      type: type ?? this.type,
      icon: icon ?? this.icon,
      color: color ?? this.color,
      isDefault: isDefault ?? this.isDefault,
      isDeleted: isDeleted ?? this.isDeleted,
      isSynced: isSynced ?? this.isSynced,
      order: order ?? this.order,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncVersion: syncVersion ?? this.syncVersion,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CategoryEntity &&
        other.uuid == uuid &&
        other.userId == userId &&
        other.name == name &&
        other.type == type &&
        other.icon == icon &&
        other.color == color &&
        other.isDefault == isDefault &&
        other.isDeleted == isDeleted &&
        other.isSynced == isSynced &&
        other.order == order &&
        other.createdAt == createdAt &&
        other.updatedAt == updatedAt &&
        other.syncVersion == syncVersion;
  }

  @override
  int get hashCode => Object.hash(
        uuid,
        userId,
        name,
        type,
        icon,
        color,
        isDefault,
        isDeleted,
        isSynced,
        order,
        createdAt,
        updatedAt,
        syncVersion,
      );
}
