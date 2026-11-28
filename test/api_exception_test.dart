import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:factoryone/core/api/api_exception.dart';

void main() {
  group('ApiException Tests', () {
    test('ApiException.fromDioException maps 409 response envelope with message and data', () {
      final dioEx = DioException(
        requestOptions: RequestOptions(path: '/sales-orders/1/confirm'),
        response: Response(
          requestOptions: RequestOptions(path: '/sales-orders/1/confirm'),
          statusCode: 409,
          data: {
            'success': false,
            'data': {
              'shortages': [
                {'product_id': 1, 'product_name': 'TMT Bar 10mm', 'requested': '20.000', 'available': '12.000'}
              ]
            },
            'message': 'Insufficient stock for sales order'
          },
        ),
      );

      final apiEx = ApiException.fromDioException(dioEx);
      expect(apiEx.statusCode, 409);
      expect(apiEx.message, 'Insufficient stock for sales order');
      expect(apiEx.data, isNotNull);
      final shortages = (apiEx.data as Map<String, dynamic>)['shortages'] as List;
      expect(shortages.length, 1);
    });

    test('ApiException.fromDioException maps DioException with no response to clean message', () {
      final dioEx = DioException(
        requestOptions: RequestOptions(path: '/test'),
        message: 'Connection failed',
      );

      final apiEx = ApiException.fromDioException(dioEx);
      expect(apiEx.statusCode, isNull);
      expect(apiEx.message, 'Connection failed');
    });
  });
}
