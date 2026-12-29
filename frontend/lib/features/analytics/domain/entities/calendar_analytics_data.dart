import 'package:fintrack/core/utils/collection_equality.dart';

enum CalendarActivityLevel {
  none,
  veryLow,
  low,
  medium,
  high,
  veryHigh,
}

class CalendarDayData {
  final DateTime date;
  final double income;
  final double expense;
  final double savings;
  final double cashFlow;
  final int transactionCount;
  final double heatmapValue;
  final CalendarActivityLevel activityLevel;
  final double largestExpense;
  final double largestIncome;
  final double averageTransaction;
  final Map<String, double> categoryDistribution;

  const CalendarDayData({
    required this.date,
    required this.income,
    required this.expense,
    required this.savings,
    required this.cashFlow,
    required this.transactionCount,
    required this.heatmapValue,
    required this.activityLevel,
    required this.largestExpense,
    required this.largestIncome,
    required this.averageTransaction,
    required this.categoryDistribution,
  });

  bool get hasActivity => transactionCount > 0;

  CalendarDayData copyWith({
    DateTime? date,
    double? income,
    double? expense,
    double? savings,
    double? cashFlow,
    int? transactionCount,
    double? heatmapValue,
    CalendarActivityLevel? activityLevel,
    double? largestExpense,
    double? largestIncome,
    double? averageTransaction,
    Map<String, double>? categoryDistribution,
  }) {
    return CalendarDayData(
      date: date ?? this.date,
      income: income ?? this.income,
      expense: expense ?? this.expense,
      savings: savings ?? this.savings,
      cashFlow: cashFlow ?? this.cashFlow,
      transactionCount: transactionCount ?? this.transactionCount,
      heatmapValue: heatmapValue ?? this.heatmapValue,
      activityLevel: activityLevel ?? this.activityLevel,
      largestExpense: largestExpense ?? this.largestExpense,
      largestIncome: largestIncome ?? this.largestIncome,
      averageTransaction: averageTransaction ?? this.averageTransaction,
      categoryDistribution: categoryDistribution ?? this.categoryDistribution,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CalendarDayData &&
        other.date == date &&
        other.income == income &&
        other.expense == expense &&
        other.savings == savings &&
        other.cashFlow == cashFlow &&
        other.transactionCount == transactionCount &&
        other.heatmapValue == heatmapValue &&
        other.activityLevel == activityLevel &&
        other.largestExpense == largestExpense &&
        other.largestIncome == largestIncome &&
        other.averageTransaction == averageTransaction &&
        mapEquals(other.categoryDistribution, categoryDistribution);
  }

  @override
  int get hashCode => Object.hash(
        date,
        income,
        expense,
        savings,
        cashFlow,
        transactionCount,
        heatmapValue,
        activityLevel,
        largestExpense,
        largestIncome,
        averageTransaction,
        mapHashCode(categoryDistribution),
      );
}

class CalendarTransactionItem {
  final String id;
  final DateTime date;
  final String title;
  final String type;
  final String category;
  final double amount;
  final bool hasReceipt;

  const CalendarTransactionItem({
    required this.id,
    required this.date,
    required this.title,
    required this.type,
    required this.category,
    required this.amount,
    required this.hasReceipt,
  });

  CalendarTransactionItem copyWith({
    String? id,
    DateTime? date,
    String? title,
    String? type,
    String? category,
    double? amount,
    bool? hasReceipt,
  }) {
    return CalendarTransactionItem(
      id: id ?? this.id,
      date: date ?? this.date,
      title: title ?? this.title,
      type: type ?? this.type,
      category: category ?? this.category,
      amount: amount ?? this.amount,
      hasReceipt: hasReceipt ?? this.hasReceipt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CalendarTransactionItem &&
        other.id == id &&
        other.date == date &&
        other.title == title &&
        other.type == type &&
        other.category == category &&
        other.amount == amount &&
        other.hasReceipt == hasReceipt;
  }

  @override
  int get hashCode => Object.hash(id, date, title, type, category, amount, hasReceipt);
}

class CalendarPeriodSummary {
  final DateTime periodStart;
  final DateTime periodEnd;
  final double totalIncome;
  final double totalExpense;
  final double netCashFlow;
  final int transactionCount;
  final int workingDays;
  final int spendingDays;
  final int incomeDays;
  final int noTransactionDays;
  final CalendarDayData? highestSpendingDay;
  final CalendarDayData? highestIncomeDay;

  const CalendarPeriodSummary({
    required this.periodStart,
    required this.periodEnd,
    required this.totalIncome,
    required this.totalExpense,
    required this.netCashFlow,
    required this.transactionCount,
    required this.workingDays,
    required this.spendingDays,
    required this.incomeDays,
    required this.noTransactionDays,
    required this.highestSpendingDay,
    required this.highestIncomeDay,
  });

  CalendarPeriodSummary copyWith({
    DateTime? periodStart,
    DateTime? periodEnd,
    double? totalIncome,
    double? totalExpense,
    double? netCashFlow,
    int? transactionCount,
    int? workingDays,
    int? spendingDays,
    int? incomeDays,
    int? noTransactionDays,
    CalendarDayData? highestSpendingDay,
    CalendarDayData? highestIncomeDay,
  }) {
    return CalendarPeriodSummary(
      periodStart: periodStart ?? this.periodStart,
      periodEnd: periodEnd ?? this.periodEnd,
      totalIncome: totalIncome ?? this.totalIncome,
      totalExpense: totalExpense ?? this.totalExpense,
      netCashFlow: netCashFlow ?? this.netCashFlow,
      transactionCount: transactionCount ?? this.transactionCount,
      workingDays: workingDays ?? this.workingDays,
      spendingDays: spendingDays ?? this.spendingDays,
      incomeDays: incomeDays ?? this.incomeDays,
      noTransactionDays: noTransactionDays ?? this.noTransactionDays,
      highestSpendingDay: highestSpendingDay ?? this.highestSpendingDay,
      highestIncomeDay: highestIncomeDay ?? this.highestIncomeDay,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CalendarPeriodSummary &&
        other.periodStart == periodStart &&
        other.periodEnd == periodEnd &&
        other.totalIncome == totalIncome &&
        other.totalExpense == totalExpense &&
        other.netCashFlow == netCashFlow &&
        other.transactionCount == transactionCount &&
        other.workingDays == workingDays &&
        other.spendingDays == spendingDays &&
        other.incomeDays == incomeDays &&
        other.noTransactionDays == noTransactionDays &&
        other.highestSpendingDay == highestSpendingDay &&
        other.highestIncomeDay == highestIncomeDay;
  }

  @override
  int get hashCode => Object.hash(
        periodStart,
        periodEnd,
        totalIncome,
        totalExpense,
        netCashFlow,
        transactionCount,
        workingDays,
        spendingDays,
        incomeDays,
        noTransactionDays,
        highestSpendingDay,
        highestIncomeDay,
      );
}

class ActivityStreak {
  final int currentActivityStreak;
  final int currentSavingsStreak;
  final int longestActivityStreak;
  final int longestSavingsStreak;

  const ActivityStreak({
    required this.currentActivityStreak,
    required this.currentSavingsStreak,
    required this.longestActivityStreak,
    required this.longestSavingsStreak,
  });

  factory ActivityStreak.empty() => const ActivityStreak(
        currentActivityStreak: 0,
        currentSavingsStreak: 0,
        longestActivityStreak: 0,
        longestSavingsStreak: 0,
      );

  ActivityStreak copyWith({
    int? currentActivityStreak,
    int? currentSavingsStreak,
    int? longestActivityStreak,
    int? longestSavingsStreak,
  }) {
    return ActivityStreak(
      currentActivityStreak: currentActivityStreak ?? this.currentActivityStreak,
      currentSavingsStreak: currentSavingsStreak ?? this.currentSavingsStreak,
      longestActivityStreak: longestActivityStreak ?? this.longestActivityStreak,
      longestSavingsStreak: longestSavingsStreak ?? this.longestSavingsStreak,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ActivityStreak &&
        other.currentActivityStreak == currentActivityStreak &&
        other.currentSavingsStreak == currentSavingsStreak &&
        other.longestActivityStreak == longestActivityStreak &&
        other.longestSavingsStreak == longestSavingsStreak;
  }

  @override
  int get hashCode => Object.hash(
        currentActivityStreak,
        currentSavingsStreak,
        longestActivityStreak,
        longestSavingsStreak,
      );
}

class CalendarHabitIndicators {
  final bool salaryFirstWeek;
  final bool weekendSpending;
  final bool restaurantFrequency;
  final bool shoppingDays;
  final bool subscriptionDays;

  const CalendarHabitIndicators({
    required this.salaryFirstWeek,
    required this.weekendSpending,
    required this.restaurantFrequency,
    required this.shoppingDays,
    required this.subscriptionDays,
  });

  factory CalendarHabitIndicators.empty() => const CalendarHabitIndicators(
        salaryFirstWeek: false,
        weekendSpending: false,
        restaurantFrequency: false,
        shoppingDays: false,
        subscriptionDays: false,
      );

  CalendarHabitIndicators copyWith({
    bool? salaryFirstWeek,
    bool? weekendSpending,
    bool? restaurantFrequency,
    bool? shoppingDays,
    bool? subscriptionDays,
  }) {
    return CalendarHabitIndicators(
      salaryFirstWeek: salaryFirstWeek ?? this.salaryFirstWeek,
      weekendSpending: weekendSpending ?? this.weekendSpending,
      restaurantFrequency: restaurantFrequency ?? this.restaurantFrequency,
      shoppingDays: shoppingDays ?? this.shoppingDays,
      subscriptionDays: subscriptionDays ?? this.subscriptionDays,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CalendarHabitIndicators &&
        other.salaryFirstWeek == salaryFirstWeek &&
        other.weekendSpending == weekendSpending &&
        other.restaurantFrequency == restaurantFrequency &&
        other.shoppingDays == shoppingDays &&
        other.subscriptionDays == subscriptionDays;
  }

  @override
  int get hashCode => Object.hash(
        salaryFirstWeek,
        weekendSpending,
        restaurantFrequency,
        shoppingDays,
        subscriptionDays,
      );
}

class CalendarAnalyticsReport {
  final DateTime visibleMonth;
  final List<CalendarDayData> days;
  final CalendarPeriodSummary monthSummary;
  final CalendarPeriodSummary yearSummary;
  final ActivityStreak streak;
  final CalendarHabitIndicators habits;
  final List<String> insights;

  const CalendarAnalyticsReport({
    required this.visibleMonth,
    required this.days,
    required this.monthSummary,
    required this.yearSummary,
    required this.streak,
    required this.habits,
    required this.insights,
  });

  factory CalendarAnalyticsReport.empty(DateTime visibleMonth) {
    final monthStart = DateTime(visibleMonth.year, visibleMonth.month, 1);
    final monthEnd = DateTime(visibleMonth.year, visibleMonth.month + 1, 1);
    final yearStart = DateTime(visibleMonth.year, 1, 1);
    final yearEnd = DateTime(visibleMonth.year + 1, 1, 1);
    return CalendarAnalyticsReport(
      visibleMonth: visibleMonth,
      days: const [],
      monthSummary: CalendarPeriodSummary(
        periodStart: monthStart,
        periodEnd: monthEnd,
        totalIncome: 0,
        totalExpense: 0,
        netCashFlow: 0,
        transactionCount: 0,
        workingDays: 0,
        spendingDays: 0,
        incomeDays: 0,
        noTransactionDays: 0,
        highestSpendingDay: null,
        highestIncomeDay: null,
      ),
      yearSummary: CalendarPeriodSummary(
        periodStart: yearStart,
        periodEnd: yearEnd,
        totalIncome: 0,
        totalExpense: 0,
        netCashFlow: 0,
        transactionCount: 0,
        workingDays: 0,
        spendingDays: 0,
        incomeDays: 0,
        noTransactionDays: 0,
        highestSpendingDay: null,
        highestIncomeDay: null,
      ),
      streak: ActivityStreak.empty(),
      habits: CalendarHabitIndicators.empty(),
      insights: const [],
    );
  }

  bool get isEmpty => days.every((day) => !day.hasActivity);

  CalendarAnalyticsReport copyWith({
    DateTime? visibleMonth,
    List<CalendarDayData>? days,
    CalendarPeriodSummary? monthSummary,
    CalendarPeriodSummary? yearSummary,
    ActivityStreak? streak,
    CalendarHabitIndicators? habits,
    List<String>? insights,
  }) {
    return CalendarAnalyticsReport(
      visibleMonth: visibleMonth ?? this.visibleMonth,
      days: days ?? this.days,
      monthSummary: monthSummary ?? this.monthSummary,
      yearSummary: yearSummary ?? this.yearSummary,
      streak: streak ?? this.streak,
      habits: habits ?? this.habits,
      insights: insights ?? this.insights,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CalendarAnalyticsReport &&
        other.visibleMonth == visibleMonth &&
        listEquals(other.days, days) &&
        other.monthSummary == monthSummary &&
        other.yearSummary == yearSummary &&
        other.streak == streak &&
        other.habits == habits &&
        listEquals(other.insights, insights);
  }

  @override
  int get hashCode => Object.hash(
        visibleMonth,
        Object.hashAll(days),
        monthSummary,
        yearSummary,
        streak,
        habits,
        Object.hashAll(insights),
      );
}
