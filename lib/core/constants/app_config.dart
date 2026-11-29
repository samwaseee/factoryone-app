import 'package:flutter/foundation.dart';

const String kDemoPassword = 'Demo@123';

/// Pure function to resolve apiBaseUrl given release mode, platform info, and environment value.
String resolveApiBaseUrl({
  required bool isRelease,
  required String envValue,
  bool isAndroid = true,
}) {
  final trimmed = envValue.trim();
  if (trimmed.isNotEmpty) return trimmed;
  if (isRelease) return '';

  if (isAndroid) {
    return 'http://10.0.2.2:3000/api/v1';
  }
  return 'http://localhost:3000/api/v1';
}

/// Pure function to determine whether demo accounts should be shown.
bool resolveShowDemoAccounts({
  required bool isRelease,
  required String baseUrl,
  required String envValue,
}) {
  if (!isRelease) return true;
  return baseUrl.contains('localhost') || baseUrl.contains('10.0.2.2');
}

abstract final class AppConfig {
  static String get apiBaseUrl => resolveApiBaseUrl(
        isRelease: kReleaseMode,
        envValue: const String.fromEnvironment('API_BASE_URL'),
        isAndroid: !kIsWeb && defaultTargetPlatform == TargetPlatform.android,
      );

  static bool get isApiBaseUrlMissing => apiBaseUrl.trim().isEmpty;

  static bool get showDemoAccounts => resolveShowDemoAccounts(
        isRelease: kReleaseMode,
        baseUrl: apiBaseUrl,
        envValue: const String.fromEnvironment('API_BASE_URL'),
      );
}

