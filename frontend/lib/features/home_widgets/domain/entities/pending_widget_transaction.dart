/// Result of parsing quick-add optional Title and required positive Amount inputs.
class ParsedQuickTransactionInput {
  final String title;
  final double amount;

  const ParsedQuickTransactionInput({
    required this.title,
    required this.amount,
  });

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ParsedQuickTransactionInput &&
        other.title == title &&
        other.amount == amount;
  }

  @override
  int get hashCode => Object.hash(title, amount);
}

/// Pure Dart parser that accepts an optional [rawTitle] alongside a required positive
/// [rawAmount], or extracts a trailing amount from `"Lunch 150"` when [rawAmount] is blank.
class QuickTransactionInputParser {
  static final RegExp _trailingAmountRegex = RegExp(r'^(.*?)\s+(\d+(?:\.\d+)?)$');

  const QuickTransactionInputParser._();

  /// Returns `null` if no valid positive amount can be resolved.
  static ParsedQuickTransactionInput? parse({
    required String rawTitle,
    required String rawAmount,
  }) {
    final trimmedTitle = rawTitle.trim();
    final trimmedAmount = rawAmount.trim();

    if (trimmedAmount.isNotEmpty) {
      final parsedAmount = double.tryParse(trimmedAmount.replaceAll(',', ''));
      if (parsedAmount == null || parsedAmount <= 0) return null;
      return ParsedQuickTransactionInput(
        title: trimmedTitle,
        amount: parsedAmount,
      );
    }

    if (trimmedTitle.isEmpty) return null;

    final match = _trailingAmountRegex.firstMatch(trimmedTitle);
    if (match != null) {
      final extractedTitle = (match.group(1) ?? '').trim();
      final extractedAmount = double.tryParse(match.group(2) ?? '');
      if (extractedAmount != null && extractedAmount > 0) {
        return ParsedQuickTransactionInput(
          title: extractedTitle,
          amount: extractedAmount,
        );
      }
    }

    final standaloneAmount = double.tryParse(trimmedTitle.replaceAll(',', ''));
    if (standaloneAmount != null && standaloneAmount > 0) {
      return ParsedQuickTransactionInput(
        title: '',
        amount: standaloneAmount,
      );
    }

    return null;
  }
}

/// Offline-first pending transaction captured from an Android home-screen widget.
/// [category] and positive [amount] are mandatory; [title] is optional.
class PendingWidgetTransaction {
  final String pendingId;
  final String widgetId;
  final String accountId;
  final String type; // 'income' | 'expense'
  final String title;
  final double amount;
  final String category;
  final int createdAtMillis;

  const PendingWidgetTransaction({
    required this.pendingId,
    required this.widgetId,
    required this.accountId,
    required this.type,
    this.title = '',
    required this.amount,
    required this.category,
    required this.createdAtMillis,
  });

  bool get isValid =>
      pendingId.isNotEmpty &&
      accountId.isNotEmpty &&
      (type == 'income' || type == 'expense') &&
      amount > 0 &&
      category.trim().isNotEmpty;

  PendingWidgetTransaction copyWith({
    String? pendingId,
    String? widgetId,
    String? accountId,
    String? type,
    String? title,
    double? amount,
    String? category,
    int? createdAtMillis,
  }) {
    return PendingWidgetTransaction(
      pendingId: pendingId ?? this.pendingId,
      widgetId: widgetId ?? this.widgetId,
      accountId: accountId ?? this.accountId,
      type: type ?? this.type,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      category: category ?? this.category,
      createdAtMillis: createdAtMillis ?? this.createdAtMillis,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'pendingId': pendingId,
      'widgetId': widgetId,
      'accountId': accountId,
      'type': type,
      'title': title,
      'amount': amount,
      'category': category,
      'createdAtMillis': createdAtMillis,
    };
  }

  factory PendingWidgetTransaction.fromJson(Map<String, dynamic> json) {
    final rawType = (json['type'] ?? '').toString().toLowerCase();
    return PendingWidgetTransaction(
      pendingId: (json['pendingId'] ?? '').toString(),
      widgetId: (json['widgetId'] ?? '').toString(),
      accountId: (json['accountId'] ?? '').toString(),
      type: rawType == 'income' ? 'income' : (rawType == 'expense' ? 'expense' : ''),
      title: (json['title'] ?? '').toString(),
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      category: (json['category'] ?? '').toString(),
      createdAtMillis: (json['createdAtMillis'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is PendingWidgetTransaction &&
        other.pendingId == pendingId &&
        other.widgetId == widgetId &&
        other.accountId == accountId &&
        other.type == type &&
        other.title == title &&
        other.amount == amount &&
        other.category == category &&
        other.createdAtMillis == createdAtMillis;
  }

  @override
  int get hashCode => Object.hash(
        pendingId,
        widgetId,
        accountId,
        type,
        title,
        amount,
        category,
        createdAtMillis,
      );
}
