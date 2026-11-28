import 'package:fintrack/features/goals/domain/entities/goal_forecast_model.dart';
import 'package:fintrack/features/goals/domain/repositories/goal_repository.dart';
import 'package:fintrack/features/goals/domain/services/goal_engine.dart';

class GoalForecastService {
  final GoalEngine _engine;

  GoalForecastService(GoalRepository repository)
      : _engine = DeterministicGoalEngine(repository);

  Future<GoalForecastModel> generateForecast(String goalId) =>
      _engine.forecast(goalId);
}
