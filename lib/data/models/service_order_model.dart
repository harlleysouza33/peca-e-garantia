import '../../core/utils/warranty_calculator.dart';

class ServiceOrderModel {
  const ServiceOrderModel({
    this.id,
    required this.applianceId,
    required this.serviceDate,
    required this.defectDescription,
    required this.partsReplaced,
    required this.amountCents,
    required this.noWarranty,
    required this.warrantyMonths,
    this.warrantyEndDate,
    required this.createdAt,
  });

  final int? id;
  final int applianceId;
  final String serviceDate; // YYYY-MM-DD
  final String defectDescription;
  final String partsReplaced;
  final int amountCents;
  final bool noWarranty;
  final int warrantyMonths;
  final String? warrantyEndDate; // YYYY-MM-DD or null
  final String createdAt;

  DateTime get serviceDateTime => WarrantyCalculator.parseIsoDate(serviceDate);

  DateTime? get warrantyEndDateTime =>
      WarrantyCalculator.tryParseIsoDate(warrantyEndDate);

  WarrantyStatus statusAt([DateTime? referenceDate]) {
    return WarrantyCalculator.evaluateStatus(
      noWarranty: noWarranty,
      warrantyEndDate: warrantyEndDateTime,
      referenceDate: referenceDate,
    );
  }

  ServiceOrderModel copyWith({
    int? id,
    int? applianceId,
    String? serviceDate,
    String? defectDescription,
    String? partsReplaced,
    int? amountCents,
    bool? noWarranty,
    int? warrantyMonths,
    String? warrantyEndDate,
    bool clearWarrantyEndDate = false,
    String? createdAt,
  }) {
    return ServiceOrderModel(
      id: id ?? this.id,
      applianceId: applianceId ?? this.applianceId,
      serviceDate: serviceDate ?? this.serviceDate,
      defectDescription: defectDescription ?? this.defectDescription,
      partsReplaced: partsReplaced ?? this.partsReplaced,
      amountCents: amountCents ?? this.amountCents,
      noWarranty: noWarranty ?? this.noWarranty,
      warrantyMonths: warrantyMonths ?? this.warrantyMonths,
      warrantyEndDate:
          clearWarrantyEndDate ? null : (warrantyEndDate ?? this.warrantyEndDate),
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, Object?> toMap({bool includeId = true}) {
    final map = <String, Object?>{
      'appliance_id': applianceId,
      'service_date': serviceDate,
      'defect_description': defectDescription.trim(),
      'parts_replaced': partsReplaced.trim(),
      'amount_cents': amountCents,
      'no_warranty': noWarranty ? 1 : 0,
      'warranty_months': noWarranty ? 0 : warrantyMonths,
      'warranty_end_date': noWarranty ? null : warrantyEndDate,
      'created_at': createdAt,
    };
    if (includeId && id != null) {
      map['id'] = id;
    }
    return map;
  }

  factory ServiceOrderModel.fromMap(Map<String, Object?> map) {
    final rawNoWarranty = map['no_warranty'];
    final noWarranty = rawNoWarranty is bool
        ? rawNoWarranty
        : ((rawNoWarranty as num?)?.toInt() ?? 0) == 1;
    final months = (map['warranty_months'] as num?)?.toInt() ?? 0;

    return ServiceOrderModel(
      id: (map['id'] as num?)?.toInt(),
      applianceId: (map['appliance_id'] as num).toInt(),
      serviceDate: (map['service_date'] as String).trim(),
      defectDescription: (map['defect_description'] as String?) ?? '',
      partsReplaced: (map['parts_replaced'] as String?) ?? '',
      amountCents: (map['amount_cents'] as num?)?.toInt() ?? 0,
      noWarranty: noWarranty,
      warrantyMonths: noWarranty ? 0 : months,
      warrantyEndDate: noWarranty ? null : (map['warranty_end_date'] as String?),
      createdAt: (map['created_at'] as String?) ?? DateTime.now().toIso8601String(),
    );
  }
}
