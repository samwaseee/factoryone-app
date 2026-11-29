class ApprovalHistoryItem {
  const ApprovalHistoryItem({
    required this.id,
    required this.actorId,
    required this.actorName,
    required this.action,
    this.comment,
    required this.createdAt,
  });

  final int id;
  final int actorId;
  final String actorName;
  final String action;
  final String? comment;
  final String createdAt;

  factory ApprovalHistoryItem.fromJson(Map<String, dynamic> json) {
    return ApprovalHistoryItem(
      id: (json['id'] as num? ?? 0).toInt(),
      actorId: (json['actor_id'] as num? ?? json['actorId'] as num? ?? 0).toInt(),
      actorName: (json['actor_name'] ?? json['actorName'] ?? '').toString(),
      action: (json['action'] ?? '').toString(),
      comment: json['comment']?.toString(),
      createdAt: (json['created_at'] ?? json['createdAt'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'actor_id': actorId,
        'actor_name': actorName,
        'action': action,
        'comment': comment,
        'created_at': createdAt,
      };
}

class Approval {
  const Approval({
    required this.id,
    required this.type,
    required this.referenceId,
    required this.requesterId,
    this.approverId,
    required this.status, // pending, approved, rejected
    this.comment,
    required this.createdAt,
    this.decidedAt,
    this.requesterName,
    this.approverName,
    required this.description,
    this.history,
  });

  final int id;
  final String type;
  final int referenceId;
  final int requesterId;
  final int? approverId;
  final String status;
  final String? comment;
  final String createdAt;
  final String? decidedAt;
  final String? requesterName;
  final String? approverName;
  final String description;
  final List<ApprovalHistoryItem>? history;

  factory Approval.fromJson(Map<String, dynamic> json) {
    final rawHistory = json['history'] as List?;
    return Approval(
      id: (json['id'] as num).toInt(),
      type: (json['type'] ?? '').toString(),
      referenceId: (json['reference_id'] as num? ?? json['referenceId'] as num? ?? 0).toInt(),
      requesterId: (json['requester_id'] as num? ?? json['requesterId'] as num? ?? 0).toInt(),
      approverId: (json['approver_id'] as num? ?? json['approverId'] as num?)?.toInt(),
      status: (json['status'] ?? 'pending').toString(),
      comment: json['comment']?.toString(),
      createdAt: (json['created_at'] ?? json['createdAt'] ?? '').toString(),
      decidedAt: (json['decided_at'] ?? json['decidedAt'])?.toString(),
      requesterName: (json['requester_name'] ?? json['requesterName'])?.toString(),
      approverName: (json['approver_name'] ?? json['approverName'])?.toString(),
      description: (json['description'] ?? '').toString(),
      history: rawHistory
          ?.whereType<Map<String, dynamic>>()
          .map((e) => ApprovalHistoryItem.fromJson(e))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type,
        'reference_id': referenceId,
        'requester_id': requesterId,
        'approver_id': approverId,
        'status': status,
        'comment': comment,
        'created_at': createdAt,
        'decided_at': decidedAt,
        'requester_name': requesterName,
        'approver_name': approverName,
        'description': description,
        if (history != null) 'history': history!.map((e) => e.toJson()).toList(),
      };
}
