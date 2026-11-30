import 'package:flutter_test/flutter_test.dart';
import 'package:factoryone/core/constants/app_config.dart';

void main() {
  group('AppConfig resolveApiBaseUrl tests', () {
    test('empty or whitespace env falls back to Render backend URL', () {
      expect(
        resolveApiBaseUrl(envValue: ''),
        'https://factoryone-backend.onrender.com/api/v1',
      );
      expect(
        resolveApiBaseUrl(envValue: '   '),
        'https://factoryone-backend.onrender.com/api/v1',
      );
    });

    test('explicit env value wins', () {
      expect(
        resolveApiBaseUrl(envValue: 'http://localhost:3000/api/v1'),
        'http://localhost:3000/api/v1',
      );
      expect(
        resolveApiBaseUrl(envValue: 'http://10.0.2.2:3000/api/v1'),
        'http://10.0.2.2:3000/api/v1',
      );
      expect(
        resolveApiBaseUrl(envValue: 'https://custom-domain.com/api/v1'),
        'https://custom-domain.com/api/v1',
      );
    });
  });
}
