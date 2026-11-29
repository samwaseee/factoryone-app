import '../../approvals/models/approval.dart';

class StockTransferItem {
  const StockTransferItem({
    this.id,
    required this.productId,
    required this.quantity,
    this.sku,
    this.productName,
    this.unit,
  });

  final int? id;
  final int productId;
  final String quantity; // decimal string
  final String? sku;
  final String? productName;
  final String? unit;

  factory StockTransferItem.fromJson(Map<String, dynamic> json) {
    return StockTransferItem(
      id: (json['id'] as num?)?.toInt(),
      productId: (json['product_id'] as num).toInt(),
      quantity: json['quantity'].toString(),
      sku: json['sku']?.toString(),
      productName: json['product_name']?.toString(),
      unit: json['unit']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        if (id != null) 'id': id,
        'product_id': productId,
        'quantity': quantity,
        if (sku != null) 'sku': sku,
        if (productName != null) 'product_name': productName,
        if (unit != null) 'unit': unit,
      };
}

class StockTransferApprovalSummary {
  const StockTransferApprovalSummary({
    required this.id,
    this.approverName,
    required this.status,
    this.comment,
    this.decidedAt,
    this.history,
  });

  final int id;
  final String? approverName;
  final String status;
  final String? comment;
  final String? decidedAt;
  final List<ApprovalHistoryItem>? history;

  factory StockTransferApprovalSummary.fromJson(Map<String, dynamic> json) {
    final rawHistory = json['history'] as List?;
    return StockTransferApprovalSummary(
      id: (json['id'] as num).toInt(),
      approverName: json['approver_name']?.toString(),
      status: json['status'].toString(),
      comment: json['comment']?.toString(),
      decidedAt: json['decided_at']?.toString(),
      history: rawHistory
          ?.whereType<Map<String, dynamic>>()
          .map((e) => ApprovalHistoryItem.fromJson(e))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        if (approverName != null) 'approver_name': approverName,
        'status': status,
        if (comment != null) 'comment': comment,
        if (decidedAt != null) 'decided_at': decidedAt,
        if (history != null) 'history': history!.map((e) => e.toJson()).toList(),
      };
}

class StockTransfer {
  const StockTransfer({
    required this.id,
    required this.transferNo,
    required this.fromWarehouseId,
    required this.toWarehouseId,
    required this.status,
    this.note,
    required this.requestedBy,
    required this.createdAt,
    this.decidedAt,
    this.fromWarehouseName,
    this.toWarehouseName,
    this.requesterName,
    this.approvalId,
    this.approvalStatus,
    this.approvalComment,
    this.approvalDecidedAt,
    this.approverName,
    this.items,
    this.approval,
    this.itemCount,
  });

  final int id;
  final String transferNo;
  final int fromWarehouseId;
  final int toWarehouseId;
  final String status;
  final String? note;
  final int requestedBy;
  final String createdAt;
  final String? decidedAt;
  final String? fromWarehouseName;
  final String? toWarehouseName;
  final String? requesterName;
  final int? approvalId;
  final String? approvalStatus;
  final String? approvalComment;
  final String? approvalDecidedAt;
  final String? approverName;
  final List<StockTransferItem>? items;
  final StockTransferApprovalSummary? approval;
  final int? itemCount;

  String? get decisionComment => approval?.comment ?? approvalComment;

  factory StockTransfer.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] as List?;
    final rawApproval = json['approval'];

    return StockTransfer(
      id: (json['id'] as num).toInt(),
      transferNo: json['transfer_no'].toString(),
      fromWarehouseId: (json['from_warehouse_id'] as num).toInt(),
      toWarehouseId: (json['to_warehouse_id'] as num).toInt(),
      status: json['status'].toString(),
      note: json['note']?.toString(),
      requestedBy: (json['requested_by'] as num).toInt(),
      createdAt: json['created_at'].toString(),
      decidedAt: json['decided_at']?.toString(),
      fromWarehouseName: json['from_warehouse_name']?.toString(),
      toWarehouseName: json['to_warehouse_name']?.toString(),
      requesterName: json['requester_name']?.toString(),
      approvalId: (json['approval_id'] as num?)?.toInt(),
      approvalStatus: json['approval_status']?.toString(),
      approvalComment: json['approval_comment']?.toString(),
      approvalDecidedAt: json['approval_decided_at']?.toString(),
      approverName: json['approver_name']?.toString(),
      items: rawItems
          ?.whereType<Map<String, dynamic>>()
          .map((e) => StockTransferItem.fromJson(e))
          .toList(),
      approval: rawApproval is Map<String, dynamic>
          ? StockTransferApprovalSummary.fromJson(rawApproval)
          : null,
      itemCount: (json['item_count'] as num?)?.toInt(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'transfer_no': transferNo,
        'from_warehouse_id': fromWarehouseId,
        'to_warehouse_id': toWarehouseId,
        'status': status,
        if (note != null) 'note': note,
        'requested_by': requestedBy,
        'created_at': createdAt,
        if (decidedAt != null) 'decided_at': decidedAt,
        if (fromWarehouseName != null) 'from_warehouse_name': fromWarehouseName,
        if (toWarehouseName != null) 'to_warehouse_name': toWarehouseName,
        if (requesterName != null) 'requester_name': requesterName,
        if (approvalId != null) 'approval_id': approvalId,
        if (approvalStatus != null) 'approval_status': approvalStatus,
        if (approvalComment != null) 'approval_comment': approvalComment,
        if (approvalDecidedAt != null) 'approval_decided_at': approvalDecidedAt,
        if (approverName != null) 'approver_name': approverName,
        if (items != null) 'items': items!.map((e) => e.toJson()).toList(),
        if (approval != null) 'approval': approval!.toJson(),
        if (itemCount != null) 'item_count': itemCount,
      };
}

class StockTransferPaginatedResponse {
  const StockTransferPaginatedResponse({
    required this.items,
    required this.page,
    required this.limit,
    required this.total,
  });

  final List<StockTransfer> items;
  final int page;
  final int limit;
  final int total;
}
