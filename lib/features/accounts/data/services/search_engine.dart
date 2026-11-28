import 'package:fintrack/features/accounts/domain/entities/account_entity.dart';

class SearchEngine {
  static List<AccountEntity> search({
    required List<AccountEntity> accounts,
    required String query,
  }) {
    if (query.trim().isEmpty) return accounts;
    final lowercaseQuery = query.trim().toLowerCase();

    return accounts.where((item) {
      final nameMatch = item.name.toLowerCase().contains(lowercaseQuery);
      final typeMatch = item.type.toLowerCase().contains(lowercaseQuery);
      final notesMatch = item.notes?.toLowerCase().contains(lowercaseQuery) ?? false;
      return nameMatch || typeMatch || notesMatch;
    }).toList();
  }
}
