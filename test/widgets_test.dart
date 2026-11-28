// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:factoryone/core/theme/app_theme.dart';
import 'package:factoryone/core/widgets/status_chip.dart';

void main() {
  group('Widget & Theme Tests', () {
    testWidgets('StatusChip renders correct labels for availability statuses', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                StatusChip(status: 'in_stock'),
                StatusChip(status: 'low'),
                StatusChip(status: 'out_of_stock'),
              ],
            ),
          ),
        ),
      );

      expect(find.text('In stock'), findsOneWidget);
      expect(find.text('Low stock'), findsOneWidget);
      expect(find.text('Out of stock'), findsOneWidget);
    });

    test('light theme uses Material 3', () {
      expect(AppTheme.light.useMaterial3, isTrue);
    });
  });
}
