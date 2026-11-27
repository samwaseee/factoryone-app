import '../../../core/constants/app_config.dart';
import '../../../core/constants/app_roles.dart';

class User {
  const User({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.departmentId,
    this.managerId,
  });

  final String id;
  final String name;
  final String email;
  final AppRole role;
  final String? departmentId;
  final String? managerId;

  factory User.fromJson(Map<String, dynamic> json) {
    final roleRaw = json['role']?.toString();
    final role = AppRole.fromBackend(roleRaw);
    if (role == null) {
      throw FormatException('Unknown or missing user role: ${json['role']}');
    }

    return User(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      role: role,
      departmentId: (json['departmentId'] ?? json['department_id'])?.toString(),
      managerId: (json['managerId'] ?? json['manager_id'])?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'role': role.backendValue,
      'departmentId': departmentId,
      'managerId': managerId,
    };
  }

  User copyWith({
    String? id,
    String? name,
    String? email,
    AppRole? role,
    String? departmentId,
    String? managerId,
  }) {
    return User(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      departmentId: departmentId ?? this.departmentId,
      managerId: managerId ?? this.managerId,
    );
  }
}

class DemoAccount {
  const DemoAccount({
    required this.role,
    required this.email,
    required this.password,
    required this.name,
  });

  final AppRole role;
  final String email;
  final String password;
  final String name;

  factory DemoAccount.fromJson(Map<String, dynamic> json) {
    final roleRaw = json['role']?.toString();
    final role = AppRole.fromBackend(roleRaw);
    if (role == null) {
      throw FormatException('Unknown or missing demo account role: ${json['role']}');
    }

    final rawPassword = (json['password'] ?? '').toString().trim();
    return DemoAccount(
      role: role,
      email: (json['email'] ?? '').toString(),
      password: rawPassword.isNotEmpty ? rawPassword : kDemoPassword,
      name: (json['name'] ?? json['label'] ?? role.displayName).toString(),
    );
  }
}
