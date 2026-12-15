import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';

/// Standardized AppBar displaying `[Ícone] Peça & Garantia` across all main
/// screens as required by the SDD.
class PecaGarantiaAppBar extends StatelessWidget implements PreferredSizeWidget {
  const PecaGarantiaAppBar({
    super.key,
    this.subtitle,
    this.actions,
  });

  final String? subtitle;
  final List<Widget>? actions;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return AppBar(
      titleSpacing: 16,
      title: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(7),
            child: Image.asset(
              'assets/images/app_icon.png',
              height: 30,
              width: 30,
              fit: BoxFit.cover,
              semanticLabel: l10n.appIconSemantic,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l10n.appTitle,
                  overflow: TextOverflow.ellipsis,
                ),
                if (subtitle != null && subtitle!.isNotEmpty)
                  Text(
                    subtitle!,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w400,
                      color: Colors.white.withValues(alpha: 0.78),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      actions: actions,
    );
  }
}
