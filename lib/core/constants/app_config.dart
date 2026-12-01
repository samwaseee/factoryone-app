import 'package:flutter/foundation.dart';

const String kDefaultDemoPassword = 'dragonarmy666';
const String kDemoPassword = String.fromEnvironment('DEMO_PASSWORD', defaultValue: kDefaultDemoPassword);
const String kDefaultApiBaseUrl = 'https://factoryone-backend.onrender.com/api/v1';

/// Resolves the API base URL. An explicit --dart-define always wins;
/// otherwise the deployed backend is used in both debug and release.
String resolveApiBaseUrl({
  required bool isRelease,
  required String envValue,
  bool isAndroid = true,
}) {
  final trimmed = envValue.trim();
  if (trimmed.isNotEmpty) return trimmed;
  return kDefaultApiBaseUrl;
}

/// Pure function to determine whether demo accounts should be shown.
bool resolveShowDemoAccounts({
  required bool isRelease,
  required String baseUrl,
  required String envValue,
}) => envValue.isNotEmpty;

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
    envValue: kDemoPassword,
  );
}
