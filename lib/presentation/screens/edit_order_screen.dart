import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/warranty_calculator.dart';
import '../../data/models/expense_model.dart';
import '../../data/models/service_order_view.dart';
import '../providers/app_state_provider.dart';
import '../widgets/order_financial_widgets.dart';

class EditOrderScreen extends StatefulWidget {
  const EditOrderScreen({
    super.key,
    required this.orderView,
  });

  final ServiceOrderView orderView;

  @override
  State<EditOrderScreen> createState() => _EditOrderScreenState();
}

class _EditOrderScreenState extends State<EditOrderScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late final TextEditingController _clientNameController;
  late final TextEditingController _clientPhoneController;
  late final TextEditingController _clientAddressController;

  late final TextEditingController _customTypeController;
  late final TextEditingController _brandModelController;
  late final TextEditingController _applianceNotesController;

  late final TextEditingController _defectController;
  late final TextEditingController _partsController;
  late final TextEditingController _amountController;

  late String _selectedApplianceType;
  late DateTime _serviceDate;
  late int _warrantyMonths;
  late bool _noWarranty;
  late List<ExpenseModel> _expenses;

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final view = widget.orderView;
    final client = view.client;
    final appliance = view.appliance;
    final order = view.order;

    _clientNameController = TextEditingController(text: client.name);
    _clientPhoneController = TextEditingController(text: client.phone ?? '');
    _clientAddressController =
        TextEditingController(text: client.address ?? '');

    if (AppLocalizations.canonicalApplianceTypes.contains(appliance.type) &&
        appliance.type != 'Outro') {
      _selectedApplianceType = appliance.type;
      _customTypeController = TextEditingController();
    } else {
      _selectedApplianceType = 'Outro';
      _customTypeController = TextEditingController(text: appliance.type);
    }

    _brandModelController =
        TextEditingController(text: appliance.brandModel ?? '');
    _applianceNotesController =
        TextEditingController(text: appliance.notes ?? '');

    _defectController = TextEditingController(text: order.defectDescription);
    _partsController = TextEditingController(text: order.partsReplaced);
    _amountController = TextEditingController(
      text: order.amountCents > 0
          ? CurrencyFormatter.formatValueOnly(order.amountCents)
          : '',
    );

    _serviceDate = order.serviceDateTime;
    _noWarranty = order.noWarranty;
    _warrantyMonths = order.noWarranty
        ? 3
        : order.warrantyMonths.clamp(
            WarrantyCalculator.minMonths,
            WarrantyCalculator.maxMonths,
          );
    _expenses = List<ExpenseModel>.of(view.expenses);
  }

  @override
  void dispose() {
    _clientNameController.dispose();
    _clientPhoneController.dispose();
    _clientAddressController.dispose();
    _customTypeController.dispose();
    _brandModelController.dispose();
    _applianceNotesController.dispose();
    _defectController.dispose();
    _partsController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _pickServiceDate() async {
    final l10n = context.l10n;
    final picked = await showDatePicker(
      context: context,
      initialDate: _serviceDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      locale: l10n.language.locale,
      helpText: l10n.serviceDatePickerHelp,
    );
    if (picked != null) {
      setState(() {
        _serviceDate = WarrantyCalculator.dateOnly(picked);
      });
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final l10n = context.l10n;
    final resolvedType = _selectedApplianceType == 'Outro'
        ? _customTypeController.text.trim()
        : _selectedApplianceType;

    setState(() => _isSaving = true);
    try {
      await context.read<AppStateProvider>().updateOrder(
            orderId: widget.orderView.orderId,
            clientId: widget.orderView.clientId,
            applianceId: widget.orderView.applianceId,
            clientName: _clientNameController.text.trim(),
            clientPhone: _clientPhoneController.text.trim(),
            clientAddress: _clientAddressController.text.trim(),
            applianceType: resolvedType,
            applianceBrandModel: _brandModelController.text.trim(),
            applianceNotes: _applianceNotesController.text.trim(),
            serviceDate: _serviceDate,
            defectDescription: _defectController.text.trim(),
            partsReplaced: _partsController.text.trim(),
            amountCents: CurrencyFormatter.parseToCents(_amountController.text),
            noWarranty: _noWarranty,
            warrantyMonths: _warrantyMonths,
            expenses: _expenses,
          );

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.errorUpdatingOrder(e))),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final calculatedWarrantyEnd = WarrantyCalculator.calculateEndDate(
      _serviceDate,
      warrantyMonths: _warrantyMonths,
      noWarranty: _noWarranty,
    );
    final warrantyPreviewText =
        l10n.warrantyEndPreview(calculatedWarrantyEnd);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.editOrderTitle),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.navyPrimary.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppColors.navyPrimary.withValues(alpha: 0.18),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    size: 18,
                    color: AppColors.navyPrimary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.editClientSharedHint,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.navyPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _EditSectionCard(
              icon: Icons.person_outline_rounded,
              title: l10n.sectionClient,
              children: [
                TextFormField(
                  controller: _clientNameController,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: l10n.clientNameLabel,
                    hintText: l10n.clientNameHint,
                    prefixIcon: const Icon(Icons.person_outline),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return l10n.clientNameRequired;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _clientPhoneController,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: l10n.clientPhoneLabel,
                    hintText: l10n.clientPhoneHint,
                    prefixIcon: const Icon(Icons.phone_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _clientAddressController,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: l10n.addressLabel,
                    hintText: l10n.addressHint,
                    prefixIcon: const Icon(Icons.location_on_outlined),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _EditSectionCard(
              icon: Icons.kitchen_outlined,
              title: l10n.sectionAppliance,
              children: [
                DropdownButtonFormField<String>(
                  key: ValueKey<String>(
                    'edit_appliance_type_${_selectedApplianceType}_${l10n.language.code}',
                  ),
                  initialValue: _selectedApplianceType,
                  decoration: InputDecoration(
                    labelText: l10n.applianceTypeLabel,
                    prefixIcon: const Icon(Icons.devices_other_outlined),
                  ),
                  items: AppLocalizations.canonicalApplianceTypes
                      .map(
                        (type) => DropdownMenuItem<String>(
                          value: type,
                          child: Text(l10n.translateApplianceType(type)),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _selectedApplianceType = value);
                    }
                  },
                ),
                if (_selectedApplianceType == 'Outro') ...[
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _customTypeController,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      labelText: l10n.specifyApplianceLabel,
                      hintText: l10n.specifyApplianceHint,
                    ),
                    validator: (value) {
                      if (_selectedApplianceType == 'Outro' &&
                          (value == null || value.trim().isEmpty)) {
                        return l10n.applianceTypeRequired;
                      }
                      return null;
                    },
                  ),
                ],
                const SizedBox(height: 12),
                TextFormField(
                  controller: _brandModelController,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: l10n.brandModelLabel,
                    hintText: l10n.brandModelHint,
                    prefixIcon: const Icon(Icons.label_outline),
                  ),
                ),
                const SizedBox(height: 12),
                InkWell(
                  onTap: _pickServiceDate,
                  borderRadius: BorderRadius.circular(12),
                  child: InputDecorator(
                    decoration: InputDecoration(
                      labelText: l10n.serviceDateLabel,
                      prefixIcon: const Icon(Icons.calendar_today_outlined),
                      suffixIcon: const Icon(Icons.edit_calendar_outlined),
                    ),
                    child: Text(
                      WarrantyCalculator.formatBrDate(_serviceDate),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _applianceNotesController,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: l10n.applianceNotesLabel,
                    hintText: l10n.applianceNotesHint,
                    prefixIcon: const Icon(Icons.notes_outlined),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _EditSectionCard(
              icon: Icons.build_outlined,
              title: l10n.sectionServiceParts,
              children: [
                TextFormField(
                  controller: _defectController,
                  minLines: 3,
                  maxLines: 5,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: l10n.defectLabel,
                    hintText: l10n.defectHint,
                    alignLabelWithHint: true,
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return l10n.defectRequired;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _partsController,
                  minLines: 3,
                  maxLines: 5,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: l10n.partsLabel,
                    hintText: l10n.partsHint,
                    alignLabelWithHint: true,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            OrderExpensesCard(
              expenses: _expenses,
              onAddExpense: (expense) {
                setState(() {
                  _expenses = <ExpenseModel>[..._expenses, expense];
                });
              },
              onRemoveExpense: (index) {
                setState(() {
                  _expenses = List<ExpenseModel>.of(_expenses)..removeAt(index);
                });
              },
            ),
            const SizedBox(height: 16),
            _EditSectionCard(
              icon: Icons.verified_user_outlined,
              title: l10n.sectionValueWarranty,
              children: [
                TextFormField(
                  controller: _amountController,
                  onChanged: (_) => setState(() {}),
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: l10n.amountLabel,
                    hintText: '0,00',
                    prefixText: 'R\$ ',
                    prefixIcon: const Icon(Icons.payments_outlined),
                  ),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<int>(
                  key: ValueKey<String>(
                    'edit_warranty_${_warrantyMonths}_${l10n.language.code}',
                  ),
                  initialValue: _warrantyMonths,
                  decoration: InputDecoration(
                    labelText: l10n.warrantyTermLabel,
                    prefixIcon: const Icon(Icons.shield_outlined),
                  ),
                  items: List<DropdownMenuItem<int>>.generate(
                    WarrantyCalculator.maxMonths,
                    (index) {
                      final months = index + 1;
                      return DropdownMenuItem<int>(
                        value: months,
                        child: Text(l10n.monthOption(months)),
                      );
                    },
                  ),
                  onChanged: _noWarranty
                      ? null
                      : (value) {
                          if (value != null) {
                            setState(() => _warrantyMonths = value);
                          }
                        },
                ),
                const SizedBox(height: 6),
                CheckboxListTile(
                  value: _noWarranty,
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(
                    l10n.noWarrantyLabel,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  onChanged: (checked) {
                    setState(() => _noWarranty = checked ?? false);
                  },
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: _noWarranty
                        ? AppColors.warrantyNoneBg
                        : AppColors.warrantyActiveBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _noWarranty
                          ? AppColors.warrantyNoneBorder
                          : AppColors.warrantyActiveBorder,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _noWarranty
                            ? Icons.info_outline_rounded
                            : Icons.event_available_rounded,
                        color: _noWarranty
                            ? AppColors.warrantyNoneText
                            : AppColors.warrantyActiveText,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          warrantyPreviewText,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: _noWarranty
                                ? AppColors.warrantyNoneText
                                : AppColors.warrantyActiveText,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            OrderProfitCard(
              serviceAmountCents:
                  CurrencyFormatter.parseToCents(_amountController.text),
              totalExpensesCents: _expenses.fold<int>(
                0,
                (sum, item) => sum + item.amountCents,
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _isSaving ? null : _submit,
              style: FilledButton.styleFrom(
                minimumSize: const Size(double.infinity, 54),
                backgroundColor: AppColors.navyPrimary,
              ),
              icon: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.save_rounded),
              label: Text(
                _isSaving ? l10n.savingLabel : l10n.saveChangesButton,
                style: const TextStyle(fontSize: 15.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EditSectionCard extends StatelessWidget {
  const _EditSectionCard({
    required this.icon,
    required this.title,
    required this.children,
  });

  final IconData icon;
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: AppColors.navyPrimary, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.navyPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ...children,
          ],
        ),
      ),
    );
  }
}
