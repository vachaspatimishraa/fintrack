import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fintrack/core/utils/date_range.dart';
import 'package:fintrack/core/utils/formatter.dart';
import 'package:fintrack/features/transactions/domain/entities/transaction_entity.dart';
import 'package:fintrack/features/transactions/domain/entities/transaction_query_filter.dart';
import 'package:fintrack/features/transactions/presentation/controllers/transaction_list_controller.dart';
import 'package:fintrack/features/transactions/presentation/widgets/inline_quick_add_chips.dart';
import 'package:fintrack/features/transactions/presentation/widgets/seven_day_filter_bar.dart';
import 'package:fintrack/features/transactions/presentation/widgets/transaction_timeline.dart';

void main() {
  setUp(() {
    AppFormatter.currentCurrency = 'INR';
    AppFormatter.currentLanguage = 'en';
  });

  group('TransactionQueryFilter.copyWith nullable clearing', () {
    test('explicit null clears nullable fields while omitted fields persist', () {
      final range = DateRange(
        start: DateTime(2026, 12, 29),
        end: DateTime(2026, 12, 29),
      );
      final initial = TransactionQueryFilter(
        query: 'tea',
        type: 'expense',
        dateRange: range,
        hasReceipt: true,
        syncStatus: 'pending',
        accountId: 'acc-1',
      );

      final preserved = initial.copyWith(query: 'coffee');
      expect(preserved.query, 'coffee');
      expect(preserved.type, 'expense');
      expect(preserved.dateRange, range);
      expect(preserved.hasReceipt, isTrue);
      expect(preserved.syncStatus, 'pending');
      expect(preserved.accountId, 'acc-1');

      final cleared = initial.copyWith(
        type: null,
        dateRange: null,
        hasReceipt: null,
        syncStatus: null,
        accountId: null,
      );
      expect(cleared.query, 'tea');
      expect(cleared.type, isNull);
      expect(cleared.dateRange, isNull);
      expect(cleared.hasReceipt, isNull);
      expect(cleared.syncStatus, isNull);
      expect(cleared.accountId, isNull);
    });
  });

  group('SevenDayFilterBar', () {
    testWidgets('renders 7 days, filters exact day, and toggles off on second tap',
        (tester) async {
      final fixedNow = DateTime(2026, 12, 30, 14, 0);
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 320,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: SevenDayFilterBar(now: fixedNow),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('30'), findsOneWidget);
      expect(find.text('24'), findsOneWidget);

      await tester.tap(find.text('28'));
      await tester.pump();

      final selected = container.read(transactionListProvider).filter.dateRange;
      expect(selected, isNotNull);
      expect(selected!.start, DateTime(2026, 12, 28));
      expect(selected.end, DateTime(2026, 12, 28));

      // Tapping the active day clears dateRange.
      await tester.tap(find.text('28'));
      await tester.pump();
      expect(container.read(transactionListProvider).filter.dateRange, isNull);

      expect(tester.takeException(), isNull);
    });
  });

  group('TransactionTimeline per-day sticky headers & totals', () {
    testWidgets('groups older dates by exact calendar day and shows totals',
        (tester) async {
      final fixedNow = DateTime(2026, 12, 30, 18, 0);
      final txs = [
        TransactionEntity(
          uuid: 't1',
          accountId: 'acc-1',
          type: 'income',
          category: 'Salary',
          amount: 1000,
          title: 'Bonus',
          date: DateTime(2026, 12, 30, 10, 0),
        ),
        TransactionEntity(
          uuid: 't2',
          accountId: 'acc-1',
          type: 'expense',
          category: 'Food & Drinks',
          amount: 250,
          title: 'Lunch',
          date: DateTime(2026, 12, 30, 13, 0),
        ),
        TransactionEntity(
          uuid: 't3',
          accountId: 'acc-1',
          type: 'expense',
          category: 'Transportation',
          amount: 150,
          title: 'Cab',
          date: DateTime(2026, 12, 29, 9, 0),
        ),
        TransactionEntity(
          uuid: 't4',
          accountId: 'acc-1',
          type: 'expense',
          category: 'Shopping',
          amount: 400,
          title: 'Shirt',
          date: DateTime(2026, 11, 26, 16, 0),
        ),
        TransactionEntity(
          uuid: 't5',
          accountId: 'acc-1',
          type: 'income',
          category: 'Freelance',
          amount: 2000,
          title: 'Design Gig',
          date: DateTime(2026, 11, 25, 11, 0),
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 360,
                height: 900,
                child: CustomScrollView(
                  slivers: [
                    TransactionTimeline(transactions: txs, now: fixedNow),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Today'), findsOneWidget);
      expect(find.text('Yesterday'), findsOneWidget);
      expect(find.text('26 Nov 2026'), findsOneWidget);
      expect(find.text('25 Nov 2026'), findsOneWidget);
      expect(find.text('November 2026'), findsNothing);

      expect(find.text('+${AppFormatter.formatCurrency(1000)}'), findsWidgets);
      expect(find.text('-${AppFormatter.formatCurrency(250)}'), findsWidgets);
      expect(find.text('-${AppFormatter.formatCurrency(150)}'), findsWidgets);
      expect(find.text('-${AppFormatter.formatCurrency(400)}'), findsWidgets);
      expect(find.text('+${AppFormatter.formatCurrency(2000)}'), findsWidgets);

      expect(tester.takeException(), isNull);
    });
  });

  group('InlineQuickAddChips', () {
    testWidgets('renders presets and triggers callback with prefill metadata',
        (tester) async {
      QuickAddPreset? captured;

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: InlineQuickAddChips(
                  onQuickAdd: (preset) => captured = preset,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('+ Tea'), findsOneWidget);
      expect(find.text('+ Salary'), findsOneWidget);

      await tester.tap(find.text('+ Tea'));
      await tester.pump();

      expect(captured, isNotNull);
      expect(captured!.title, 'Tea');
      expect(captured!.category, 'Food & Drinks');
      expect(captured!.type, 'expense');
      expect(tester.takeException(), isNull);
    });
  });
}
