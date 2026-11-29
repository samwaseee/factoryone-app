import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../core/api/api_client.dart';

class HealthRepository {
  HealthRepository({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient.instance;

  final ApiClient _apiClient;

  Future<bool> checkHealth() async {
    try {
      final response = await _apiClient.dio.get<Map<String, dynamic>>(
        '/health',
        options: Options(extra: {'skipAuth': true}),
      );
      if (response.statusCode == 200) {
        final data = response.data;
        if (data is Map<String, dynamic>) {
          final isSuccess = data['success'] == true;
          final status = data['data'] is Map<String, dynamic>
              ? data['data']['status']
              : null;
          return isSuccess && status == 'ok';
        }
      }
      return false;
    } catch (e) {
      debugPrint('Health check failed: $e');
      return false;
    }
  }
}
