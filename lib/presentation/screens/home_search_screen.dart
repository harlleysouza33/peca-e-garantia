import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/warranty_calculator.dart';
import '../../data/models/service_order_view.dart';
import '../providers/app_state_provider.dart';
import '../widgets/app_header.dart';
import '../widgets/warranty_badge.dart';

class HomeSearchScreen extends StatefulWidget {
  const HomeSearchScreen({super.key});

  @override
  State<HomeSearchScreen> createState() => _HomeSearchScreenState();
}

class _HomeSearchScreenState extends State<HomeSearchScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _syncSearchController(String providerQuery) {
    if (_searchController.text != providerQuery) {
      _searchController.value = TextEditingValue(
        text: providerQuery,
        selection: TextSelection.collapsed(offset: providerQuery.length),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final appState = context.watch<AppStateProvider>();
    _syncSearchController(appState.searchQuery);

    final orders = appState.orders;
    final isSearching = appState.isSearching;

    final subtitleText = isSearching
        ? l10n.searchResultsCount(orders.length)
        : l10n.showingRecentOrders;

    return Scaffold(
      appBar: const PecaGarantiaAppBar(),
      body: Column(
        children: [
          Container(
            color: AppColors.navyPrimary,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            child: TextField(
              controller: _searchController,
              onChanged: (value) {
                context.read<AppStateProvider>().updateSearchQuery(value);
              },
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: l10n.searchHint,
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: AppColors.navyPrimary,
                ),
                suffixIcon: isSearching
                    ? IconButton(
                        onPressed: () {
                          _searchController.clear();
                          context.read<AppStateProvider>().updateSearchQuery('');
                        },
                        icon: const Icon(Icons.close_rounded),
                        tooltip: l10n.clearFilterTooltip,
                      )
                    : null,
                fillColor: Colors.white,
                filled: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: AppColors.goldAccent,
                    width: 1.8,
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                Icon(
                  isSearching
                      ? Icons.filter_list_rounded
                      : Icons.schedule_rounded,
                  size: 16,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    subtitleText,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: appState.isLoading && !appState.isInitialized
                ? const Center(child: CircularProgressIndicator())
                : orders.isEmpty
                    ? _EmptyOrdersView(
                        isSearching: isSearching,
                        onClearSearch: () {
                          _searchController.clear();
                          context.read<AppStateProvider>().updateSearchQuery('');
                        },
                        onCreateFirst: () {
                          context.read<AppStateProvider>().startNewOrder();
                        },
                      )
                    : RefreshIndicator(
                        onRefresh: () =>
                            context.read<AppStateProvider>().refreshOrders(),
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 92),
                          itemCount: orders.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final item = orders[index];
                            return _OrderSummaryCard(
                              orderView: item,
                              onTap: () {
                                context
                                    .read<AppStateProvider>()
                                    .openClientHistory(item);
                              },
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          context.read<AppStateProvider>().startNewOrder();
        },
        icon: const Icon(Icons.add_rounded),
        label: Text(
          l10n.fabNewOrder,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

class _OrderSummaryCard extends StatelessWidget {
  const _OrderSummaryCard({
    required this.orderView,
    required this.onTap,
  });

  final ServiceOrderView orderView;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final client = orderView.client;
    final appliance = orderView.appliance;
    final order = orderView.order;

    final phone = client.phone?.trim() ?? '';
    final address = client.address?.trim() ?? '';
    final parts = order.partsReplaced.trim();
    final applianceDisplay = l10n.formatApplianceDisplay(
      appliance.type,
      appliance.brandModel,
    );

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      client.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    CurrencyFormatter.formatCents(order.amountCents),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.navyPrimary,
                    ),
                  ),
                ],
              ),
              if (phone.isNotEmpty || address.isNotEmpty) ...[
                const SizedBox(height: 5),
                Wrap(
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    if (phone.isNotEmpty)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.phone_outlined,
                            size: 14,
                            color: AppColors.textSecondary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            phone,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    if (address.isNotEmpty)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            size: 14,
                            color: AppColors.textSecondary,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              address,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(
                    Icons.build_circle_outlined,
                    size: 16,
                    color: AppColors.tealAccent,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      applianceDisplay,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    WarrantyCalculator.formatBrDate(order.serviceDateTime),
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              if (parts.isNotEmpty) ...[
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.scaffoldBg,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    l10n.partsReplacedPrefix(parts),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: WarrantyBadge(
                        noWarranty: order.noWarranty,
                        warrantyEndDate: order.warrantyEndDateTime,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyOrdersView extends StatelessWidget {
  const _EmptyOrdersView({
    required this.isSearching,
    required this.onClearSearch,
    required this.onCreateFirst,
  });

  final bool isSearching;
  final VoidCallback onClearSearch;
  final VoidCallback onCreateFirst;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isSearching
                  ? Icons.search_off_rounded
                  : Icons.assignment_outlined,
              size: 56,
              color: AppColors.navyPrimary.withValues(alpha: 0.35),
            ),
            const SizedBox(height: 14),
            Text(
              isSearching ? l10n.emptySearchTitle : l10n.emptyOrdersTitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              isSearching ? l10n.emptySearchSubtitle : l10n.emptyOrdersSubtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 18),
            if (isSearching)
              OutlinedButton.icon(
                onPressed: onClearSearch,
                icon: const Icon(Icons.clear_rounded),
                label: Text(l10n.clearSearchButton),
              )
            else
              FilledButton.icon(
                onPressed: onCreateFirst,
                icon: const Icon(Icons.add_rounded),
                label: Text(l10n.registerFirstOrderButton),
              ),
          ],
        ),
      ),
    );
  }
}
