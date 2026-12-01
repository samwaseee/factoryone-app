class Customer {
  const Customer({
    required this.id,
    required this.name,
    this.phone,
    this.address,
    required this.creditLimit,
    this.isActive = true,
    this.createdBy,
    this.createdAt,
    this.totalOrdered,
    this.totalPaid,
    this.outstanding,
    this.myOutstanding,
    this.availableCredit,
  });

  final int id;
  final String name;
  final String? phone;
  final String? address;
  final String creditLimit;
  final bool isActive;
  final int? createdBy;
  final String? createdAt;
  final String? totalOrdered;
  final String? totalPaid;
  final String? outstanding;
  final String? myOutstanding;
  final String? availableCredit;

  factory Customer.fromJson(Map<String, dynamic> json) {
    String? decStr(dynamic v) => v?.toString();
    return Customer(
      id: (json['id'] as num).toInt(),
      name: (json['name'] ?? '').toString(),
      phone: json['phone']?.toString(),
      address: json['address']?.toString(),
      creditLimit: (json['credit_limit'] ?? json['creditLimit'] ?? '0.00').toString(),
      isActive: json['is_active'] ?? json['isActive'] ?? true,
      createdBy: (json['created_by'] as num?)?.toInt(),
      createdAt: json['created_at']?.toString(),
      totalOrdered: decStr(json['total_ordered']),
      totalPaid: decStr(json['total_paid']),
      outstanding: decStr(json['outstanding']),
      myOutstanding: decStr(json['my_outstanding'] ?? json['myOutstanding']),
      availableCredit: decStr(json['available_credit'] ?? json['availableCredit']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'address': address,
      'credit_limit': creditLimit,
      'is_active': isActive,
      if (createdBy != null) 'created_by': createdBy,
      if (createdAt != null) 'created_at': createdAt,
      if (totalOrdered != null) 'total_ordered': totalOrdered,
      if (totalPaid != null) 'total_paid': totalPaid,
      if (outstanding != null) 'outstanding': outstanding,
      if (myOutstanding != null) 'my_outstanding': myOutstanding,
      if (availableCredit != null) 'available_credit': availableCredit,
    };
  }

  Customer copyWith({
    int? id,
    String? name,
    String? phone,
    String? address,
    String? creditLimit,
    bool? isActive,
    int? createdBy,
    String? createdAt,
    String? totalOrdered,
    String? totalPaid,
    String? outstanding,
    String? myOutstanding,
    String? availableCredit,
  }) {
    return Customer(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      creditLimit: creditLimit ?? this.creditLimit,
      isActive: isActive ?? this.isActive,
      createdBy: createdBy ?? this.createdBy,
      createdAt: createdAt ?? this.createdAt,
      totalOrdered: totalOrdered ?? this.totalOrdered,
      totalPaid: totalPaid ?? this.totalPaid,
      outstanding: outstanding ?? this.outstanding,
      myOutstanding: myOutstanding ?? this.myOutstanding,
      availableCredit: availableCredit ?? this.availableCredit,
    );
  }
}

class CustomerPaginatedResponse {
  const CustomerPaginatedResponse({
    required this.items,
    required this.page,
    required this.limit,
    required this.total,
  });

  final List<Customer> items;
  final int page;
  final int limit;
  final int total;
}
