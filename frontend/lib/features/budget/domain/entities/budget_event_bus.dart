import 'dart:async';
import 'package:fintrack/core/utils/collection_equality.dart';

enum BudgetEventType {
  budgetCreated,
  budgetUpdated,
  budgetDeleted,
  budgetRestored,
  syncCompleted
}

class BudgetEvent {
  final BudgetEventType type;
  final String budgetUuid;
  final Map<String, dynamic> payload;

  const BudgetEvent({
    required this.type,
    required this.budgetUuid,
    this.payload = const {},
  });

  BudgetEvent copyWith({
    BudgetEventType? type,
    String? budgetUuid,
    Map<String, dynamic>? payload,
  }) {
    return BudgetEvent(
      type: type ?? this.type,
      budgetUuid: budgetUuid ?? this.budgetUuid,
      payload: payload ?? this.payload,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is BudgetEvent &&
        other.type == type &&
        other.budgetUuid == budgetUuid &&
        mapEquals(other.payload, payload);
  }

  @override
  int get hashCode => Object.hash(type, budgetUuid, mapHashCode(payload));
}

class BudgetEventBus {
  static final BudgetEventBus _instance = BudgetEventBus._internal();
  factory BudgetEventBus() => _instance;
  BudgetEventBus._internal();

  final StreamController<BudgetEvent> _controller = StreamController<BudgetEvent>.broadcast();

  Stream<BudgetEvent> get stream => _controller.stream;

  void publish(BudgetEvent event) {
    _controller.add(event);
  }
}
