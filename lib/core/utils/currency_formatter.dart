import 'package:intl/intl.dart';

class CurrencyFormatter {
  CurrencyFormatter._();

  static final NumberFormat _brDecimalFormat = NumberFormat('#,##0.00', 'pt_BR');

  /// Formats integer [cents] as `R$ 1.250,50`.
  static String formatCents(int cents) {
    return 'R\$ ${formatValueOnly(cents)}';
  }

  /// Formats integer [cents] as `1.250,50` (without `R$` prefix).
  static String formatValueOnly(int cents) {
    final value = cents / 100.0;
    return _brDecimalFormat.format(value);
  }

  /// Parses user-entered currency text (e.g., `250`, `250,50`, `1.250,50`,
  /// `R$ 150,00`, `250.50`) into integer cents.
  /// Returns 0 for empty or invalid input.
  static int parseToCents(String rawInput) {
    final cleaned = rawInput
        .replaceAll('R\$', '')
        .replaceAll(' ', '')
        .trim();
    if (cleaned.isEmpty) {
      return 0;
    }

    String normalized;
    final hasComma = cleaned.contains(',');
    final hasDot = cleaned.contains('.');

    if (hasComma && hasDot) {
      // Determine which separator is decimal by last occurrence.
      if (cleaned.lastIndexOf(',') > cleaned.lastIndexOf('.')) {
        // Brazilian format: 1.250,50
        normalized = cleaned.replaceAll('.', '').replaceAll(',', '.');
      } else {
        // US format: 1,250.50
        normalized = cleaned.replaceAll(',', '');
      }
    } else if (hasComma) {
      normalized = cleaned.replaceAll(',', '.');
    } else if (hasDot) {
      // Check if dot is thousands separator (e.g. 1.200) or decimal (e.g. 12.50)
      final parts = cleaned.split('.');
      if (parts.length == 2 && parts[1].length <= 2) {
        normalized = cleaned;
      } else {
        normalized = cleaned.replaceAll('.', '');
      }
    } else {
      normalized = cleaned;
    }

    final parsed = double.tryParse(normalized);
    if (parsed == null || parsed.isNaN || parsed.isInfinite || parsed < 0) {
      return 0;
    }
    return (parsed * 100).round();
  }
}
