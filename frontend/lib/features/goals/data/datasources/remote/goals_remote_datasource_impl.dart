import 'package:fintrack/core/network/api_client.dart';
import 'package:fintrack/features/goals/domain/repositories/goals_remote_datasource.dart';

class GoalsRemoteDatasourceImpl implements GoalsRemoteDatasource {
  final FinTrackApiClient? apiClient;

  GoalsRemoteDatasourceImpl(this.apiClient);

  @override
  Future<void> uploadGoals() async {}

  @override
  Future<void> downloadGoals() async {}

  @override
  Future<void> synchronize() async {}
}
