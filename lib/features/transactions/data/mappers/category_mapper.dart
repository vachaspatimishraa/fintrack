import 'package:isar/isar.dart';
import 'package:fintrack/core/database/isar/collections/category_model.dart';
import 'package:fintrack/features/transactions/domain/entities/category_entity.dart';

/// Maps between Isar [CategoryModel] and domain [CategoryEntity].
class CategoryMapper {
  static CategoryEntity toEntity(CategoryModel model) {
    return CategoryEntity(
      uuid: model.uuid,
      userId: model.userId,
      name: model.name,
      type: model.type,
      icon: model.icon,
      color: model.color,
      isDefault: model.isDefault,
      isDeleted: model.isDeleted,
      isSynced: model.isSynced,
      order: model.order,
      createdAt: model.createdAt,
      updatedAt: model.updatedAt,
      syncVersion: model.syncVersion,
    );
  }

  static CategoryModel toModel(CategoryEntity entity, {Id? existingId}) {
    final model = CategoryModel()
      ..uuid = entity.uuid
      ..userId = entity.userId
      ..name = entity.name
      ..type = entity.type
      ..icon = entity.icon
      ..color = entity.color
      ..isDefault = entity.isDefault
      ..isDeleted = entity.isDeleted
      ..isSynced = entity.isSynced
      ..order = entity.order
      ..createdAt = entity.createdAt
      ..updatedAt = entity.updatedAt
      ..syncVersion = entity.syncVersion;
    if (existingId != null) {
      model.id = existingId;
    }
    return model;
  }
}
