class ExpenseModel {
  const ExpenseModel({
    this.id,
    this.serviceOrderId,
    required this.description,
    required this.amountCents,
  });

  final int? id;
  final int? serviceOrderId;
  final String description;
  final int amountCents;

  ExpenseModel copyWith({
    int? id,
    int? serviceOrderId,
    String? description,
    int? amountCents,
  }) {
    return ExpenseModel(
      id: id ?? this.id,
      serviceOrderId: serviceOrderId ?? this.serviceOrderId,
      description: description ?? this.description,
      amountCents: amountCents ?? this.amountCents,
    );
  }

  Map<String, Object?> toMap({bool includeId = true}) {
    final map = <String, Object?>{
      'service_order_id': serviceOrderId,
      'description': description.trim(),
      'amount_cents': amountCents,
    };
    if (includeId && id != null) {
      map['id'] = id;
    }
    return map;
  }

  factory ExpenseModel.fromMap(Map<String, Object?> map) {
    return ExpenseModel(
      id: (map['id'] as num?)?.toInt(),
      serviceOrderId: (map['service_order_id'] as num?)?.toInt(),
      description: (map['description'] as String?)?.trim() ?? '',
      amountCents: (map['amount_cents'] as num?)?.toInt() ?? 0,
    );
  }
}
