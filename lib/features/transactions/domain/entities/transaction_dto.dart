class TransactionDto {
  final String uuid;
  final String accountId;
  final String type;
  final String categoryId;
  final String category;
  final double amount;
  final String title;
  final String currency;
  final String paymentMethod;
  final DateTime date;

  const TransactionDto({
    required this.uuid,
    required this.accountId,
    required this.type,
    required this.categoryId,
    required this.category,
    required this.amount,
    required this.title,
    required this.currency,
    required this.paymentMethod,
    required this.date,
  });

  Map<String, dynamic> toJson() {
    return {
      'uuid': uuid,
      'accountId': accountId,
      'type': type,
      'categoryId': categoryId,
      'category': category,
      'amount': amount,
      'title': title,
      'currency': currency,
      'paymentMethod': paymentMethod,
      'date': date.toIso8601String(),
    };
  }

  TransactionDto copyWith({
    String? uuid,
    String? accountId,
    String? type,
    String? categoryId,
    String? category,
    double? amount,
    String? title,
    String? currency,
    String? paymentMethod,
    DateTime? date,
  }) {
    return TransactionDto(
      uuid: uuid ?? this.uuid,
      accountId: accountId ?? this.accountId,
      type: type ?? this.type,
      categoryId: categoryId ?? this.categoryId,
      category: category ?? this.category,
      amount: amount ?? this.amount,
      title: title ?? this.title,
      currency: currency ?? this.currency,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      date: date ?? this.date,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is TransactionDto &&
        other.uuid == uuid &&
        other.accountId == accountId &&
        other.type == type &&
        other.categoryId == categoryId &&
        other.category == category &&
        other.amount == amount &&
        other.title == title &&
        other.currency == currency &&
        other.paymentMethod == paymentMethod &&
        other.date == date;
  }

  @override
  int get hashCode => Object.hash(
        uuid,
        accountId,
        type,
        categoryId,
        category,
        amount,
        title,
        currency,
        paymentMethod,
        date,
      );
}
