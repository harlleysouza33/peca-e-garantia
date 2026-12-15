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
import '../widgets/whatsapp_preview_sheet.dart';
import 'edit_order_screen.dart';

class ClientHistoryScreen extends StatefulWidget {
  const ClientHistoryScreen({super.key});

  @override
  State<ClientHistoryScreen> createState() => _ClientHistoryScreenState();
}

class _ClientHistoryScreenState extends State<ClientHistoryScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToTop() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> _showServiceDetails(
    BuildContext context,
    ServiceOrderView orderView,
  ) async {
    context.read<AppStateProvider>().selectHistoryOrder(orderView);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => _ServiceDetailsModal(
        orderView: orderView,
        onEdit: () {
          Navigator.of(sheetContext).pop();
          _openEditOrder(context, orderView);
        },
        onWhatsApp: () {
          Navigator.of(sheetContext).pop();
          final receipt = context
              .read<AppStateProvider>()
              .formatWhatsAppReceipt(orderView);
          WhatsAppPreviewSheet.show(context, receiptText: receipt);
        },
      ),
    );
  }

  Future<void> _openEditOrder(
    BuildContext context,
    ServiceOrderView orderView,
  ) async {
    final l10n = context.l10n;
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => EditOrderScreen(orderView: orderView),
      ),
    );
    if (saved == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.orderUpdatedSuccess)),
      );
    }
  }

  Future<void> _confirmDeleteOrder(
    BuildContext context,
    ServiceOrderView orderView,
  ) async {
    final l10n = context.l10n;
    final dateStr = WarrantyCalculator.formatBrDate(
      orderView.order.serviceDateTime,
    );
    final applianceDisplay = l10n.formatApplianceDisplay(
      orderView.appliance.type,
      orderView.appliance.brandModel,
    );

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(l10n.deleteOrderDialogTitle),
          content: Text(
            l10n.deleteOrderDialogMessage(dateStr, applianceDisplay),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFDC2626),
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.delete),
            ),
          ],
        );
      },
    );

    if (confirmed == true && context.mounted) {
      await context.read<AppStateProvider>().deleteOrder(orderView.orderId);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.orderDeletedSuccess)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final appState = context.watch<AppStateProvider>();
    final selectedOrder = appState.selectedOrder;
    final historyOrders = appState.clientHistoryOrders;

    return Scaffold(
      appBar: PecaGarantiaAppBar(
        subtitle: l10n.historyAppBarSubtitle,
      ),
      body: selectedOrder == null
          ? _EmptyHistoryState(
              onGoSearch: () => context.read<AppStateProvider>().setTabIndex(0),
              onNewOrder: () => context.read<AppStateProvider>().startNewOrder(),
            )
          : ListView(
              controller: _scrollController,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              children: [
                _SelectedOrderDetailCard(
                  orderView: selectedOrder,
                  onWhatsAppPressed: () {
                    final receipt =
                        appState.formatWhatsAppReceipt(selectedOrder);
                    WhatsAppPreviewSheet.show(
                      context,
                      receiptText: receipt,
                    );
                  },
                  onNewOrderForClient: () {
                    context.read<AppStateProvider>().startNewOrder(
                          client: selectedOrder.client,
                          appliance: selectedOrder.appliance,
                        );
                  },
                  onEditOrder: () => _openEditOrder(context, selectedOrder),
                  onDeleteOrder: () =>
                      _confirmDeleteOrder(context, selectedOrder),
                ),
                const SizedBox(height: 18),
                _ClientServicesTable(
                  orders: historyOrders,
                  selectedOrderId: selectedOrder.orderId,
                  onSelectOrder: (item) {
                    context.read<AppStateProvider>().selectHistoryOrder(item);
                    _scrollToTop();
                  },
                  onViewDetails: (item) => _showServiceDetails(context, item),
                  onEditOrder: (item) => _openEditOrder(context, item),
                  onDeleteOrder: (item) => _confirmDeleteOrder(context, item),
                ),
              ],
            ),
    );
  }
}

class _SelectedOrderDetailCard extends StatelessWidget {
  const _SelectedOrderDetailCard({
    required this.orderView,
    required this.onWhatsAppPressed,
    required this.onNewOrderForClient,
    required this.onEditOrder,
    required this.onDeleteOrder,
  });

  final ServiceOrderView orderView;
  final VoidCallback onWhatsAppPressed;
  final VoidCallback onNewOrderForClient;
  final VoidCallback onEditOrder;
  final VoidCallback onDeleteOrder;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final client = orderView.client;
    final appliance = orderView.appliance;
    final order = orderView.order;

    final phone = client.phone?.trim() ?? '';
    final address = client.address?.trim() ?? '';
    final notes = appliance.notes?.trim() ?? '';
    final parts = order.partsReplaced.trim();

    final applianceDisplay = l10n.formatApplianceDisplay(
      appliance.type,
      appliance.brandModel,
    );
    final warrantyDurationLabel = l10n.warrantyDurationSummary(
      order.noWarranty,
      order.warrantyMonths,
    );

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.navyPrimary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.assignment_turned_in_outlined,
                    color: AppColors.navyPrimary,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        client.name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if (phone.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            const Icon(
                              Icons.phone_outlined,
                              size: 14,
                              color: AppColors.textSecondary,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              phone,
                              style: const TextStyle(
                                fontSize: 13.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (address.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Padding(
                              padding: EdgeInsets.only(top: 2),
                              child: Icon(
                                Icons.location_on_outlined,
                                size: 14,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                address,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      onPressed: onEditOrder,
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(
                        Icons.edit_outlined,
                        color: AppColors.navyPrimary,
                      ),
                      tooltip: l10n.editThisOrderTooltip,
                    ),
                    IconButton(
                      onPressed: onDeleteOrder,
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: AppColors.textSecondary,
                      ),
                      tooltip: l10n.deleteThisOrderTooltip,
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 14),
            const Divider(),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(
                  Icons.kitchen_outlined,
                  size: 18,
                  color: AppColors.tealAccent,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    applianceDisplay,
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            if (notes.isNotEmpty) ...[
              const SizedBox(height: 4),
              Padding(
                padding: const EdgeInsets.only(left: 26),
                child: Text(
                  l10n.notesPrefix(notes),
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _InfoPill(
                  icon: Icons.calendar_today_outlined,
                  label: l10n.datePillLabel(
                    WarrantyCalculator.formatBrDate(order.serviceDateTime),
                  ),
                ),
                _InfoPill(
                  icon: Icons.payments_outlined,
                  label: CurrencyFormatter.formatCents(order.amountCents),
                  highlighted: true,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                WarrantyBadge(
                  noWarranty: order.noWarranty,
                  warrantyEndDate: order.warrantyEndDateTime,
                ),
                Text(
                  '($warrantyDurationLabel)',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _DetailTextBlock(
              title: l10n.defectTitle,
              content: order.defectDescription,
              icon: Icons.report_problem_outlined,
            ),
            const SizedBox(height: 10),
            _DetailTextBlock(
              title: l10n.partsLabel,
              content: parts.isEmpty ? l10n.noPartsInformed : parts,
              icon: Icons.handyman_outlined,
              isMuted: parts.isEmpty,
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.scaffoldBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.borderLight),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.trending_up_rounded,
                        size: 16,
                        color: AppColors.navyPrimary,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          l10n.sectionProfit,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: AppColors.navyPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (orderView.expenses.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    ...orderView.expenses.map(
                      (e) => Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                '• ${e.description}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                            Text(
                              CurrencyFormatter.formatCents(e.amountCents),
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFFB45309),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 6),
                      child: Divider(),
                    ),
                  ] else
                    const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.totalValueLabel,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Text(
                        CurrencyFormatter.formatCents(order.amountCents),
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.navyPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.expensesTotalLabel,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Text(
                        '- ${CurrencyFormatter.formatCents(orderView.totalExpensesCents)}',
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFB45309),
                        ),
                      ),
                    ],
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 6),
                    child: Divider(),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.balanceLabel,
                          style: const TextStyle(
                            fontSize: 14,
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Text(
                        CurrencyFormatter.formatCents(orderView.profitCents),
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: orderView.profitCents < 0
                              ? const Color(0xFFDC2626)
                              : const Color(0xFF15803D),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onWhatsAppPressed,
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF15803D),
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 48),
              ),
              icon: const Icon(Icons.chat_outlined, size: 20),
              label: Text(l10n.sendWhatsAppSummaryButton),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: onNewOrderForClient,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 46),
              ),
              icon: const Icon(Icons.add_circle_outline_rounded, size: 20),
              label: Text(l10n.newOrderForClientButton),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  const _InfoPill({
    required this.icon,
    required this.label,
    this.highlighted = false,
  });

  final IconData icon;
  final String label;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: highlighted
            ? AppColors.navyPrimary.withValues(alpha: 0.08)
            : AppColors.scaffoldBg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 15,
            color: highlighted ? AppColors.navyPrimary : AppColors.textSecondary,
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: highlighted ? FontWeight.w800 : FontWeight.w600,
              color: highlighted ? AppColors.navyPrimary : AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailTextBlock extends StatelessWidget {
  const _DetailTextBlock({
    required this.title,
    required this.content,
    required this.icon,
    this.isMuted = false,
  });

  final String title;
  final String content;
  final IconData icon;
  final bool isMuted;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.scaffoldBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: AppColors.navyPrimary),
              const SizedBox(width: 6),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.navyPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            content,
            style: TextStyle(
              fontSize: 14,
              height: 1.4,
              color: isMuted ? AppColors.textSecondary : AppColors.textPrimary,
              fontStyle: isMuted ? FontStyle.italic : FontStyle.normal,
            ),
          ),
        ],
      ),
    );
  }
}

class _ClientServicesTable extends StatelessWidget {
  const _ClientServicesTable({
    required this.orders,
    required this.selectedOrderId,
    required this.onSelectOrder,
    required this.onViewDetails,
    required this.onEditOrder,
    required this.onDeleteOrder,
  });

  final List<ServiceOrderView> orders;
  final int selectedOrderId;
  final ValueChanged<ServiceOrderView> onSelectOrder;
  final ValueChanged<ServiceOrderView> onViewDetails;
  final ValueChanged<ServiceOrderView> onEditOrder;
  final ValueChanged<ServiceOrderView> onDeleteOrder;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
            color: AppColors.navyPrimary.withValues(alpha: 0.05),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.clientServicesHeader(orders.length),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navyPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  l10n.clientServicesHint,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const Divider(),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: orders.length,
            separatorBuilder: (_, _) => const Divider(),
            itemBuilder: (context, index) {
              final item = orders[index];
              final isSelected = item.orderId == selectedOrderId;
              final partsSummary = item.order.partsReplaced.trim().isEmpty
                  ? item.order.defectDescription.trim()
                  : item.order.partsReplaced.trim();
              final applianceDisplay = l10n.formatApplianceDisplay(
                item.appliance.type,
                item.appliance.brandModel,
              );

              return InkWell(
                onTap: () => onSelectOrder(item),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.navyPrimary.withValues(alpha: 0.09)
                        : Colors.white,
                    border: Border(
                      left: BorderSide(
                        color: isSelected
                            ? AppColors.navyPrimary
                            : Colors.transparent,
                        width: 4,
                      ),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            WarrantyCalculator.formatBrDate(
                              item.order.serviceDateTime,
                            ),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: isSelected
                                  ? AppColors.navyPrimary
                                  : AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              applianceDisplay,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            l10n.profitCompactLabel(
                              CurrencyFormatter.formatCents(item.profitCents),
                            ),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: item.profitCents < 0
                                  ? const Color(0xFFDC2626)
                                  : const Color(0xFF15803D),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              partsSummary,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          WarrantyBadge(
                            noWarranty: item.order.noWarranty,
                            warrantyEndDate: item.order.warrantyEndDateTime,
                            compact: true,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton.icon(
                            onPressed: () => onViewDetails(item),
                            style: TextButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              foregroundColor: AppColors.tealAccent,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                            ),
                            icon: const Icon(
                              Icons.visibility_outlined,
                              size: 17,
                            ),
                            label: Text(
                              l10n.detailsAction,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () => onEditOrder(item),
                            visualDensity: VisualDensity.compact,
                            constraints: const BoxConstraints(
                              minWidth: 34,
                              minHeight: 34,
                            ),
                            padding: EdgeInsets.zero,
                            icon: const Icon(
                              Icons.edit_outlined,
                              size: 19,
                              color: AppColors.navyPrimary,
                            ),
                            tooltip: l10n.edit,
                          ),
                          IconButton(
                            onPressed: () => onDeleteOrder(item),
                            visualDensity: VisualDensity.compact,
                            constraints: const BoxConstraints(
                              minWidth: 34,
                              minHeight: 34,
                            ),
                            padding: EdgeInsets.zero,
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              size: 19,
                              color: AppColors.textSecondary,
                            ),
                            tooltip: l10n.delete,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ServiceDetailsModal extends StatelessWidget {
  const _ServiceDetailsModal({
    required this.orderView,
    required this.onEdit,
    required this.onWhatsApp,
  });

  final ServiceOrderView orderView;
  final VoidCallback onEdit;
  final VoidCallback onWhatsApp;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final order = orderView.order;
    final appliance = orderView.appliance;
    final notes = appliance.notes?.trim() ?? '';
    final parts = order.partsReplaced.trim();
    final applianceDisplay = l10n.formatApplianceDisplay(
      appliance.type,
      appliance.brandModel,
    );

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.78,
      minChildSize: 0.45,
      maxChildSize: 0.94,
      builder: (_, scrollController) {
        return Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
              child: Row(
                children: [
                  const Icon(
                    Icons.assignment_outlined,
                    color: AppColors.navyPrimary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.serviceDetailsModalTitle,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: AppColors.navyPrimary,
                          ),
                        ),
                        Text(
                          '${orderView.client.name} • '
                          '${WarrantyCalculator.formatBrDate(order.serviceDateTime)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                    tooltip: l10n.close,
                  ),
                ],
              ),
            ),
            const Divider(),
            Expanded(
              child: ListView(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.kitchen_outlined,
                        size: 18,
                        color: AppColors.tealAccent,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          applianceDisplay,
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (notes.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Padding(
                      padding: const EdgeInsets.only(left: 26),
                      child: Text(
                        l10n.notesPrefix(notes),
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _InfoPill(
                        icon: Icons.calendar_today_outlined,
                        label: l10n.datePillLabel(
                          WarrantyCalculator.formatBrDate(
                            order.serviceDateTime,
                          ),
                        ),
                      ),
                      WarrantyBadge(
                        noWarranty: order.noWarranty,
                        warrantyEndDate: order.warrantyEndDateTime,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _DetailTextBlock(
                    title: l10n.defectTitle,
                    content: order.defectDescription,
                    icon: Icons.report_problem_outlined,
                  ),
                  const SizedBox(height: 10),
                  _DetailTextBlock(
                    title: l10n.partsLabel,
                    content: parts.isEmpty ? l10n.noPartsInformed : parts,
                    icon: Icons.handyman_outlined,
                    isMuted: parts.isEmpty,
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.scaffoldBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.borderLight),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.trending_up_rounded,
                              size: 16,
                              color: AppColors.navyPrimary,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                l10n.sectionProfit,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.navyPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (orderView.expenses.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          ...orderView.expenses.map(
                            (e) => Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '• ${e.description}',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    CurrencyFormatter.formatCents(
                                      e.amountCents,
                                    ),
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFFB45309),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 6),
                            child: Divider(),
                          ),
                        ] else
                          const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                l10n.totalValueLabel,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Text(
                              CurrencyFormatter.formatCents(order.amountCents),
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.navyPrimary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                l10n.expensesTotalLabel,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Text(
                              '- ${CurrencyFormatter.formatCents(orderView.totalExpensesCents)}',
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFFB45309),
                              ),
                            ),
                          ],
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 6),
                          child: Divider(),
                        ),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                l10n.balanceLabel,
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            Text(
                              CurrencyFormatter.formatCents(
                                orderView.profitCents,
                              ),
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                                color: orderView.profitCents < 0
                                    ? const Color(0xFFDC2626)
                                    : const Color(0xFF15803D),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: onEdit,
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          label: Text(l10n.edit),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF15803D),
                            foregroundColor: Colors.white,
                          ),
                          onPressed: onWhatsApp,
                          icon: const Icon(Icons.chat_outlined, size: 18),
                          label: const Text('WhatsApp'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _EmptyHistoryState extends StatelessWidget {
  const _EmptyHistoryState({
    required this.onGoSearch,
    required this.onNewOrder,
  });

  final VoidCallback onGoSearch;
  final VoidCallback onNewOrder;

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
              Icons.history_edu_outlined,
              size: 56,
              color: AppColors.navyPrimary.withValues(alpha: 0.35),
            ),
            const SizedBox(height: 14),
            Text(
              l10n.emptyHistoryTitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              l10n.emptyHistorySubtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 18),
            Wrap(
              spacing: 12,
              runSpacing: 10,
              alignment: WrapAlignment.center,
              children: [
                OutlinedButton.icon(
                  onPressed: onGoSearch,
                  icon: const Icon(Icons.search_rounded),
                  label: Text(l10n.goToSearchButton),
                ),
                FilledButton.icon(
                  onPressed: onNewOrder,
                  icon: const Icon(Icons.add_rounded),
                  label: Text(l10n.tabNewOrder),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
