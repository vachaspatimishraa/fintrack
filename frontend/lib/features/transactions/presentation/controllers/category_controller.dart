import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fintrack/features/transactions/domain/entities/category_entity.dart';
import 'package:fintrack/features/transactions/providers/transaction_provider.dart';

class CategoryController {
  final Ref _ref;

  CategoryController(this._ref);

  Future<void> saveCategory(CategoryEntity category) {
    return _ref.read(categoryRepositoryProvider).saveCategory(category);
  }

  Future<void> deleteCategory(String uuid) {
    return _ref.read(categoryRepositoryProvider).deleteCategory(uuid);
  }

  Future<void> reorderCategories(List<CategoryEntity> categories) {
    return _ref.read(categoryRepositoryProvider).reorderCategories(categories);
  }

  Future<List<CategoryEntity>> getRecentCategories(int limit) {
    return _ref.read(categoryRepositoryProvider).getRecentCategories(limit);
  }
}

final categoryControllerProvider = Provider<CategoryController>((ref) {
  return CategoryController(ref);
});
