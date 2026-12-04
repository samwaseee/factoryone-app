class AdminUsersOverview {
  const AdminUsersOverview({
    required this.active,
    required this.pending,
    required this.rejected,
    required this.disabled,
    required this.activeByRole,
  });

  final int active;
  final int pending;
  final int rejected;
  final int disabled;
  final Map<String, int> activeByRole;

  factory AdminUsersOverview.fromJson(Map<String, dynamic> json) {
    final rawByRole = json['active_by_role'] as Map? ?? json['activeByRole'] as Map? ?? {};
    final activeByRole = rawByRole.map((k, v) => MapEntry(k.toString(), (v as num? ?? 0).toInt()));

    return AdminUsersOverview(
      active: (json['active'] as num? ?? 0).toInt(),
      pending: (json['pending'] as num? ?? 0).toInt(),
      rejected: (json['rejected'] as num? ?? 0).toInt(),
      disabled: (json['disabled'] as num? ?? 0).toInt(),
      activeByRole: activeByRole,
    );
  }
}

class AdminPendingPreviewItem {
  const AdminPendingPreviewItem({
    required this.id,
    required this.name,
    required this.createdAt,
    this.signupNote,
  });

  final int id;
  final String name;
  final String createdAt;
  final String? signupNote;

  factory AdminPendingPreviewItem.fromJson(Map<String, dynamic> json) {
    return AdminPendingPreviewItem(
      id: (json['id'] as num? ?? 0).toInt(),
      name: (json['name'] ?? '').toString(),
      createdAt: (json['created_at'] ?? json['createdAt'] ?? '').toString(),
      signupNote: json['signup_note']?.toString() ?? json['signupNote']?.toString(),
    );
  }
}

class AdminActivityToday {
  const AdminActivityToday({
    required this.logins,
    required this.failedLogins,
    required this.signups,
    required this.ordersCreated,
    required this.paymentsRecorded,
    required this.stockMovements,
  });

  final int logins;
  final int failedLogins;
  final int signups;
  final int ordersCreated;
  final int paymentsRecorded;
  final int stockMovements;

  factory AdminActivityToday.fromJson(Map<String, dynamic> json) {
    return AdminActivityToday(
      logins: (json['logins'] as num? ?? 0).toInt(),
      failedLogins: (json['failed_logins'] as num? ?? json['failedLogins'] as num? ?? 0).toInt(),
      signups: (json['signups'] as num? ?? 0).toInt(),
      ordersCreated: (json['orders_created'] as num? ?? json['ordersCreated'] as num? ?? 0).toInt(),
      paymentsRecorded: (json['payments_recorded'] as num? ?? json['paymentsRecorded'] as num? ?? 0).toInt(),
      stockMovements: (json['stock_movements'] as num? ?? json['stockMovements'] as num? ?? 0).toInt(),
    );
  }
}

class AdminRecentAuditItem {
  const AdminRecentAuditItem({
    required this.id,
    required this.action,
    this.actorName,
    this.actorEmployeeId,
    this.entityType,
    this.entityId,
    required this.createdAt,
    this.summary,
  });

  final int id;
  final String action;
  final String? actorName;
  final String? actorEmployeeId;
  final String? entityType;
  final String? entityId;
  final String createdAt;
  final String? summary;

  factory AdminRecentAuditItem.fromJson(Map<String, dynamic> json) {
    return AdminRecentAuditItem(
      id: (json['id'] as num? ?? 0).toInt(),
      action: (json['action'] ?? '').toString(),
      actorName: json['actor_name']?.toString() ?? json['actorName']?.toString(),
      actorEmployeeId: json['actor_employee_id']?.toString() ?? json['actorEmployeeId']?.toString(),
      entityType: json['entity_type']?.toString() ?? json['entityType']?.toString(),
      entityId: json['entity_id']?.toString() ?? json['entityId']?.toString(),
      createdAt: (json['created_at'] ?? json['createdAt'] ?? '').toString(),
      summary: json['summary']?.toString(),
    );
  }
}

class AdminOverview {
  const AdminOverview({
    this.generatedAt,
    required this.users,
    required this.pendingPreview,
    required this.activityToday,
    required this.failedLogins24h,
    required this.recentAudit,
  });

  final String? generatedAt;
  final AdminUsersOverview users;
  final List<AdminPendingPreviewItem> pendingPreview;
  final AdminActivityToday activityToday;
  final int failedLogins24h;
  final List<AdminRecentAuditItem> recentAudit;

  factory AdminOverview.fromJson(Map<String, dynamic> json) {
    final rawPending = json['pending_preview'] as List? ?? json['pendingPreview'] as List? ?? [];
    final pendingPreview = rawPending
        .whereType<Map<String, dynamic>>()
        .map((e) => AdminPendingPreviewItem.fromJson(e))
        .toList();

    final rawAudit = json['recent_audit'] as List? ?? json['recentAudit'] as List? ?? [];
    final recentAudit = rawAudit
        .whereType<Map<String, dynamic>>()
        .map((e) => AdminRecentAuditItem.fromJson(e))
        .toList();

    return AdminOverview(
      generatedAt: json['generated_at']?.toString() ?? json['generatedAt']?.toString(),
      users: json['users'] is Map<String, dynamic>
          ? AdminUsersOverview.fromJson(json['users'] as Map<String, dynamic>)
          : const AdminUsersOverview(active: 0, pending: 0, rejected: 0, disabled: 0, activeByRole: {}),
      pendingPreview: pendingPreview,
      activityToday: json['activity_today'] is Map<String, dynamic>
          ? AdminActivityToday.fromJson(json['activity_today'] as Map<String, dynamic>)
          : const AdminActivityToday(logins: 0, failedLogins: 0, signups: 0, ordersCreated: 0, paymentsRecorded: 0, stockMovements: 0),
      failedLogins24h: (json['failed_logins_24h'] as num? ?? json['failedLogins24h'] as num? ?? 0).toInt(),
      recentAudit: recentAudit,
    );
  }
}
