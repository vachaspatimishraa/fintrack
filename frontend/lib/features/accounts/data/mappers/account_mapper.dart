import 'package:isar/isar.dart';
import 'package:fintrack/core/database/isar/collections/account_model.dart';
import 'package:fintrack/features/accounts/domain/entities/account_entity.dart';

class AccountMapper {
  static AccountEntity toEntity(AccountModel model) {
    return AccountEntity(
      uuid: model.uuid,
      name: model.name,
      type: model.type,
      balance: model.balance,
      icon: model.icon,
      colorValue: model.colorValue,
      createdAt: model.createdAt,
      updatedAt: model.updatedAt,
      userId: model.userId,
      isSynced: model.isSynced,
      isArchived: model.isArchived,
      isDeleted: model.isDeleted,
      notes: model.notes,
    );
  }

  static AccountModel toModel(AccountEntity entity, {Id? existingId}) {
    final model = AccountModel()
      ..uuid = entity.uuid
      ..name = entity.name
      ..type = entity.type
      ..balance = entity.balance
      ..icon = entity.icon
      ..colorValue = entity.colorValue
      ..createdAt = entity.createdAt
      ..updatedAt = entity.updatedAt
      ..userId = entity.userId
      ..isSynced = entity.isSynced
      ..isArchived = entity.isArchived
      ..isDeleted = entity.isDeleted
      ..notes = entity.notes;
    if (existingId != null) {
      model.id = existingId;
    }
    return model;
  }

  static Map<String, dynamic> toJson(AccountModel model) {
    return model.toJson();
  }

  static AccountModel fromJson(Map<String, dynamic> json) {
    return AccountModel.fromJson(json);
  }
}
