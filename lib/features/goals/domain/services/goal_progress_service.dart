import 'package:fintrack/features/goals/domain/entities/goal_progress_model.dart';
import 'package:fintrack/features/goals/domain/repositories/goal_repository.dart';
import 'package:fintrack/features/goals/domain/services/goal_engine.dart';

class GoalProgressService {
  final GoalEngine _engine;

  GoalProgressService(GoalRepository repository)
      : _engine = DeterministicGoalEngine(repository);

  Future<GoalProgressModel> calculate(String goalId) =>
      _engine.calculateProgress(goalId);
}
