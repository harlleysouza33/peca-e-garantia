import '../../core/utils/warranty_calculator.dart';

class AppSettings {
  const AppSettings({
    this.defaultWarrantyMonths = 3,
    this.defaultNoWarranty = false,
    this.technicianName = '',
    this.technicianPhone = '',
  });

  static const String keyDefaultWarrantyMonths = 'default_warranty_months';
  static const String keyDefaultNoWarranty = 'default_no_warranty';
  static const String keyTechnicianName = 'technician_name';
  static const String keyTechnicianPhone = 'technician_phone';

  final int defaultWarrantyMonths;
  final bool defaultNoWarranty;
  final String technicianName;
  final String technicianPhone;

  AppSettings copyWith({
    int? defaultWarrantyMonths,
    bool? defaultNoWarranty,
    String? technicianName,
    String? technicianPhone,
  }) {
    return AppSettings(
      defaultWarrantyMonths: (defaultWarrantyMonths ?? this.defaultWarrantyMonths)
          .clamp(WarrantyCalculator.minMonths, WarrantyCalculator.maxMonths),
      defaultNoWarranty: defaultNoWarranty ?? this.defaultNoWarranty,
      technicianName: technicianName ?? this.technicianName,
      technicianPhone: technicianPhone ?? this.technicianPhone,
    );
  }

  Map<String, Object?> toJson() {
    return <String, Object?>{
      keyDefaultWarrantyMonths: defaultWarrantyMonths,
      keyDefaultNoWarranty: defaultNoWarranty,
      keyTechnicianName: technicianName,
      keyTechnicianPhone: technicianPhone,
    };
  }

  factory AppSettings.fromJson(Map<String, Object?> json) {
    final rawMonths = (json[keyDefaultWarrantyMonths] as num?)?.toInt() ?? 3;
    final rawNoWarranty = json[keyDefaultNoWarranty];
    final noWarranty = rawNoWarranty is bool
        ? rawNoWarranty
        : ((rawNoWarranty as num?)?.toInt() ?? 0) == 1;

    return AppSettings(
      defaultWarrantyMonths: rawMonths.clamp(
        WarrantyCalculator.minMonths,
        WarrantyCalculator.maxMonths,
      ),
      defaultNoWarranty: noWarranty,
      technicianName: (json[keyTechnicianName] as String?) ?? '',
      technicianPhone: (json[keyTechnicianPhone] as String?) ?? '',
    );
  }
}
