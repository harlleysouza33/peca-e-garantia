import '../../core/l10n/app_localizations.dart';
import '../../core/utils/warranty_calculator.dart';

class AppSettings {
  const AppSettings({
    this.defaultWarrantyMonths = 3,
    this.defaultNoWarranty = false,
    this.technicianName = '',
    this.technicianPhone = '',
    this.languageCode = 'pt',
  });

  static const String keyDefaultWarrantyMonths = 'default_warranty_months';
  static const String keyDefaultNoWarranty = 'default_no_warranty';
  static const String keyTechnicianName = 'technician_name';
  static const String keyTechnicianPhone = 'technician_phone';
  static const String keyLanguageCode = 'language_code';

  final int defaultWarrantyMonths;
  final bool defaultNoWarranty;
  final String technicianName;
  final String technicianPhone;
  final String languageCode;

  AppLanguage get language => AppLanguage.fromCode(languageCode);

  AppSettings copyWith({
    int? defaultWarrantyMonths,
    bool? defaultNoWarranty,
    String? technicianName,
    String? technicianPhone,
    String? languageCode,
  }) {
    return AppSettings(
      defaultWarrantyMonths: (defaultWarrantyMonths ?? this.defaultWarrantyMonths)
          .clamp(WarrantyCalculator.minMonths, WarrantyCalculator.maxMonths),
      defaultNoWarranty: defaultNoWarranty ?? this.defaultNoWarranty,
      technicianName: technicianName ?? this.technicianName,
      technicianPhone: technicianPhone ?? this.technicianPhone,
      languageCode: AppLanguage.fromCode(languageCode ?? this.languageCode).code,
    );
  }

  Map<String, Object?> toJson() {
    return <String, Object?>{
      keyDefaultWarrantyMonths: defaultWarrantyMonths,
      keyDefaultNoWarranty: defaultNoWarranty,
      keyTechnicianName: technicianName,
      keyTechnicianPhone: technicianPhone,
      keyLanguageCode: language.code,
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
      languageCode: AppLanguage.fromCode(json[keyLanguageCode] as String?).code,
    );
  }
}
