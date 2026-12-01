class LeaveRequest {
  const LeaveRequest({
    required this.id,
    this.userId,
    required this.type,
    required this.fromDate,
    required this.toDate,
    required this.reason,
    required this.status,
    this.createdAt,
  });

  final int id;
  final int? userId;
  final String type; // 'annual', 'sick', 'casual', 'unpaid'
  final String fromDate; // 'YYYY-MM-DD'
  final String toDate; // 'YYYY-MM-DD'
  final String reason;
  final String status; // 'pending', 'approved', 'rejected', 'cancelled'
  final String? createdAt;

  factory LeaveRequest.fromJson(Map<String, dynamic> json) {
    return LeaveRequest(
      id: (json['id'] as num).toInt(),
      userId: (json['user_id'] as num? ?? json['userId'] as num?)?.toInt(),
      type: (json['type'] ?? 'annual').toString(),
      fromDate: (json['from_date'] ?? json['fromDate'] ?? '').toString(),
      toDate: (json['to_date'] ?? json['toDate'] ?? '').toString(),
      reason: (json['reason'] ?? '').toString(),
      status: (json['status'] ?? 'pending').toString(),
      createdAt: (json['created_at'] ?? json['createdAt'])?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        if (userId != null) 'user_id': userId,
        'type': type,
        'from_date': fromDate,
        'to_date': toDate,
        'reason': reason,
        'status': status,
        if (createdAt != null) 'created_at': createdAt,
      };

  String get formattedType {
    if (type.isEmpty) return 'Leave';
    return '${type[0].toUpperCase()}${type.substring(1).toLowerCase()} Leave';
  }
}
