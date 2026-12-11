enum WarrantyStatus {
  active,
  expired,
  none,
}

class WarrantyCalculator {
  WarrantyCalculator._();

  static const int minMonths = 1;
  static const int maxMonths = 24;

  /// Normalizes a [DateTime] to calendar date only (year, month, day).
  static DateTime dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  /// Calculates the warranty end date according to SDD rules:
  /// - If [noWarranty] is true, returns null.
  /// - Otherwise adds [warrantyMonths] (clamped to 1..24) to [serviceDate].
  /// - If the start day does not exist in the target month (e.g., 31/01 + 1m),
  ///   clamps to the last valid day of the target month (28/02 or 29/02).
  static DateTime? calculateEndDate(
    DateTime serviceDate, {
    required int warrantyMonths,
    required bool noWarranty,
  }) {
    if (noWarranty) {
      return null;
    }

    final monthsToAdd = warrantyMonths.clamp(minMonths, maxMonths);
    final totalMonths = (serviceDate.year * 12 + (serviceDate.month - 1)) +
        monthsToAdd;
    final targetYear = totalMonths ~/ 12;
    final targetMonth = (totalMonths % 12) + 1;
    final maxDayInTargetMonth = daysInMonth(targetYear, targetMonth);
    final targetDay = serviceDate.day > maxDayInTargetMonth
        ? maxDayInTargetMonth
        : serviceDate.day;

    return DateTime(targetYear, targetMonth, targetDay);
  }

  /// Returns the number of days in [month] (1..12) of [year].
  static int daysInMonth(int year, int month) {
    // Day 0 of the following month is the last day of [month].
    return DateTime(year, month + 1, 0).day;
  }

  /// Evaluates the warranty status against [referenceDate] (defaults to today).
  static WarrantyStatus evaluateStatus({
    required bool noWarranty,
    required DateTime? warrantyEndDate,
    DateTime? referenceDate,
  }) {
    if (noWarranty || warrantyEndDate == null) {
      return WarrantyStatus.none;
    }
    final today = dateOnly(referenceDate ?? DateTime.now());
    final end = dateOnly(warrantyEndDate);
    if (!end.isBefore(today)) {
      return WarrantyStatus.active;
    }
    return WarrantyStatus.expired;
  }

  /// Human-readable status label for UI badges.
  static String statusLabel({
    required bool noWarranty,
    required DateTime? warrantyEndDate,
    DateTime? referenceDate,
  }) {
    final status = evaluateStatus(
      noWarranty: noWarranty,
      warrantyEndDate: warrantyEndDate,
      referenceDate: referenceDate,
    );
    switch (status) {
      case WarrantyStatus.none:
        return 'Sem garantia';
      case WarrantyStatus.active:
        return 'Na garantia até ${formatBrDate(warrantyEndDate!)}';
      case WarrantyStatus.expired:
        return 'Garantia vencida (${formatBrDate(warrantyEndDate!)})';
    }
  }

  /// Short label for compact tables.
  static String compactStatusLabel({
    required bool noWarranty,
    required DateTime? warrantyEndDate,
    DateTime? referenceDate,
  }) {
    final status = evaluateStatus(
      noWarranty: noWarranty,
      warrantyEndDate: warrantyEndDate,
      referenceDate: referenceDate,
    );
    switch (status) {
      case WarrantyStatus.none:
        return 'Sem garantia';
      case WarrantyStatus.active:
        return 'Até ${formatBrDate(warrantyEndDate!)}';
      case WarrantyStatus.expired:
        return 'Vencida';
    }
  }

  /// Formats a [DateTime] as `YYYY-MM-DD` for SQLite storage.
  static String formatIsoDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Parses `YYYY-MM-DD` into a local calendar [DateTime].
  static DateTime parseIsoDate(String isoDate) {
    final parts = isoDate.trim().split('-');
    if (parts.length != 3) {
      throw FormatException('Data ISO inválida: $isoDate');
    }
    return DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
  }

  /// Parses nullable `YYYY-MM-DD`.
  static DateTime? tryParseIsoDate(String? isoDate) {
    if (isoDate == null || isoDate.trim().isEmpty) {
      return null;
    }
    try {
      return parseIsoDate(isoDate);
    } catch (_) {
      return null;
    }
  }

  /// Formats a [DateTime] as `DD/MM/AAAA`.
  static String formatBrDate(DateTime date) {
    final d = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    final y = date.year.toString().padLeft(4, '0');
    return '$d/$m/$y';
  }
}
