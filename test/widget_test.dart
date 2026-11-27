import 'package:factoryone/core/constants/app_roles.dart';
import 'package:factoryone/core/constants/role_modules.dart';
import 'package:factoryone/core/theme/app_theme.dart';
import 'package:factoryone/features/auth/models/user.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppRole parsing tests', () {
    test('backend role strings map to AppRole for all 7 roles', () {
      expect(AppRole.fromBackend('employee'), AppRole.employee);
      expect(AppRole.fromBackend('MANAGER'), AppRole.manager);
      expect(AppRole.fromBackend('hr_officer'), AppRole.hr_officer);
      expect(AppRole.fromBackend(' Warehouse_Officer '), AppRole.warehouse_officer);
      expect(AppRole.fromBackend('SALES_OFFICER'), AppRole.sales_officer);
      expect(AppRole.fromBackend('transporter'), AppRole.transporter);
      expect(AppRole.fromBackend('admin'), AppRole.admin);
    });

    test('unknown or null backend values return null', () {
      expect(AppRole.fromBackend('unknown'), isNull);
      expect(AppRole.fromBackend('operator'), isNull);
      expect(AppRole.fromBackend('supervisor'), isNull);
      expect(AppRole.fromBackend(''), isNull);
      expect(AppRole.fromBackend(null), isNull);
    });
  });

  group('User & DemoAccount JSON parsing tests', () {
    test('User.fromJson parses valid roles and field alias snake_case/camelCase', () {
      final jsonCamel = {
        'id': 'usr_1',
        'name': 'John Doe',
        'email': 'john@factory.com',
        'role': 'manager',
        'departmentId': 'dept_100',
        'managerId': 'mgrp_200',
      };
      final userCamel = User.fromJson(jsonCamel);
      expect(userCamel.role, AppRole.manager);
      expect(userCamel.departmentId, 'dept_100');
      expect(userCamel.managerId, 'mgrp_200');

      final jsonSnake = {
        'id': 'usr_2',
        'name': 'Jane Smith',
        'email': 'jane@factory.com',
        'role': 'hr_officer',
        'department_id': 'dept_300',
        'manager_id': 'mgrp_400',
      };
      final userSnake = User.fromJson(jsonSnake);
      expect(userSnake.role, AppRole.hr_officer);
      expect(userSnake.departmentId, 'dept_300');
      expect(userSnake.managerId, 'mgrp_400');
    });

    test('User.fromJson throws FormatException for unknown or missing role', () {
      expect(
        () => User.fromJson({'id': '1', 'name': 'Test', 'email': 't@f.com', 'role': 'unknown'}),
        throwsA(isA<FormatException>()),
      );
      expect(
        () => User.fromJson({'id': '1', 'name': 'Test', 'email': 't@f.com'}),
        throwsA(isA<FormatException>()),
      );
    });

    test('DemoAccount.fromJson throws FormatException for unknown or missing role', () {
      expect(
        () => DemoAccount.fromJson({'email': 'd@f.com', 'role': 'invalid_role'}),
        throwsA(isA<FormatException>()),
      );
    });
  });

  group('roleModules map tests', () {
    test('roleModules contains definitions for all 7 roles', () {
      for (final role in AppRole.values) {
        expect(roleModules.containsKey(role), isTrue, reason: 'Missing module map for $role');
      }
    });

    test('employee gets attendance and leave', () {
      final modules = roleModules[AppRole.employee]!.map((m) => m.key).toList();
      expect(modules, equals(['attendance', 'leave']));
    });

    test('manager gets attendance, leave, approvals, reports', () {
      final modules = roleModules[AppRole.manager]!.map((m) => m.key).toList();
      expect(modules, equals(['attendance', 'leave', 'approvals', 'reports']));
    });

    test('hr_officer gets attendance, leave, approvals, reports', () {
      final modules = roleModules[AppRole.hr_officer]!.map((m) => m.key).toList();
      expect(modules, equals(['attendance', 'leave', 'approvals', 'reports']));
    });

    test('warehouse_officer gets attendance, leave, inventory', () {
      final modules = roleModules[AppRole.warehouse_officer]!.map((m) => m.key).toList();
      expect(modules, equals(['attendance', 'leave', 'inventory']));
    });

    test('sales_officer gets attendance, leave, sales', () {
      final modules = roleModules[AppRole.sales_officer]!.map((m) => m.key).toList();
      expect(modules, equals(['attendance', 'leave', 'sales']));
    });

    test('transporter gets attendance, leave, transport', () {
      final modules = roleModules[AppRole.transporter]!.map((m) => m.key).toList();
      expect(modules, equals(['attendance', 'leave', 'transport']));
    });

    test('admin gets all 7 modules', () {
      final modules = roleModules[AppRole.admin]!.map((m) => m.key).toList();
      expect(
        modules,
        equals(['attendance', 'leave', 'approvals', 'transport', 'inventory', 'sales', 'reports']),
      );
    });
  });

  test('light theme uses Material 3', () {
    expect(AppTheme.light.useMaterial3, isTrue);
  });
}
