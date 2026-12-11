import 'currency_formatter.dart';
import 'warranty_calculator.dart';

class WhatsAppReceiptFormatter {
  WhatsAppReceiptFormatter._();

  /// Formats a clean WhatsApp service summary according to SDD section 5.2.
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
  }) {
    final buffer = StringBuffer();
    buffer.writeln('*RESUMO DE ATENDIMENTO*');

    final trimmedPhone = (clientPhone ?? '').trim();
    if (trimmedPhone.isNotEmpty) {
      buffer.writeln('Cliente: ${clientName.trim()} ($trimmedPhone)');
    } else {
      buffer.writeln('Cliente: ${clientName.trim()}');
    }

    final trimmedBrand = (applianceBrandModel ?? '').trim();
    if (trimmedBrand.isNotEmpty) {
      buffer.writeln('Aparelho: ${applianceType.trim()} - $trimmedBrand');
    } else {
      buffer.writeln('Aparelho: ${applianceType.trim()}');
    }

    buffer.writeln('Data: ${WarrantyCalculator.formatBrDate(serviceDate)}');
    buffer.writeln('Defeito: ${defectDescription.trim()}');

    final trimmedParts = partsReplaced.trim();
    if (trimmedParts.isNotEmpty) {
      buffer.writeln('Peças trocadas: $trimmedParts');
    }

    buffer.writeln('Valor: ${CurrencyFormatter.formatCents(amountCents)}');

    if (noWarranty || warrantyEndDate == null) {
      buffer.write('Garantia: Sem garantia');
    } else {
      final monthLabel = warrantyMonths == 1 ? 'mês' : 'meses';
      buffer.write(
        'Garantia: $warrantyMonths $monthLabel - válida até '
        '${WarrantyCalculator.formatBrDate(warrantyEndDate)}',
      );
    }

    final techName = technicianName.trim();
    final techPhone = technicianPhone.trim();
    if (techName.isNotEmpty || techPhone.isNotEmpty) {
      buffer.writeln();
      buffer.writeln();
      if (techName.isNotEmpty && techPhone.isNotEmpty) {
        buffer.write('Técnico: $techName • $techPhone');
      } else if (techName.isNotEmpty) {
        buffer.write('Técnico: $techName');
      } else {
        buffer.write('Técnico: $techPhone');
      }
    }

    return buffer.toString();
  }
}
