// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:factoryone/core/constants/app_roles.dart';
import 'package:factoryone/core/constants/role_modules.dart';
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

  group('roleModules map tests for Sales & Inventory App', () {
    test('roleModules contains map for all 7 roles', () {
      for (final role in AppRole.values) {
        expect(roleModules.containsKey(role), isTrue);
      }
    });

    test('sales_officer gets customers, orders, collections, availability, leave', () {
      final modules = roleModules[AppRole.sales_officer]!.map((m) => m.key).toList();
      expect(modules, equals(['customers', 'orders', 'collections', 'availability', 'leave']));
    });

    test('warehouse_officer gets stock, products, transfers, leave', () {
      final modules = roleModules[AppRole.warehouse_officer]!.map((m) => m.key).toList();
      expect(modules, equals(['stock', 'products', 'transfers', 'leave']));
    });

    test('manager gets all modules including transfers, approvals, leave', () {
      final modules = roleModules[AppRole.manager]!.map((m) => m.key).toList();
      expect(
        modules,
        equals(['customers', 'orders', 'collections', 'stock', 'products', 'transfers', 'approvals', 'leave']),
      );
    });

    test('admin gets all modules including transfers, approvals, users, audit', () {
      final modules = roleModules[AppRole.admin]!.map((m) => m.key).toList();
      expect(
        modules,
        equals(['customers', 'orders', 'collections', 'stock', 'products', 'transfers', 'approvals', 'users', 'audit']),
      );
    });

    test('employee gets leave, hr_officer gets approvals and leave, transporter gets empty []', () {
      expect(roleModules[AppRole.employee]!.map((m) => m.key).toList(), equals(['leave']));
      expect(roleModules[AppRole.hr_officer]!.map((m) => m.key).toList(), equals(['approvals', 'leave']));
      expect(roleModules[AppRole.transporter], isEmpty);
    });
  });
}
