import '../l10n/app_localizations.dart';
import 'currency_formatter.dart';
import 'warranty_calculator.dart';

class WhatsAppReceiptFormatter {
  WhatsAppReceiptFormatter._();

  /// Formats a clean WhatsApp service summary according to SDD section 5.2,
  /// localized to [l10n] (defaults to Portuguese).
  /// Empty optional values (phone, brand/model, parts replaced, technician
  /// signature) are automatically omitted to keep the receipt clean.
  static String format({
    required String clientName,
    String? clientPhone,
    required String applianceType,
    String? applianceBrandModel,
    required DateTime serviceDate,
    required String defectDescription,
    required String partsReplaced,
    required int amountCents,
    required bool noWarranty,
    required int warrantyMonths,
    required DateTime? warrantyEndDate,
    String technicianName = '',
    String technicianPhone = '',
    AppLocalizations l10n = AppLocalizations.pt,
  }) {
    final buffer = StringBuffer();
    buffer.writeln(l10n.receiptHeader);

    final trimmedPhone = (clientPhone ?? '').trim();
    if (trimmedPhone.isNotEmpty) {
      buffer.writeln(
        '${l10n.receiptClient}: ${clientName.trim()} ($trimmedPhone)',
      );
    } else {
      buffer.writeln('${l10n.receiptClient}: ${clientName.trim()}');
    }

    final localizedType = l10n.translateApplianceType(applianceType.trim());
    final trimmedBrand = (applianceBrandModel ?? '').trim();
    if (trimmedBrand.isNotEmpty) {
      buffer.writeln('${l10n.receiptAppliance}: $localizedType - $trimmedBrand');
    } else {
      buffer.writeln('${l10n.receiptAppliance}: $localizedType');
    }

    buffer.writeln(
      '${l10n.receiptDate}: ${WarrantyCalculator.formatBrDate(serviceDate)}',
    );
    buffer.writeln('${l10n.receiptDefect}: ${defectDescription.trim()}');

    final trimmedParts = partsReplaced.trim();
    if (trimmedParts.isNotEmpty) {
      buffer.writeln('${l10n.receiptParts}: $trimmedParts');
    }

    buffer.writeln(
      '${l10n.receiptValue}: ${CurrencyFormatter.formatCents(amountCents)}',
    );

    if (noWarranty || warrantyEndDate == null) {
      buffer.write('${l10n.receiptWarranty}: ${l10n.noWarrantyLabel}');
    } else {
      final formattedEnd = WarrantyCalculator.formatBrDate(warrantyEndDate);
      buffer.write(
        '${l10n.receiptWarranty}: '
        '${l10n.receiptWarrantyValidUntil(warrantyMonths, formattedEnd)}',
      );
    }

    final techName = technicianName.trim();
    final techPhone = technicianPhone.trim();
    if (techName.isNotEmpty || techPhone.isNotEmpty) {
      buffer.writeln();
      buffer.writeln();
      if (techName.isNotEmpty && techPhone.isNotEmpty) {
        buffer.write('${l10n.receiptTechnician}: $techName • $techPhone');
      } else if (techName.isNotEmpty) {
        buffer.write('${l10n.receiptTechnician}: $techName');
      } else {
        buffer.write('${l10n.receiptTechnician}: $techPhone');
      }
    }

    return buffer.toString();
  }
}
