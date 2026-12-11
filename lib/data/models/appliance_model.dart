class ApplianceModel {
  const ApplianceModel({
    this.id,
    required this.clientId,
    required this.type,
    this.brandModel,
    this.notes,
  });

  final int? id;
  final int clientId;
  final String type;
  final String? brandModel;
  final String? notes;

  String get displayName {
    final brand = brandModel?.trim() ?? '';
    return brand.isEmpty ? type : '$type - $brand';
  }

  ApplianceModel copyWith({
    int? id,
    int? clientId,
    String? type,
    String? brandModel,
    String? notes,
  }) {
    return ApplianceModel(
      id: id ?? this.id,
      clientId: clientId ?? this.clientId,
      type: type ?? this.type,
      brandModel: brandModel ?? this.brandModel,
      notes: notes ?? this.notes,
    );
  }

  Map<String, Object?> toMap({bool includeId = true}) {
    final map = <String, Object?>{
      'client_id': clientId,
      'type': type.trim(),
      'brand_model': _emptyToNull(brandModel),
      'notes': _emptyToNull(notes),
    };
    if (includeId && id != null) {
      map['id'] = id;
    }
    return map;
  }

  factory ApplianceModel.fromMap(Map<String, Object?> map) {
    return ApplianceModel(
      id: (map['id'] as num?)?.toInt(),
      clientId: (map['client_id'] as num).toInt(),
      type: (map['type'] as String?)?.trim() ?? '',
      brandModel: map['brand_model'] as String?,
      notes: map['notes'] as String?,
    );
  }

  static String? _emptyToNull(String? value) {
    final trimmed = value?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }
}
