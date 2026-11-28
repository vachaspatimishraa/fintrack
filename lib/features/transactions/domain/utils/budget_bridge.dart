import 'dart:developer' as developer;
import 'package:fintrack/features/transactions/domain/entities/transaction_entity.dart';

class BudgetBridge {
  static void notifyBudgetUpdate(TransactionEntity tx) {
    developer.log('Notified transaction update for UUID: ${tx.uuid}', name: 'BudgetBridge');
  }
}
