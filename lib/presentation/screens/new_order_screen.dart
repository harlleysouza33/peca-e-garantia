import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/warranty_calculator.dart';
import '../../data/models/appliance_model.dart';
import '../../data/models/client_model.dart';
import '../providers/app_state_provider.dart';
import '../widgets/app_header.dart';

class NewOrderScreen extends StatefulWidget {
  const NewOrderScreen({super.key});

  @override
  State<NewOrderScreen> createState() => _NewOrderScreenState();
}

class _NewOrderScreenState extends State<NewOrderScreen> {
  static const List<String> _applianceTypes = <String>[
    'Geladeira',
    'Fogão',
    'Micro-ondas',
    'Máquina de Lavar',
    'Refrigeração',
    'Purificador',
    'Ar-condicionado',
    'Outro',
  ];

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

  String _selectedApplianceType = _applianceTypes.first;
  DateTime _serviceDate = WarrantyCalculator.dateOnly(DateTime.now());
  int _warrantyMonths = 3;
  bool _noWarranty = false;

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
      _selectedApplianceType = _applianceTypes.first;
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

    if (prefill.client?.id != null) {
      _loadClientAppliances(prefill.client!.id!);
    }
  }

  void _fillApplianceFields(ApplianceModel appliance) {
    if (_applianceTypes.contains(appliance.type)) {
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
    final picked = await showDatePicker(
      context: context,
      initialDate: _serviceDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      locale: const Locale('pt', 'BR'),
      helpText: 'Data do Atendimento',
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
          );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Atendimento salvo com sucesso!'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao salvar atendimento: $e'),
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
    final calculatedWarrantyEnd = WarrantyCalculator.calculateEndDate(
      _serviceDate,
      warrantyMonths: _warrantyMonths,
      noWarranty: _noWarranty,
    );

    final warrantyPreviewText = calculatedWarrantyEnd == null
        ? 'Fim da garantia: Não se aplica'
        : 'Fim da garantia: ${WarrantyCalculator.formatBrDate(calculatedWarrantyEnd)}';

    return Scaffold(
      appBar: PecaGarantiaAppBar(
        subtitle: 'Novo Cadastro / OS',
        actions: [
          IconButton(
            onPressed: () {
              context.read<AppStateProvider>().startNewOrder();
            },
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Limpar formulário',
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
              title: '1. Cliente',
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
                        const Expanded(
                          child: Text(
                            'Cliente existente vinculado ao histórico.',
                            style: TextStyle(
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
                          child: const Text('Novo cliente'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                TextFormField(
                  controller: _clientNameController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Nome do Cliente *',
                    hintText: 'Ex.: Maria Silva',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                  onChanged: _onClientQueryChanged,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Informe o nome do cliente';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _clientPhoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Telefone / WhatsApp',
                    hintText: 'Ex.: (11) 99999-0000',
                    prefixIcon: Icon(Icons.phone_outlined),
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
                        const Padding(
                          padding: EdgeInsets.fromLTRB(12, 8, 12, 4),
                          child: Text(
                            'Clientes já cadastrados (toque para preencher):',
                            style: TextStyle(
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
                              style: const TextStyle(fontWeight: FontWeight.w600),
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
                  decoration: const InputDecoration(
                    labelText: 'Endereço',
                    hintText: 'Rua, número, bairro',
                    prefixIcon: Icon(Icons.location_on_outlined),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _SectionCard(
              icon: Icons.kitchen_outlined,
              title: '2. Aparelho',
              children: [
                if (_clientAppliances.isNotEmpty) ...[
                  const Text(
                    'Aparelhos deste cliente (opcional):',
                    style: TextStyle(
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
                        label: const Text('Novo aparelho'),
                        selected: _selectedApplianceId == null,
                        onSelected: (_) {
                          setState(() {
                            _selectedApplianceId = null;
                            _selectedApplianceType = _applianceTypes.first;
                            _customTypeController.clear();
                            _brandModelController.clear();
                            _applianceNotesController.clear();
                          });
                        },
                      ),
                      ..._clientAppliances.map((appliance) {
                        return ChoiceChip(
                          label: Text(appliance.displayName),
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
                  key: ValueKey<String>('appliance_type_$_selectedApplianceType'),
                  initialValue: _selectedApplianceType,
                  decoration: const InputDecoration(
                    labelText: 'Tipo do Aparelho *',
                    prefixIcon: Icon(Icons.devices_other_outlined),
                  ),
                  items: _applianceTypes
                      .map(
                        (type) => DropdownMenuItem<String>(
                          value: type,
                          child: Text(type),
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
                    decoration: const InputDecoration(
                      labelText: 'Especifique o Aparelho *',
                      hintText: 'Ex.: Lava-louças, Freezer horizontal',
                    ),
                    validator: (value) {
                      if (_selectedApplianceType == 'Outro' &&
                          (value == null || value.trim().isEmpty)) {
                        return 'Informe o tipo do aparelho';
                      }
                      return null;
                    },
                  ),
                ],
                const SizedBox(height: 12),
                TextFormField(
                  controller: _brandModelController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Marca / Modelo',
                    hintText: 'Ex.: Brastemp BRM44',
                    prefixIcon: Icon(Icons.label_outline),
                  ),
                ),
                const SizedBox(height: 12),
                InkWell(
                  onTap: _pickServiceDate,
                  borderRadius: BorderRadius.circular(12),
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Data do Atendimento *',
                      prefixIcon: Icon(Icons.calendar_today_outlined),
                      suffixIcon: Icon(Icons.edit_calendar_outlined),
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
                  decoration: const InputDecoration(
                    labelText: 'Observação do Aparelho',
                    hintText: 'Ex.: 127V, inox, detalhe na porta',
                    prefixIcon: Icon(Icons.notes_outlined),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _SectionCard(
              icon: Icons.build_outlined,
              title: '3. Serviço & Peças',
              children: [
                TextFormField(
                  controller: _defectController,
                  minLines: 3,
                  maxLines: 5,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Defeito Relatado / Constatado *',
                    hintText:
                        'Descreva detalhadamente o defeito relatado pelo cliente e o diagnóstico técnico...',
                    alignLabelWithHint: true,
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Descreva o defeito relatado ou constatado';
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
                  decoration: const InputDecoration(
                    labelText: 'Peças Trocadas',
                    hintText:
                        'Liste peças substituídas, códigos, carga de gás ou serviços executados...',
                    alignLabelWithHint: true,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _SectionCard(
              icon: Icons.verified_user_outlined,
              title: '4. Valor & Garantia',
              children: [
                TextFormField(
                  controller: _amountController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Valor (R\$)',
                    hintText: '0,00',
                    prefixText: 'R\$ ',
                    prefixIcon: Icon(Icons.payments_outlined),
                  ),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<int>(
                  key: ValueKey<int>(_warrantyMonths),
                  initialValue: _warrantyMonths,
                  decoration: const InputDecoration(
                    labelText: 'Prazo de Garantia',
                    prefixIcon: Icon(Icons.shield_outlined),
                  ),
                  items: List<DropdownMenuItem<int>>.generate(
                    WarrantyCalculator.maxMonths,
                    (index) {
                      final months = index + 1;
                      final label =
                          months == 1 ? '1 mês' : '$months meses';
                      return DropdownMenuItem<int>(
                        value: months,
                        child: Text(label),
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
                  title: const Text(
                    'Sem garantia',
                    style: TextStyle(fontWeight: FontWeight.w600),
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
                _isSaving
                    ? 'Salvando...'
                    : 'Salvar Atendimento e Abrir Histórico',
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
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navyPrimary,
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
