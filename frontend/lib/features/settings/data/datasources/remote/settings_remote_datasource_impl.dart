import 'package:fintrack/core/network/api_client.dart';
import 'package:fintrack/features/settings/domain/entities/settings_entity.dart';
import 'package:fintrack/features/settings/domain/repositories/settings_remote_datasource.dart';

class SettingsRemoteDatasourceImpl implements SettingsRemoteDatasource {
  final FinTrackApiClient? apiClient;

  SettingsRemoteDatasourceImpl(this.apiClient);

  @override
  Future<void> upload(SettingsEntity settings) async {}

  @override
  Future<SettingsEntity> download() async {
    return const SettingsEntity();
  }

  @override
  Future<void> synchronize() async {
    await download();
  }
}
