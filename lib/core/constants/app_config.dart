import 'package:flutter/foundation.dart';

const String kDemoPassword = 'Demo@123';

abstract final class AppConfig {
  static String get apiBaseUrl {
    const fromEnv = String.fromEnvironment('API_BASE_URL');
    if (fromEnv.isNotEmpty) return fromEnv;

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:3000/api/v1';
    }
    return 'http://localhost:3000/api/v1';
  }

  static bool get showDemoAccounts =>
      kDebugMode || apiBaseUrl.contains('localhost') || apiBaseUrl.contains('10.0.2.2');
}
