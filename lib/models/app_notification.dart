enum NotificationType {
  lowStock('low_stock'),
  outOfStock('out_of_stock'),
  saleVoid('sale_void'),
  printFailed('print_failed');

  const NotificationType(this.key);
  final String key;

  static NotificationType fromKey(String key) => values.firstWhere(
    (t) => t.key == key,
    orElse: () => NotificationType.lowStock,
  );
}

class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.createdAt,
    this.targetId,
    this.readAt,
  });

  final String id;
  final NotificationType type;
  final String title;
  final String body;
  final String? targetId; // id produk atau transaksi
  final DateTime createdAt;
  final DateTime? readAt;

  bool get isRead => readAt != null;

  factory AppNotification.fromMap(Map<String, Object?> map) {
    final read = map['read_at'] as String?;

    return AppNotification(
      id: map['id'] as String,
      type: NotificationType.fromKey(map['type'] as String),
      title: map['title'] as String,
      body: map['body'] as String,
      targetId: map['target_id'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String).toLocal(),
      readAt: read == null ? null : DateTime.parse(read).toLocal(),
    );
  }
}
