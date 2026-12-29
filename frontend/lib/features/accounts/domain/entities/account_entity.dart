/// Immutable domain entity representing a financial account/wallet.
class AccountEntity {
  final String uuid;
  final String name;
  final String type;
  final double balance;
  final String icon;
  final int colorValue;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? userId;
  final bool isSynced;
  final bool isArchived;
  final bool isDeleted;
  final String? notes;

  const AccountEntity({
    this.uuid = '',
    this.name = '',
    this.type = 'Cash',
    this.balance = 0.0,
    this.icon = 'wallet',
    this.colorValue = 0xFF3F51B5,
    required this.createdAt,
    required this.updatedAt,
    this.userId,
    this.isSynced = false,
    this.isArchived = false,
    this.isDeleted = false,
    this.notes,
  });

  AccountEntity copyWith({
    String? uuid,
    String? name,
    String? type,
    double? balance,
    String? icon,
    int? colorValue,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? userId,
    bool clearUserId = false,
    bool? isSynced,
    bool? isArchived,
    bool? isDeleted,
    String? notes,
    bool clearNotes = false,
  }) {
    return AccountEntity(
      uuid: uuid ?? this.uuid,
      name: name ?? this.name,
      type: type ?? this.type,
      balance: balance ?? this.balance,
      icon: icon ?? this.icon,
      colorValue: colorValue ?? this.colorValue,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      userId: clearUserId ? null : (userId ?? this.userId),
      isSynced: isSynced ?? this.isSynced,
      isArchived: isArchived ?? this.isArchived,
      isDeleted: isDeleted ?? this.isDeleted,
      notes: clearNotes ? null : (notes ?? this.notes),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AccountEntity &&
        other.uuid == uuid &&
        other.name == name &&
        other.type == type &&
        other.balance == balance &&
        other.icon == icon &&
        other.colorValue == colorValue &&
        other.createdAt == createdAt &&
        other.updatedAt == updatedAt &&
        other.userId == userId &&
        other.isSynced == isSynced &&
        other.isArchived == isArchived &&
        other.isDeleted == isDeleted &&
        other.notes == notes;
  }

  @override
  int get hashCode => Object.hash(
        uuid,
        name,
        type,
        balance,
        icon,
        colorValue,
        createdAt,
        updatedAt,
        userId,
        isSynced,
        isArchived,
        isDeleted,
        notes,
      );
}
