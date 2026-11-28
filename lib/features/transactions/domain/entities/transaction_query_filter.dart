import 'package:fintrack/core/utils/collection_equality.dart';
import 'package:fintrack/core/utils/date_range.dart';

class TransactionQueryFilter {
  final String query;
  final String? type; // income, expense
  final List<String> categories;
  final String? accountId;
  final String? paymentMethod;
  final DateRange? dateRange;
  final double? minAmount;
  final double? maxAmount;
  final String? amountComparison; // 'greater', 'less', 'between'
  final bool? hasReceipt; // true, false, null (all)
  final String? syncStatus; // 'all', 'pending', 'synced', 'failed'
  final bool? isDeleted;
  final bool? isRecurring;
  final String sortBy; // 'newest', 'oldest', 'highest_amount', 'lowest_amount', 'recently_updated', 'alphabetical', 'category'

  const TransactionQueryFilter({
    this.query = '',
    this.type,
    this.categories = const [],
    this.accountId,
    this.paymentMethod,
    this.dateRange,
    this.minAmount,
    this.maxAmount,
    this.amountComparison,
    this.hasReceipt,
    this.syncStatus,
    this.isDeleted = false,
    this.isRecurring,
    this.sortBy = 'newest',
  });

  TransactionQueryFilter copyWith({
    String? query,
    String? type,
    List<String>? categories,
    String? accountId,
    String? paymentMethod,
    DateRange? dateRange,
    double? minAmount,
    double? maxAmount,
    String? amountComparison,
    bool? hasReceipt,
    String? syncStatus,
    bool? isDeleted,
    bool? isRecurring,
    String? sortBy,
  }) {
    return TransactionQueryFilter(
      query: query ?? this.query,
      type: type ?? this.type,
      categories: categories ?? this.categories,
      accountId: accountId ?? this.accountId,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      dateRange: dateRange ?? this.dateRange,
      minAmount: minAmount ?? this.minAmount,
      maxAmount: maxAmount ?? this.maxAmount,
      amountComparison: amountComparison ?? this.amountComparison,
      hasReceipt: hasReceipt ?? this.hasReceipt,
      syncStatus: syncStatus ?? this.syncStatus,
      isDeleted: isDeleted ?? this.isDeleted,
      isRecurring: isRecurring ?? this.isRecurring,
      sortBy: sortBy ?? this.sortBy,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is TransactionQueryFilter &&
        other.query == query &&
        other.type == type &&
        listEquals(other.categories, categories) &&
        other.accountId == accountId &&
        other.paymentMethod == paymentMethod &&
        other.dateRange == dateRange &&
        other.minAmount == minAmount &&
        other.maxAmount == maxAmount &&
        other.amountComparison == amountComparison &&
        other.hasReceipt == hasReceipt &&
        other.syncStatus == syncStatus &&
        other.isDeleted == isDeleted &&
        other.isRecurring == isRecurring &&
        other.sortBy == sortBy;
  }

  @override
  int get hashCode => Object.hash(
        query,
        type,
        Object.hashAll(categories),
        accountId,
        paymentMethod,
        dateRange,
        minAmount,
        maxAmount,
        amountComparison,
        hasReceipt,
        syncStatus,
        isDeleted,
        isRecurring,
        sortBy,
      );
}
