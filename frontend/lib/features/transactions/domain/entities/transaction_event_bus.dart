import 'dart:async';
import 'package:fintrack/core/utils/collection_equality.dart';

enum TransactionEventType {
  transactionCreated,
  transactionUpdated,
  transactionDeleted,
  transactionRestored,
  transactionDuplicated,
  receiptAttached,
  receiptRemoved,
  syncCompleted,
  conflictResolved
}

class TransactionEvent {
  final TransactionEventType type;
  final String transactionUuid;
  final Map<String, dynamic> payload;

  const TransactionEvent({
    required this.type,
    required this.transactionUuid,
    this.payload = const {},
  });

  TransactionEvent copyWith({
    TransactionEventType? type,
    String? transactionUuid,
    Map<String, dynamic>? payload,
  }) {
    return TransactionEvent(
      type: type ?? this.type,
      transactionUuid: transactionUuid ?? this.transactionUuid,
      payload: payload ?? this.payload,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is TransactionEvent &&
        other.type == type &&
        other.transactionUuid == transactionUuid &&
        mapEquals(other.payload, payload);
  }

  @override
  int get hashCode => Object.hash(type, transactionUuid, mapHashCode(payload));
}

class TransactionEventBus {
  static final TransactionEventBus _instance = TransactionEventBus._internal();
  factory TransactionEventBus() => _instance;
  TransactionEventBus._internal();

  final StreamController<TransactionEvent> _controller = StreamController<TransactionEvent>.broadcast();

  Stream<TransactionEvent> get stream => _controller.stream;

  void publish(TransactionEvent event) {
    _controller.add(event);
  }
}
