import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/warranty_calculator.dart';
import '../../data/models/wallet_models.dart';
import '../providers/app_state_provider.dart';
import '../widgets/app_header.dart';

class WalletScreen extends StatelessWidget {
  const WalletScreen({super.key});

  String _formatPeriodTitle(
    AppLocalizations l10n,
    WalletPeriod period,
    DateTime anchor,
  ) {
    switch (period) {
      case WalletPeriod.monthly:
        return '${l10n.monthName(anchor.month)} ${anchor.year}';
      case WalletPeriod.quarterly:
        final quarter = ((anchor.month - 1) ~/ 3) + 1;
        return l10n.quarterLabel(quarter, anchor.year);
      case WalletPeriod.semiannual:
        final semester = anchor.month <= 6 ? 1 : 2;
        return l10n.semesterLabel(semester, anchor.year);
      case WalletPeriod.annual:
        return l10n.yearLabel(anchor.year);
    }
  }

  String _periodLabel(AppLocalizations l10n, WalletPeriod period) {
    switch (period) {
      case WalletPeriod.monthly:
        return l10n.periodMonthly;
      case WalletPeriod.quarterly:
        return l10n.periodQuarterly;
      case WalletPeriod.semiannual:
        return l10n.periodSemiannual;
      case WalletPeriod.annual:
        return l10n.periodAnnual;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final appState = context.watch<AppStateProvider>();
    final period = appState.walletPeriod;
    final anchor = appState.walletAnchorDate;
    final range = appState.walletDateRange();
    final report = appState.walletReport ??
        WalletReport(
          startDate: range.start,
          endDate: range.end,
          rows: const <ClientWalletRow>[],
        );

    final periodTitle = _formatPeriodTitle(l10n, period, anchor);
    final rangeText =
        '${WarrantyCalculator.formatBrDate(range.start)} – '
        '${WarrantyCalculator.formatBrDate(range.end)}';

    return Scaffold(
      appBar: PecaGarantiaAppBar(
        subtitle: l10n.walletAppBarSubtitle,
      ),
      body: RefreshIndicator(
        onRefresh: () => context.read<AppStateProvider>().refreshWalletReport(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.center,
                      children: WalletPeriod.values.map((item) {
                        final selected = item == period;
                        return ChoiceChip(
                          label: Text(
                            _periodLabel(l10n, item),
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: selected
                                  ? Colors.white
                                  : AppColors.navyPrimary,
                            ),
                          ),
                          selected: selected,
                          selectedColor: AppColors.navyPrimary,
                          checkmarkColor: Colors.white,
                          onSelected: (_) {
                            context
                                .read<AppStateProvider>()
                                .setWalletPeriod(item);
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.scaffoldBg,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.borderLight),
                      ),
                      child: Row(
                        children: [
                          IconButton(
                            onPressed: () {
                              context
                                  .read<AppStateProvider>()
                                  .shiftWalletPeriod(-1);
                            },
                            icon: const Icon(Icons.chevron_left_rounded),
                            tooltip: l10n.previousPeriodTooltip,
                          ),
                          Expanded(
                            child: Column(
                              children: [
                                Text(
                                  periodTitle,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.navyPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  rangeText,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () {
                              context
                                  .read<AppStateProvider>()
                                  .shiftWalletPeriod(1);
                            },
                            icon: const Icon(Icons.chevron_right_rounded),
                            tooltip: l10n.nextPeriodTooltip,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _SummaryMetricTile(
                    label: l10n.walletTableCharged,
                    value: CurrencyFormatter.formatCents(
                      report.totalChargedCents,
                    ),
                    color: AppColors.navyPrimary,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _SummaryMetricTile(
                    label: l10n.walletTableExpenses,
                    value: CurrencyFormatter.formatCents(
                      report.totalExpensesCents,
                    ),
                    color: const Color(0xFFB45309),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _SummaryMetricTile(
                    label: l10n.walletTableBalance,
                    value: CurrencyFormatter.formatCents(
                      report.totalBalanceCents,
                    ),
                    color: report.totalBalanceCents < 0
                        ? const Color(0xFFDC2626)
                        : const Color(0xFF15803D),
                    highlighted: true,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (report.rows.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 36,
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.account_balance_wallet_outlined,
                        size: 52,
                        color: AppColors.navyPrimary.withValues(alpha: 0.35),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        l10n.walletEmptyTitle,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        l10n.walletEmptySubtitle,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              _WalletClientTable(
                report: report,
                onClientTap: (clientId) {
                  context
                      .read<AppStateProvider>()
                      .openClientHistoryByClientId(clientId);
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _SummaryMetricTile extends StatelessWidget {
  const _SummaryMetricTile({
    required this.label,
    required this.value,
    required this.color,
    this.highlighted = false,
  });

  final String label;
  final String value;
  final Color color;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: highlighted ? color.withValues(alpha: 0.08) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: highlighted ? color.withValues(alpha: 0.35) : AppColors.borderLight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WalletClientTable extends StatelessWidget {
  const _WalletClientTable({
    required this.report,
    required this.onClientTap,
  });

  final WalletReport report;
  final ValueChanged<int> onClientTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
            color: AppColors.navyPrimary.withValues(alpha: 0.04),
            child: Text(
              l10n.walletTapClientHint,
              style: const TextStyle(
                fontSize: 11.5,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Container(
            color: AppColors.navyPrimary,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Expanded(
                  flex: 34,
                  child: Text(
                    l10n.walletTableClient,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
                Expanded(
                  flex: 22,
                  child: Text(
                    l10n.walletTableCharged,
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
                Expanded(
                  flex: 22,
                  child: Text(
                    l10n.walletTableExpenses,
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
                Expanded(
                  flex: 22,
                  child: Text(
                    l10n.walletTableBalance,
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: report.rows.length,
            separatorBuilder: (_, _) => const Divider(),
            itemBuilder: (context, index) {
              final row = report.rows[index];
              final balanceColor = row.balanceCents < 0
                  ? const Color(0xFFDC2626)
                  : const Color(0xFF15803D);

              return InkWell(
                onTap: () => onClientTap(row.clientId),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 11,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 34,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              row.clientName,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              l10n.walletOrderCountBadge(row.orderCount),
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        flex: 22,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerRight,
                          child: Text(
                            CurrencyFormatter.formatCents(row.chargedCents),
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.navyPrimary,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        flex: 22,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerRight,
                          child: Text(
                            CurrencyFormatter.formatCents(row.expensesCents),
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFFB45309),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        flex: 22,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerRight,
                          child: Text(
                            CurrencyFormatter.formatCents(row.balanceCents),
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: balanceColor,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const Divider(thickness: 1.5),
          Container(
            color: AppColors.navyPrimary.withValues(alpha: 0.08),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: Row(
              children: [
                Expanded(
                  flex: 34,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.walletTableTotal,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          color: AppColors.navyPrimary,
                        ),
                      ),
                      Text(
                        l10n.walletOrderCountBadge(report.totalOrders),
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  flex: 22,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      CurrencyFormatter.formatCents(report.totalChargedCents),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppColors.navyPrimary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  flex: 22,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      CurrencyFormatter.formatCents(report.totalExpensesCents),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFFB45309),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  flex: 22,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      CurrencyFormatter.formatCents(report.totalBalanceCents),
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w900,
                        color: report.totalBalanceCents < 0
                            ? const Color(0xFFDC2626)
                            : const Color(0xFF15803D),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
