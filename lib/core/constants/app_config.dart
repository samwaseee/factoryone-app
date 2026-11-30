import 'package:flutter/foundation.dart';

const String kDemoPassword = 'Demo@123';
const String kDefaultApiBaseUrl = 'https://factoryone-backend.onrender.com/api/v1';

String resolveApiBaseUrl({String envValue = ''}) {
  final trimmed = envValue.trim();
  if (trimmed.isNotEmpty) return trimmed;
  return kDefaultApiBaseUrl;
}

abstract final class AppConfig {
  static String get apiBaseUrl => resolveApiBaseUrl(
        envValue: const String.fromEnvironment('API_BASE_URL'),
      );

  static bool get showDemoAccounts =>
      kDebugMode || apiBaseUrl.contains('localhost') || apiBaseUrl.contains('10.0.2.2');
}
