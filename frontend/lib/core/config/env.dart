import 'package:fintrack/core/config/environment.dart';

class Env {
  const Env._();

  static String get apiBaseUrl => Environment.apiBaseUrl;
  static String get googleWebClientId => Environment.googleWebClientId;
  static String get googleIosClientId => Environment.googleIosClientId;
}
