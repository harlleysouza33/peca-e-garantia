import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/warranty_calculator.dart';
import '../../data/models/appliance_model.dart';
import '../../data/models/client_model.dart';
import '../../data/models/expense_model.dart';
import '../providers/app_state_provider.dart';
import '../widgets/app_header.dart';
import '../widgets/order_financial_widgets.dart';

class NewOrderScreen extends StatefulWidget {
  const NewOrderScreen({super.key});

  @override
  State<NewOrderScreen> createState() => _NewOrderScreenState();
}

class _NewOrderScreenState extends State<NewOrderScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _clientNameController = TextEditingController();
  final TextEditingController _clientPhoneController = TextEditingController();
  final TextEditingController _clientAddressController = TextEditingController();

  final TextEditingController _customTypeController = TextEditingController();
  final TextEditingController _brandModelController = TextEditingController();
  final TextEditingController _applianceNotesController =
      TextEditingController();

  final TextEditingController _defectController = TextEditingController();
  final TextEditingController _partsController = TextEditingController();
  final TextEditingController _amountController = TextEditingController();

  int? _selectedClientId;
  int? _selectedApplianceId;
  List<ClientModel> _clientSuggestions = const <ClientModel>[];
  List<ApplianceModel> _clientAppliances = const <ApplianceModel>[];

  String _selectedApplianceType = AppLocalizations.canonicalApplianceTypes.first;
  DateTime _serviceDate = WarrantyCalculator.dateOnly(DateTime.now());
  int _warrantyMonths = 3;
  bool _noWarranty = false;
  List<ExpenseModel> _expenses = <ExpenseModel>[];

  bool _isSaving = false;
  int _appliedPrefillNonce = -1;
  bool _initializedDefaults = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final appState = context.watch<AppStateProvider>();

    if (!_initializedDefaults && appState.isInitialized) {
      _initializedDefaults = true;
      _warrantyMonths = appState.settings.defaultWarrantyMonths;
      _noWarranty = appState.settings.defaultNoWarranty;
    }

    if (appState.prefill.nonce != _appliedPrefillNonce) {
      _appliedPrefillNonce = appState.prefill.nonce;
      _applyPrefill(appState);
    }
  }

  void _applyPrefill(AppStateProvider appState) {
    final prefill = appState.prefill;
    final settings = appState.settings;

    _selectedClientId = prefill.client?.id;
    _selectedApplianceId = prefill.appliance?.id;
    _clientSuggestions = const <ClientModel>[];
    _clientAppliances = const <ApplianceModel>[];

    _clientNameController.text = prefill.client?.name ?? '';
    _clientPhoneController.text = prefill.client?.phone ?? '';
    _clientAddressController.text = prefill.client?.address ?? '';

    if (prefill.appliance != null) {
      _fillApplianceFields(prefill.appliance!);
    } else {
      _selectedApplianceType = AppLocalizations.canonicalApplianceTypes.first;
      _customTypeController.clear();
      _brandModelController.clear();
      _applianceNotesController.clear();
    }

    _serviceDate = WarrantyCalculator.dateOnly(DateTime.now());
    _defectController.clear();
    _partsController.clear();
    _amountController.clear();
    _warrantyMonths = settings.defaultWarrantyMonths;
    _noWarranty = settings.defaultNoWarranty;
    _expenses = <ExpenseModel>[];

    if (prefill.client?.id != null) {
      _loadClientAppliances(prefill.client!.id!);
    }
  }

  void _fillApplianceFields(ApplianceModel appliance) {
    if (AppLocalizations.canonicalApplianceTypes.contains(appliance.type) &&
        appliance.type != 'Outro') {
      _selectedApplianceType = appliance.type;
      _customTypeController.clear();
    } else {
      _selectedApplianceType = 'Outro';
      _customTypeController.text = appliance.type;
    }
    _brandModelController.text = appliance.brandModel ?? '';
    _applianceNotesController.text = appliance.notes ?? '';
  }

  Future<void> _loadClientAppliances(int clientId) async {
    final appliances =
        await context.read<AppStateProvider>().getClientAppliances(clientId);
    if (!mounted || _selectedClientId != clientId) return;
    setState(() {
      _clientAppliances = appliances;
    });
  }

  Future<void> _onClientQueryChanged(String value) async {
    if (_selectedClientId != null) return;
    if (value.trim().length < 2) {
      if (_clientSuggestions.isNotEmpty) {
        setState(() => _clientSuggestions = const <ClientModel>[]);
      }
      return;
    }
    final suggestions =
        await context.read<AppStateProvider>().searchClientSuggestions(value);
    if (!mounted || _selectedClientId != null) return;
    setState(() {
      _clientSuggestions = suggestions;
    });
  }

  Future<void> _selectExistingClient(ClientModel client) async {
    setState(() {
      _selectedClientId = client.id;
      _selectedApplianceId = null;
      _clientNameController.text = client.name;
      _clientPhoneController.text = client.phone ?? '';
      _clientAddressController.text = client.address ?? '';
      _clientSuggestions = const <ClientModel>[];
    });
    if (client.id != null) {
      await _loadClientAppliances(client.id!);
    }
  }

  void _unlinkClient() {
    setState(() {
      _selectedClientId = null;
      _selectedApplianceId = null;
      _clientAppliances = const <ApplianceModel>[];
    });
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
      await context.read<AppStateProvider>().createOrderAndOpenHistory(
            existingClientId: _selectedClientId,
            clientName: _clientNameController.text.trim(),
            clientPhone: _clientPhoneController.text.trim(),
            clientAddress: _clientAddressController.text.trim(),
            existingApplianceId: _selectedApplianceId,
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.orderSavedSuccess),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.errorSavingOrder(e)),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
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
      appBar: PecaGarantiaAppBar(
        subtitle: l10n.newOrderAppBarSubtitle,
        actions: [
          IconButton(
            onPressed: () {
              context.read<AppStateProvider>().startNewOrder();
            },
            icon: const Icon(Icons.refresh_rounded),
            tooltip: l10n.clearFormTooltip,
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            _SectionCard(
              icon: Icons.person_outline_rounded,
              title: l10n.sectionClient,
              children: [
                if (_selectedClientId != null) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.navyPrimary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppColors.navyPrimary.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.link_rounded,
                          size: 18,
                          color: AppColors.navyPrimary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            l10n.existingClientLinkedBanner,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.navyPrimary,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: _unlinkClient,
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                          ),
                          child: Text(l10n.newClientAction),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                TextFormField(
                  controller: _clientNameController,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: l10n.clientNameLabel,
                    hintText: l10n.clientNameHint,
                    prefixIcon: const Icon(Icons.person_outline),
                  ),
                  onChanged: _onClientQueryChanged,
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
                  onChanged: _onClientQueryChanged,
                ),
                if (_clientSuggestions.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.scaffoldBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.borderLight),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                          child: Text(
                            l10n.existingClientsSuggestionHeader,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                        ..._clientSuggestions.map((client) {
                          final subtitleParts = <String>[
                            if ((client.phone ?? '').trim().isNotEmpty)
                              client.phone!.trim(),
                            if ((client.address ?? '').trim().isNotEmpty)
                              client.address!.trim(),
                          ];
                          return ListTile(
                            dense: true,
                            leading: const Icon(
                              Icons.person_search_rounded,
                              color: AppColors.navyPrimary,
                              size: 20,
                            ),
                            title: Text(
                              client.name,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: subtitleParts.isNotEmpty
                                ? Text(
                                    subtitleParts.join(' • '),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  )
                                : null,
                            onTap: () => _selectExistingClient(client),
                          );
                        }),
                      ],
                    ),
                  ),
                ],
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
            _SectionCard(
              icon: Icons.kitchen_outlined,
              title: l10n.sectionAppliance,
              children: [
                if (_clientAppliances.isNotEmpty) ...[
                  Text(
                    l10n.clientAppliancesOptional,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      ChoiceChip(
                        label: Text(l10n.newApplianceChip),
                        selected: _selectedApplianceId == null,
                        onSelected: (_) {
                          setState(() {
                            _selectedApplianceId = null;
                            _selectedApplianceType =
                                AppLocalizations.canonicalApplianceTypes.first;
                            _customTypeController.clear();
                            _brandModelController.clear();
                            _applianceNotesController.clear();
                          });
                        },
                      ),
                      ..._clientAppliances.map((appliance) {
                        return ChoiceChip(
                          label: Text(
                            l10n.formatApplianceDisplay(
                              appliance.type,
                              appliance.brandModel,
                            ),
                          ),
                          selected: _selectedApplianceId == appliance.id,
                          onSelected: (_) {
                            setState(() {
                              _selectedApplianceId = appliance.id;
                              _fillApplianceFields(appliance);
                            });
                          },
                        );
                      }),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
                DropdownButtonFormField<String>(
                  key: ValueKey<String>(
                    'appliance_type_${_selectedApplianceType}_${l10n.language.code}',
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
            _SectionCard(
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
            _SectionCard(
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
                    'warranty_${_warrantyMonths}_${l10n.language.code}',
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
                _isSaving ? l10n.savingLabel : l10n.saveAndOpenHistoryButton,
                style: const TextStyle(fontSize: 15.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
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
