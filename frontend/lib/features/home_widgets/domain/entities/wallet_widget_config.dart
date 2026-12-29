/// Immutable configuration and live snapshot metadata for a pinned 1x1 home-screen wallet widget.
class WalletWidgetConfig {
  final String widgetId;
  final String widgetName;
  final String accountId;
  final String accountName;
  final double accountBalance;
  final String currencySymbol;
  final String selectedType; // 'income' | 'expense'
  final String lastIncomeCategory;
  final String lastExpenseCategory;
  final DateTime updatedAt;

  const WalletWidgetConfig({
    required this.widgetId,
    required this.widgetName,
    required this.accountId,
    required this.accountName,
    this.accountBalance = 0.0,
    this.currencySymbol = '₹',
    this.selectedType = 'expense',
    this.lastIncomeCategory = '',
    this.lastExpenseCategory = '',
    required this.updatedAt,
  });

  String get lastSelectedCategoryForActiveType =>
      selectedType == 'income' ? lastIncomeCategory : lastExpenseCategory;

  WalletWidgetConfig copyWith({
    String? widgetId,
    String? widgetName,
    String? accountId,
    String? accountName,
    double? accountBalance,
    String? currencySymbol,
    String? selectedType,
    String? lastIncomeCategory,
    String? lastExpenseCategory,
    DateTime? updatedAt,
  }) {
    return WalletWidgetConfig(
      widgetId: widgetId ?? this.widgetId,
      widgetName: widgetName ?? this.widgetName,
      accountId: accountId ?? this.accountId,
      accountName: accountName ?? this.accountName,
      accountBalance: accountBalance ?? this.accountBalance,
      currencySymbol: currencySymbol ?? this.currencySymbol,
      selectedType: selectedType ?? this.selectedType,
      lastIncomeCategory: lastIncomeCategory ?? this.lastIncomeCategory,
      lastExpenseCategory: lastExpenseCategory ?? this.lastExpenseCategory,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'widgetId': widgetId,
      'widgetName': widgetName,
      'accountId': accountId,
      'accountName': accountName,
      'accountBalance': accountBalance,
      'currencySymbol': currencySymbol,
      'selectedType': selectedType,
      'lastIncomeCategory': lastIncomeCategory,
      'lastExpenseCategory': lastExpenseCategory,
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory WalletWidgetConfig.fromJson(Map<String, dynamic> json) {
    return WalletWidgetConfig(
      widgetId: (json['widgetId'] ?? '').toString(),
      widgetName: (json['widgetName'] ?? 'Wallet').toString(),
      accountId: (json['accountId'] ?? '').toString(),
      accountName: (json['accountName'] ?? '').toString(),
      accountBalance: (json['accountBalance'] as num?)?.toDouble() ?? 0.0,
      currencySymbol: (json['currencySymbol'] ?? '₹').toString(),
      selectedType: json['selectedType'] == 'income' ? 'income' : 'expense',
      lastIncomeCategory: (json['lastIncomeCategory'] ?? '').toString(),
      lastExpenseCategory: (json['lastExpenseCategory'] ?? '').toString(),
      updatedAt: DateTime.tryParse((json['updatedAt'] ?? '').toString()) ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is WalletWidgetConfig &&
        other.widgetId == widgetId &&
        other.widgetName == widgetName &&
        other.accountId == accountId &&
        other.accountName == accountName &&
        other.accountBalance == accountBalance &&
        other.currencySymbol == currencySymbol &&
        other.selectedType == selectedType &&
        other.lastIncomeCategory == lastIncomeCategory &&
        other.lastExpenseCategory == lastExpenseCategory &&
        other.updatedAt == updatedAt;
  }

  @override
  int get hashCode => Object.hash(
        widgetId,
        widgetName,
        accountId,
        accountName,
        accountBalance,
        currencySymbol,
        selectedType,
        lastIncomeCategory,
        lastExpenseCategory,
        updatedAt,
      );
}
