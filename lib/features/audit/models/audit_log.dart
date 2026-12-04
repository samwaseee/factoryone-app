class AuditLog {
  const AuditLog({
    required this.id,
    required this.action,
    this.entityType,
    this.entityId,
    this.metadata,
    required this.createdAt,
    this.actorName,
    this.actorEmployeeId,
  });

  final int id;
  final String action;
  final String? entityType;
  final String? entityId;
  final Map<String, dynamic>? metadata;
  final String createdAt;
  final String? actorName;
  final String? actorEmployeeId;

  String get formattedAction {
    switch (action) {
      case 'user.register':
        return 'Sign-up requested';
      case 'user.approve':
        return 'User approved';
      case 'user.reject':
        return 'User rejected';
      case 'user.update_role':
        return 'Role changed';
      case 'user.disable':
        return 'User disabled';
      case 'user.enable':
        return 'User enabled';
      case 'auth.login':
        return 'Login';
      case 'auth.login_failed':
        return 'Login failed';
      default:
        final cleaned = action.replaceAll('.', ' ').replaceAll('_', ' ').toLowerCase();
        if (cleaned.isEmpty) return action;
        return cleaned[0].toUpperCase() + cleaned.substring(1);
    }
  }

  String get metadataSummary {
    if (metadata == null || metadata!.isEmpty) return '';
    final parts = <String>[];
    metadata!.forEach((key, value) {
      final lowerKey = key.toLowerCase();
      // Never show password-like values
      if (lowerKey.contains('password') || lowerKey.contains('secret') || lowerKey.contains('token')) {
        return;
      }
      parts.add('$key: $value');
    });
    return parts.join(' • ');
  }

  factory AuditLog.fromJson(Map<String, dynamic> json) {
    return AuditLog(
      id: (json['id'] as num? ?? 0).toInt(),
      action: (json['action'] ?? '').toString(),
      entityType: json['entity_type']?.toString() ?? json['entityType']?.toString(),
      entityId: json['entity_id']?.toString() ?? json['entityId']?.toString(),
      metadata: json['metadata'] is Map<String, dynamic>
          ? json['metadata'] as Map<String, dynamic>
          : null,
      createdAt: (json['created_at'] ?? json['createdAt'] ?? '').toString(),
      actorName: json['actor_name']?.toString() ?? json['actorName']?.toString(),
      actorEmployeeId: json['actor_employee_id']?.toString() ?? json['actorEmployeeId']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'action': action,
        'entity_type': entityType,
        'entity_id': entityId,
        'metadata': metadata,
        'created_at': createdAt,
        'actor_name': actorName,
        'actor_employee_id': actorEmployeeId,
      };
}

class AuditLogPaginatedResponse {
  const AuditLogPaginatedResponse({
    required this.items,
    required this.page,
    required this.limit,
    required this.total,
  });

  final List<AuditLog> items;
  final int page;
  final int limit;
  final int total;
}
