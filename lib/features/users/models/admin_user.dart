import '../../../core/constants/app_roles.dart';

class AdminUser {
  const AdminUser({
    required this.id,
    this.employeeId,
    required this.name,
    required this.email,
    this.phone,
    this.role,
    required this.status,
    this.signupNote,
    this.managerId,
    this.rejectionReason,
    required this.createdAt,
    this.approvedAt,
  });

  final int id;
  final String? employeeId;
  final String name;
  final String email;
  final String? phone;
  final AppRole? role;
  final String status; // pending | active | rejected | disabled
  final String? signupNote;
  final int? managerId;
  final String? rejectionReason;
  final String createdAt;
  final String? approvedAt;

  factory AdminUser.fromJson(Map<String, dynamic> json) {
    final roleRaw = json['role']?.toString();
    final roleParsed = AppRole.fromBackend(roleRaw);

    return AdminUser(
      id: (json['id'] as num? ?? 0).toInt(),
      employeeId: json['employee_id']?.toString() ?? json['employeeId']?.toString(),
      name: (json['name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      phone: json['phone']?.toString(),
      role: roleParsed,
      status: (json['status'] ?? 'pending').toString(),
      signupNote: json['signup_note']?.toString() ?? json['note']?.toString(),
      managerId: (json['manager_id'] as num? ?? json['managerId'] as num?)?.toInt(),
      rejectionReason: json['rejection_reason']?.toString(),
      createdAt: (json['created_at'] ?? json['createdAt'] ?? '').toString(),
      approvedAt: json['approved_at']?.toString() ?? json['approvedAt']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'employee_id': employeeId,
        'name': name,
        'email': email,
        'phone': phone,
        'role': role?.backendValue,
        'status': status,
        'signup_note': signupNote,
        'manager_id': managerId,
        'rejection_reason': rejectionReason,
        'created_at': createdAt,
        'approved_at': approvedAt,
      };
}

class AdminUserPaginatedResponse {
  const AdminUserPaginatedResponse({
    required this.items,
    required this.page,
    required this.limit,
    required this.total,
  });

  final List<AdminUser> items;
  final int page;
  final int limit;
  final int total;
}
