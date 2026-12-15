import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/warranty_calculator.dart';

class WarrantyBadge extends StatelessWidget {
  const WarrantyBadge({
    super.key,
    required this.noWarranty,
    required this.warrantyEndDate,
    this.compact = false,
    this.referenceDate,
  });

  final bool noWarranty;
  final DateTime? warrantyEndDate;
  final bool compact;
  final DateTime? referenceDate;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final status = WarrantyCalculator.evaluateStatus(
      noWarranty: noWarranty,
      warrantyEndDate: warrantyEndDate,
      referenceDate: referenceDate,
    );
    final label = compact
        ? l10n.warrantyCompactStatusLabel(
            noWarranty: noWarranty,
            warrantyEndDate: warrantyEndDate,
            referenceDate: referenceDate,
          )
        : l10n.warrantyStatusLabel(
            noWarranty: noWarranty,
            warrantyEndDate: warrantyEndDate,
            referenceDate: referenceDate,
          );

    final (Color bg, Color border, Color fg, IconData icon) = switch (status) {
      WarrantyStatus.active => (
          AppColors.warrantyActiveBg,
          AppColors.warrantyActiveBorder,
          AppColors.warrantyActiveText,
          Icons.verified_outlined,
        ),
      WarrantyStatus.expired => (
          AppColors.warrantyExpiredBg,
          AppColors.warrantyExpiredBorder,
          AppColors.warrantyExpiredText,
          Icons.history_toggle_off,
        ),
      WarrantyStatus.none => (
          AppColors.warrantyNoneBg,
          AppColors.warrantyNoneBorder,
          AppColors.warrantyNoneText,
          Icons.remove_circle_outline,
        ),
    };

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 4 : 5,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: compact ? 13 : 15, color: fg),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: fg,
                fontSize: compact ? 11.5 : 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
