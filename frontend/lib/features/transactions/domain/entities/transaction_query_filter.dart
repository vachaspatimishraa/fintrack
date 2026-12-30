import 'package:fintrack/core/utils/collection_equality.dart';
import 'package:fintrack/core/utils/date_range.dart';

const Object _unset = Object();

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
    Object? type = _unset,
    List<String>? categories,
    Object? accountId = _unset,
    Object? paymentMethod = _unset,
    Object? dateRange = _unset,
    Object? minAmount = _unset,
    Object? maxAmount = _unset,
    Object? amountComparison = _unset,
    Object? hasReceipt = _unset,
    Object? syncStatus = _unset,
    Object? isDeleted = _unset,
    Object? isRecurring = _unset,
    String? sortBy,
  }) {
    return TransactionQueryFilter(
      query: query ?? this.query,
      type: identical(type, _unset) ? this.type : type as String?,
      categories: categories ?? this.categories,
      accountId: identical(accountId, _unset) ? this.accountId : accountId as String?,
      paymentMethod: identical(paymentMethod, _unset) ? this.paymentMethod : paymentMethod as String?,
      dateRange: identical(dateRange, _unset) ? this.dateRange : dateRange as DateRange?,
      minAmount: identical(minAmount, _unset) ? this.minAmount : minAmount as double?,
      maxAmount: identical(maxAmount, _unset) ? this.maxAmount : maxAmount as double?,
      amountComparison: identical(amountComparison, _unset) ? this.amountComparison : amountComparison as String?,
      hasReceipt: identical(hasReceipt, _unset) ? this.hasReceipt : hasReceipt as bool?,
      syncStatus: identical(syncStatus, _unset) ? this.syncStatus : syncStatus as String?,
      isDeleted: identical(isDeleted, _unset) ? this.isDeleted : isDeleted as bool?,
      isRecurring: identical(isRecurring, _unset) ? this.isRecurring : isRecurring as bool?,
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
