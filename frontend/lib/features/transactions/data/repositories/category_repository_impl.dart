import 'package:isar/isar.dart';
import 'package:uuid/uuid.dart';
import 'package:fintrack/core/network/api_client.dart';
import 'package:fintrack/core/database/isar/collections/category_model.dart';
import 'package:fintrack/core/database/isar/collections/transaction_model.dart';
import 'package:fintrack/features/transactions/data/mappers/category_mapper.dart';
import 'package:fintrack/features/transactions/domain/entities/category_entity.dart';
import 'package:fintrack/features/transactions/domain/repositories/category_repository.dart';
import 'package:fintrack/core/services/sync_service.dart';

class CategoryRepositoryImpl implements CategoryRepository {
  static Future<void>? _seedingFuture;

  final Isar _isar;
  final FinTrackApiClient? _apiClient;
  final SyncService _syncService;

  CategoryRepositoryImpl({
    required Isar isar,
    FinTrackApiClient? apiClient,
    required SyncService syncService,
  })  : _isar = isar,
        _apiClient = apiClient,
        _syncService = syncService;

  String get _currentUserId => _apiClient?.currentUser?.id ?? 'guest';

  Future<void> _deduplicateCategoriesIfNeeded(String userId) async {
    final all = await _isar.categoryModels
        .filter()
        .userIdEqualTo(userId)
        .isDeletedEqualTo(false)
        .sortByOrder()
        .findAll();
    if (all.length <= 1) return;

    final seen = <String>{};
    final toDelete = <CategoryModel>[];
    for (final item in all) {
      final key = '${item.type.toLowerCase()}::${item.name.trim().toLowerCase()}';
      if (!seen.add(key)) {
        toDelete.add(item);
      }
    }
    if (toDelete.isEmpty) return;

    await _isar.writeTxn(() async {
      final now = DateTime.now();
      for (final dup in toDelete) {
        dup.isDeleted = true;
        dup.isSynced = false;
        dup.updatedAt = now;
        await _isar.categoryModels.put(dup);
      }
    });
  }

  @override
  Stream<List<CategoryEntity>> watchCategories() {
    final userId = _currentUserId;
    return _isar.categoryModels
        .filter()
        .userIdEqualTo(userId)
        .isDeletedEqualTo(false)
        .sortByOrder()
        .watch(fireImmediately: true)
        .map((models) {
          final seen = <String>{};
          final unique = <CategoryEntity>[];
          for (final model in models) {
            final key = '${model.type.toLowerCase()}::${model.name.trim().toLowerCase()}';
            if (seen.add(key)) {
              unique.add(CategoryMapper.toEntity(model));
            }
          }
          return unique;
        });
  }

  @override
  Future<List<CategoryEntity>> getCategories() async {
    final userId = _currentUserId;
    await _deduplicateCategoriesIfNeeded(userId);
    var list = await _isar.categoryModels
        .filter()
        .userIdEqualTo(userId)
        .isDeletedEqualTo(false)
        .sortByOrder()
        .findAll();

    if (list.isEmpty) {
      final exists = await _isar.categoryModels.filter().userIdEqualTo(userId).findFirst();
      if (exists == null) {
        await seedDefaultCategories();
        list = await _isar.categoryModels
            .filter()
            .userIdEqualTo(userId)
            .isDeletedEqualTo(false)
            .sortByOrder()
            .findAll();
      }
    }
    return list.map(CategoryMapper.toEntity).toList();
  }

  @override
  Future<CategoryEntity?> getCategoryByUuid(String uuid) async {
    final model = await _isar.categoryModels.filter().uuidEqualTo(uuid).findFirst();
    return model != null ? CategoryMapper.toEntity(model) : null;
  }

  @override
  Future<void> saveCategory(CategoryEntity category) async {
    final isNew = category.uuid.isEmpty;
    final categoryUuid = isNew ? const Uuid().v4() : category.uuid;
    final existing = isNew
        ? null
        : await _isar.categoryModels.filter().uuidEqualTo(categoryUuid).findFirst();

    final updated = CategoryMapper.toModel(
      category.copyWith(
        uuid: categoryUuid,
        userId: _currentUserId,
        isSynced: false,
        createdAt: isNew ? DateTime.now() : category.createdAt,
        updatedAt: DateTime.now(),
        syncVersion: isNew ? 1 : category.syncVersion + 1,
      ),
      existingId: existing?.id,
    );

    await _isar.writeTxn(() async {
      await _isar.categoryModels.put(updated);
    });

    await _syncService.queueSync(
      entityType: 'category',
      entityUuid: updated.uuid,
      action: isNew ? 'create' : 'update',
      payload: updated.toJson(),
    );
  }

  @override
  Future<void> reorderCategories(List<CategoryEntity> categories) async {
    await _isar.writeTxn(() async {
      for (int i = 0; i < categories.length; i++) {
        final cat = categories[i];
        final existing = await _isar.categoryModels.filter().uuidEqualTo(cat.uuid).findFirst();
        final model = CategoryMapper.toModel(
          cat.copyWith(
            order: i,
            updatedAt: DateTime.now(),
          ),
          existingId: existing?.id,
        );
        await _isar.categoryModels.put(model);
      }
    });
  }

  @override
  Future<void> deleteCategory(String uuid) async {
    final category = await _isar.categoryModels.filter().uuidEqualTo(uuid).findFirst();
    if (category != null) {
      await _isar.writeTxn(() async {
        category.isDeleted = true;
        category.isSynced = false;
        category.updatedAt = DateTime.now();
        await _isar.categoryModels.put(category);
      });

      await _syncService.queueSync(
        entityType: 'category',
        entityUuid: uuid,
        action: 'delete',
        payload: {},
      );
    }
  }

  @override
  Future<List<CategoryEntity>> getRecentCategories(int limit) async {
    final userId = _currentUserId;
    // Query recently used categories by scanning recent transactions
    final transactions = await _isar.transactionModels
        .filter()
        .userIdEqualTo(userId)
        .sortByDateDesc()
        .limit(30)
        .findAll();

    final recentNames = transactions.map((t) => t.category).toSet().toList();
    final categoryModels = await _isar.categoryModels
        .filter()
        .userIdEqualTo(userId)
        .isDeletedEqualTo(false)
        .sortByOrder()
        .findAll();

    final categories = categoryModels.map(CategoryMapper.toEntity).toList();
    final Map<String, CategoryEntity> catMap = {for (var c in categories) c.name: c};
    final List<CategoryEntity> ordered = [];
    for (final name in recentNames) {
      if (catMap.containsKey(name)) {
        ordered.add(catMap[name]!);
        if (ordered.length >= limit) break;
      }
    }

    if (ordered.length < limit) {
      for (final cat in categories) {
        if (!ordered.any((e) => e.uuid == cat.uuid)) {
          ordered.add(cat);
          if (ordered.length >= limit) break;
        }
      }
    }

    return ordered;
  }

  @override
  Future<void> seedDefaultCategories() async {
    if (_seedingFuture != null) {
      return _seedingFuture!;
    }

    final completerFuture = () async {
      final userId = _currentUserId;
      final exists = await _isar.categoryModels.filter().userIdEqualTo(userId).findFirst();
      if (exists != null) return;

      final List<CategoryModel> defaults = [];

      // Seeding default income categories
      final defaultIncome = [
        {'name': 'Salary', 'icon': '💰', 'color': '#4CAF50'},
        {'name': 'Bonus', 'icon': '🎉', 'color': '#8BC34A'},
        {'name': 'Investment', 'icon': '📈', 'color': '#9C27B0'},
        {'name': 'Business', 'icon': '🏢', 'color': '#2196F3'},
        {'name': 'Freelance', 'icon': '💻', 'color': '#3F51B5'},
        {'name': 'Cashback', 'icon': '💸', 'color': '#00BCD4'},
        {'name': 'Gift', 'icon': '🎁', 'color': '#E91E63'},
        {'name': 'Other Income', 'icon': '💵', 'color': '#9E9E9E'},
      ];

      // Seeding default expense categories matching user interface screenshot
      final defaultExpense = [
        {'name': 'Transport', 'icon': '🚕', 'color': '#FFC107'},
        {'name': 'Apparel', 'icon': '🧥', 'color': '#2196F3'},
        {'name': 'Education', 'icon': '📙', 'color': '#FF9800'},
        {'name': 'Snacks', 'icon': '🍟', 'color': '#F44336'},
        {'name': 'Food', 'icon': '🌯', 'color': '#4CAF50'},
        {'name': 'Petrol', 'icon': '⛽', 'color': '#E91E63'},
        {'name': 'Dhobi', 'icon': '👚', 'color': '#E91E63'},
        {'name': 'Bike', 'icon': '🚲', 'color': '#4CAF50'},
        {'name': 'Movie', 'icon': '🎥', 'color': '#9C27B0'},
        {'name': 'Groceries', 'icon': '🛒', 'color': '#CDDC39'},
        {'name': 'Bills', 'icon': '🧾', 'color': '#FF5722'},
        {'name': 'Medical', 'icon': '💊', 'color': '#E53935'},
        {'name': 'Rent', 'icon': '🏠', 'color': '#795548'},
        {'name': 'Drink', 'icon': '🥤', 'color': '#00BCD4'},
        {'name': 'Other', 'icon': '📦', 'color': '#9E9E9E'},
      ];

      for (int i = 0; i < defaultIncome.length; i++) {
        final c = defaultIncome[i];
        defaults.add(
          CategoryModel()
            ..uuid = const Uuid().v4()
            ..userId = userId
            ..name = c['name']!
            ..type = 'income'
            ..icon = c['icon']!
            ..color = c['color']!
            ..order = i
            ..isDefault = true
            ..isDeleted = false
            ..isSynced = false
            ..createdAt = DateTime.now()
            ..updatedAt = DateTime.now()
            ..syncVersion = 1,
        );
      }

      for (int i = 0; i < defaultExpense.length; i++) {
        final c = defaultExpense[i];
        defaults.add(
          CategoryModel()
            ..uuid = const Uuid().v4()
            ..userId = userId
            ..name = c['name']!
            ..type = 'expense'
            ..icon = c['icon']!
            ..color = c['color']!
            ..order = i
            ..isDefault = true
            ..isDeleted = false
            ..isSynced = false
            ..createdAt = DateTime.now()
            ..updatedAt = DateTime.now()
            ..syncVersion = 1,
        );
      }

      await _isar.writeTxn(() async {
        final existingInTxn =
            await _isar.categoryModels.filter().userIdEqualTo(userId).findFirst();
        if (existingInTxn == null) {
          await _isar.categoryModels.putAll(defaults);
        }
      });
    }();

    _seedingFuture = completerFuture;
    try {
      await completerFuture;
    } finally {
      _seedingFuture = null;
    }
  }
}
