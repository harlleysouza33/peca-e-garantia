class ClientModel {
  const ClientModel({
    this.id,
    required this.name,
    this.phone,
    this.address,
    required this.createdAt,
  });

  final int? id;
  final String name;
  final String? phone;
  final String? address;
  final String createdAt;

  ClientModel copyWith({
    int? id,
    String? name,
    String? phone,
    String? address,
    String? createdAt,
  }) {
    return ClientModel(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, Object?> toMap({bool includeId = true}) {
    final map = <String, Object?>{
      'name': name,
      'phone': _emptyToNull(phone),
      'address': _emptyToNull(address),
      'created_at': createdAt,
    };
    if (includeId && id != null) {
      map['id'] = id;
    }
    return map;
  }

  factory ClientModel.fromMap(Map<String, Object?> map) {
    return ClientModel(
      id: (map['id'] as num?)?.toInt(),
      name: (map['name'] as String?)?.trim() ?? '',
      phone: map['phone'] as String?,
      address: map['address'] as String?,
      createdAt: (map['created_at'] as String?) ?? DateTime.now().toIso8601String(),
    );
  }

  static String? _emptyToNull(String? value) {
    final trimmed = value?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }
}
