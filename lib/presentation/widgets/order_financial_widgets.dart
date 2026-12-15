import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../data/models/expense_model.dart';

/// Reusable "4. Despesas" card allowing technicians to enter expense
/// description and amount and manage them in a table below.
class OrderExpensesCard extends StatefulWidget {
  const OrderExpensesCard({
    super.key,
    required this.expenses,
    required this.onAddExpense,
    required this.onRemoveExpense,
  });

  final List<ExpenseModel> expenses;
  final ValueChanged<ExpenseModel> onAddExpense;
  final ValueChanged<int> onRemoveExpense;

  @override
  State<OrderExpensesCard> createState() => _OrderExpensesCardState();
}

class _OrderExpensesCardState extends State<OrderExpensesCard> {
  final TextEditingController _descController = TextEditingController();
  final TextEditingController _amountController = TextEditingController();

  @override
  void dispose() {
    _descController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  void _handleAdd() {
    final l10n = context.l10n;
    final description = _descController.text.trim();
    final cents = CurrencyFormatter.parseToCents(_amountController.text);

    if (description.isEmpty || cents <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.expenseValidationRequired)),
      );
      return;
    }

    widget.onAddExpense(
      ExpenseModel(description: description, amountCents: cents),
    );
    _descController.clear();
    _amountController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final totalExpensesCents = widget.expenses.fold<int>(
      0,
      (sum, item) => sum + item.amountCents,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.receipt_long_outlined,
                  color: AppColors.navyPrimary,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.sectionExpenses,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.navyPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              l10n.expensesHelperText,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _descController,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: l10n.expenseDescriptionLabel,
                hintText: l10n.expenseDescriptionHint,
                prefixIcon: const Icon(Icons.shopping_bag_outlined),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _amountController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: l10n.expenseAmountLabel,
                      hintText: '0,00',
                      prefixText: 'R\$ ',
                      prefixIcon: const Icon(Icons.attach_money_rounded),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                FilledButton.icon(
                  onPressed: _handleAdd,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.tealAccent,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 52),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  icon: const Icon(Icons.add_rounded, size: 20),
                  label: Text(l10n.addExpenseButton),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (widget.expenses.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppColors.scaffoldBg,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.borderLight),
                ),
                child: Text(
                  l10n.noExpensesAdded,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              )
            else
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.borderLight),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    Container(
                      color: AppColors.navyPrimary.withValues(alpha: 0.07),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              l10n.expenseTableDescription,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.navyPrimary,
                              ),
                            ),
                          ),
                          Text(
                            l10n.expenseTableValue,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.navyPrimary,
                            ),
                          ),
                          const SizedBox(width: 34),
                        ],
                      ),
                    ),
                    const Divider(),
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: widget.expenses.length,
                      separatorBuilder: (_, _) => const Divider(),
                      itemBuilder: (context, index) {
                        final item = widget.expenses[index];
                        return Padding(
                          padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  item.description,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                CurrencyFormatter.formatCents(item.amountCents),
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFFB45309),
                                ),
                              ),
                              IconButton(
                                onPressed: () => widget.onRemoveExpense(index),
                                visualDensity: VisualDensity.compact,
                                constraints: const BoxConstraints(
                                  minWidth: 32,
                                  minHeight: 32,
                                ),
                                padding: EdgeInsets.zero,
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  size: 18,
                                  color: AppColors.textSecondary,
                                ),
                                tooltip: l10n.removeExpenseTooltip,
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    const Divider(),
                    Container(
                      color: AppColors.scaffoldBg,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              l10n.expensesTotalLabel,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: AppColors.navyPrimary,
                              ),
                            ),
                          ),
                          Text(
                            CurrencyFormatter.formatCents(totalExpensesCents),
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFFB45309),
                            ),
                          ),
                          const SizedBox(width: 34),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Reusable "6. Lucro" summary card showing Total Charged, Total Expenses, and
/// Net Balance (`serviceAmountCents - totalExpensesCents`).
class OrderProfitCard extends StatelessWidget {
  const OrderProfitCard({
    super.key,
    required this.serviceAmountCents,
    required this.totalExpensesCents,
  });

  final int serviceAmountCents;
  final int totalExpensesCents;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final balanceCents = serviceAmountCents - totalExpensesCents;
    final isNegative = balanceCents < 0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.trending_up_rounded,
                  color: AppColors.navyPrimary,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.sectionProfit,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.navyPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.scaffoldBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.borderLight),
              ),
              child: Column(
                children: [
                  _ProfitLine(
                    label: l10n.totalValueLabel,
                    value: CurrencyFormatter.formatCents(serviceAmountCents),
                    valueColor: AppColors.navyPrimary,
                  ),
                  const SizedBox(height: 8),
                  _ProfitLine(
                    label: l10n.expensesTotalLabel,
                    value: '- ${CurrencyFormatter.formatCents(totalExpensesCents)}',
                    valueColor: const Color(0xFFB45309),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 10),
                    child: Divider(),
                  ),
                  _ProfitLine(
                    label: l10n.balanceLabel,
                    value: CurrencyFormatter.formatCents(balanceCents),
                    valueColor: isNegative
                        ? const Color(0xFFDC2626)
                        : const Color(0xFF15803D),
                    isBold: true,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfitLine extends StatelessWidget {
  const _ProfitLine({
    required this.label,
    required this.value,
    required this.valueColor,
    this.isBold = false,
  });

  final String label;
  final String value;
  final Color valueColor;
  final bool isBold;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: isBold ? 15.5 : 14,
              fontWeight: isBold ? FontWeight.w800 : FontWeight.w600,
              color: isBold ? AppColors.textPrimary : AppColors.textSecondary,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: isBold ? 17 : 14.5,
            fontWeight: isBold ? FontWeight.w800 : FontWeight.w700,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}
