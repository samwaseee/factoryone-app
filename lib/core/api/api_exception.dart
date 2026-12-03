import 'package:dio/dio.dart';

class ApiException implements Exception {
  const ApiException({
    this.statusCode,
    required this.message,
    this.code,
    this.data,
  });

  final int? statusCode;
  final String message;
  final String? code;
  final dynamic data;

  @override
  String toString() => message;

  static ApiException fromDioException(dynamic error) {
    if (error is ApiException) return error;

    if (error is DioException) {
      final statusCode = error.response?.statusCode;
      final resData = error.response?.data;

      if (resData is Map<String, dynamic>) {
        final message = resData['message']?.toString() ??
            error.message ??
            'An error occurred. Please try again.';
        final code = resData['code']?.toString();
        final data = resData['data'];
        return ApiException(
          statusCode: statusCode,
          message: message,
          code: code,
          data: data,
        );
      }

      return ApiException(
        statusCode: statusCode,
        message: error.message ?? 'Network connection error.',
      );
    }

    return ApiException(
      message: error.toString().replaceAll('Exception: ', ''),
    );
  }
}
