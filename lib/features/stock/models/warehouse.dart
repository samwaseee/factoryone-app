class Warehouse {
  const Warehouse({
    required this.id,
    required this.name,
    this.location,
    this.isActive = true,
  });

  final int id;
  final String name;
  final String? location;
  final bool isActive;

  factory Warehouse.fromJson(Map<String, dynamic> json) {
    return Warehouse(
      id: (json['id'] as num).toInt(),
      name: (json['name'] ?? '').toString(),
      location: json['location']?.toString(),
      isActive: json['is_active'] ?? json['isActive'] ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'location': location,
        'is_active': isActive,
      };
}
