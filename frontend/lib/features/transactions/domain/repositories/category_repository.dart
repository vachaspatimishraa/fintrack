import 'package:fintrack/features/transactions/domain/entities/category_entity.dart';

abstract class CategoryRepository {
  Stream<List<CategoryEntity>> watchCategories();
  Future<List<CategoryEntity>> getCategories();
  Future<CategoryEntity?> getCategoryByUuid(String uuid);
  Future<void> saveCategory(CategoryEntity category);
  Future<void> deleteCategory(String uuid);
  Future<void> reorderCategories(List<CategoryEntity> categories);
  Future<List<CategoryEntity>> getRecentCategories(int limit);
  Future<void> seedDefaultCategories();
}
