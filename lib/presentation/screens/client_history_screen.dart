import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/warranty_calculator.dart';
import '../../data/models/service_order_view.dart';
import '../providers/app_state_provider.dart';
import '../widgets/app_header.dart';
import '../widgets/warranty_badge.dart';
import '../widgets/whatsapp_preview_sheet.dart';

class ClientHistoryScreen extends StatelessWidget {
  const ClientHistoryScreen({super.key});

  Future<void> _confirmDeleteOrder(
    BuildContext context,
    ServiceOrderView orderView,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Excluir Ordem de Serviço?'),
          content: Text(
            'Deseja remover permanentemente a OS de '
            '${WarrantyCalculator.formatBrDate(orderView.order.serviceDateTime)} '
            '(${orderView.appliance.displayName})?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFDC2626),
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Excluir'),
            ),
          ],
        );
      },
    );

    if (confirmed == true && context.mounted) {
      await context.read<AppStateProvider>().deleteOrder(orderView.orderId);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ordem de serviço excluída.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppStateProvider>();
    final selectedOrder = appState.selectedOrder;
    final historyOrders = appState.clientHistoryOrders;

    return Scaffold(
      appBar: const PecaGarantiaAppBar(
        subtitle: 'Histórico do Cliente',
      ),
      body: selectedOrder == null
          ? _EmptyHistoryState(
              onGoSearch: () => context.read<AppStateProvider>().setTabIndex(0),
              onNewOrder: () => context.read<AppStateProvider>().startNewOrder(),
            )
          : ListView(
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
                  onDeleteOrder: () =>
                      _confirmDeleteOrder(context, selectedOrder),
                ),
                const SizedBox(height: 18),
                _ClientServicesTable(
                  orders: historyOrders,
                  selectedOrderId: selectedOrder.orderId,
                  onSelectOrder: (item) {
                    context.read<AppStateProvider>().selectHistoryOrder(item);
                  },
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
    required this.onDeleteOrder,
  });

  final ServiceOrderView orderView;
  final VoidCallback onWhatsAppPressed;
  final VoidCallback onNewOrderForClient;
  final VoidCallback onDeleteOrder;

  @override
  Widget build(BuildContext context) {
    final client = orderView.client;
    final appliance = orderView.appliance;
    final order = orderView.order;

    final phone = client.phone?.trim() ?? '';
    final address = client.address?.trim() ?? '';
    final notes = appliance.notes?.trim() ?? '';
    final parts = order.partsReplaced.trim();

    final warrantyDurationLabel = order.noWarranty
        ? 'Sem garantia'
        : (order.warrantyMonths == 1
            ? '1 mês de garantia'
            : '${order.warrantyMonths} meses de garantia');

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
                IconButton(
                  onPressed: onDeleteOrder,
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: AppColors.textSecondary,
                  ),
                  tooltip: 'Excluir esta OS',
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
                    appliance.displayName,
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
                  'Obs.: $notes',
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
                  label:
                      'Data: ${WarrantyCalculator.formatBrDate(order.serviceDateTime)}',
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
              title: 'Defeito Relatado / Constatado',
              content: order.defectDescription,
              icon: Icons.report_problem_outlined,
            ),
            const SizedBox(height: 10),
            _DetailTextBlock(
              title: 'Peças Trocadas',
              content:
                  parts.isEmpty ? 'Nenhuma peça trocada informada.' : parts,
              icon: Icons.handyman_outlined,
              isMuted: parts.isEmpty,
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
              label: const Text('Enviar Resumo no WhatsApp'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: onNewOrderForClient,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 46),
              ),
              icon: const Icon(Icons.add_circle_outline_rounded, size: 20),
              label: const Text('Novo Atendimento para este Cliente'),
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
  });

  final List<ServiceOrderView> orders;
  final int selectedOrderId;
  final ValueChanged<ServiceOrderView> onSelectOrder;

  @override
  Widget build(BuildContext context) {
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
                  'Serviços deste Cliente (${orders.length})',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navyPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Toque em qualquer atendimento para visualizar os detalhes acima',
                  style: TextStyle(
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

              return InkWell(
                onTap: () => onSelectOrder(item),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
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
                              item.appliance.displayName,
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
                            CurrencyFormatter.formatCents(
                              item.order.amountCents,
                            ),
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.navyPrimary,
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

class _EmptyHistoryState extends StatelessWidget {
  const _EmptyHistoryState({
    required this.onGoSearch,
    required this.onNewOrder,
  });

  final VoidCallback onGoSearch;
  final VoidCallback onNewOrder;

  @override
  Widget build(BuildContext context) {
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
            const Text(
              'Nenhum cliente selecionado',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Selecione um atendimento na aba Buscar ou cadastre uma nova OS para visualizar o histórico completo.',
              textAlign: TextAlign.center,
              style: TextStyle(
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
                  label: const Text('Ir para Busca'),
                ),
                FilledButton.icon(
                  onPressed: onNewOrder,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Nova OS'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
