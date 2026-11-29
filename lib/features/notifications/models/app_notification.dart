class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.isRead,
    required this.createdAt,
  });

  final int id;
  final String title;
  final String body;
  final bool isRead;
  final String createdAt;

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: (json['id'] as num).toInt(),
      title: (json['title'] ?? '').toString(),
      body: (json['body'] ?? '').toString(),
      isRead: json['is_read'] ?? json['isRead'] ?? false,
      createdAt: (json['created_at'] ?? json['createdAt'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'body': body,
        'is_read': isRead,
        'created_at': createdAt,
      };
}

class NotificationPaginatedResponse {
  const NotificationPaginatedResponse({
    required this.items,
    required this.page,
    required this.limit,
    required this.total,
  });

  final List<AppNotification> items;
  final int page;
  final int limit;
  final int total;
}
