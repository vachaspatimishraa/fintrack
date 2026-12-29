import 'package:fintrack/core/config/env.dart';

class BackendConfig {
  const BackendConfig._();

  static String get baseUrl => Env.apiBaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
}
