import 'package:flutter/material.dart';

import '../utils/warranty_calculator.dart';

enum AppLanguage {
  pt('pt', 'BR', 'Português'),
  es('es', 'ES', 'Español'),
  en('en', 'US', 'English');

  const AppLanguage(this.code, this.countryCode, this.nativeName);

  final String code;
  final String countryCode;
  final String nativeName;

  Locale get locale => Locale(code, countryCode);

  static AppLanguage fromCode(String? code) {
    switch (code?.toLowerCase().trim()) {
      case 'es':
        return AppLanguage.es;
      case 'en':
        return AppLanguage.en;
      case 'pt':
      default:
        return AppLanguage.pt;
    }
  }
}

class AppLocalizations {
  const AppLocalizations(this.language);

  final AppLanguage language;

  static const AppLocalizations pt = AppLocalizations(AppLanguage.pt);
  static const AppLocalizations es = AppLocalizations(AppLanguage.es);
  static const AppLocalizations en = AppLocalizations(AppLanguage.en);

  static AppLocalizations ofLanguage(AppLanguage lang) {
    switch (lang) {
      case AppLanguage.pt:
        return pt;
      case AppLanguage.es:
        return es;
      case AppLanguage.en:
        return en;
    }
  }

  static AppLocalizations of(BuildContext context) {
    final locale = Localizations.maybeLocaleOf(context);
    return ofLanguage(AppLanguage.fromCode(locale?.languageCode));
  }

  String _t({
    required String pt,
    required String es,
    required String en,
  }) {
    switch (language) {
      case AppLanguage.pt:
        return pt;
      case AppLanguage.es:
        return es;
      case AppLanguage.en:
        return en;
    }
  }

  // Brand & Common
  String get appTitle => 'Peça & Garantia';
  String get appLogoSemantic => _t(
        pt: 'Logo Peça & Garantia',
        es: 'Logo Peça & Garantia',
        en: 'Peça & Garantia Logo',
      );
  String get appIconSemantic => _t(
        pt: 'Ícone Peça & Garantia',
        es: 'Ícono Peça & Garantia',
        en: 'Peça & Garantia Icon',
      );
  String get splashSubtitle => _t(
        pt: 'OS, Peças e Garantia Offline',
        es: 'Órdenes, Repuestos y Garantía Offline',
        en: 'Service Orders, Parts & Warranty Offline',
      );

  // Navigation Tabs
  String get tabSearch => _t(pt: 'Buscar', es: 'Buscar', en: 'Search');
  String get tabNewOrder => _t(pt: 'Nova OS', es: 'Nueva OS', en: 'New Order');
  String get tabHistory => _t(pt: 'Histórico', es: 'Historial', en: 'History');
  String get tabWallet => _t(pt: 'Carteira', es: 'Cartera', en: 'Wallet');
  String get tabSettings => _t(pt: 'Config', es: 'Config', en: 'Settings');

  // Exit dialog
  String get exitDialogTitle => _t(
        pt: 'Sair do aplicativo?',
        es: '¿Salir de la aplicación?',
        en: 'Exit application?',
      );
  String get exitDialogMessage => _t(
        pt: 'Deseja sair do Peça & Garantia?',
        es: '¿Desea salir de Peça & Garantia?',
        en: 'Do you want to exit Peça & Garantia?',
      );
  String get cancel => _t(pt: 'Cancelar', es: 'Cancelar', en: 'Cancel');
  String get exit => _t(pt: 'Sair', es: 'Salir', en: 'Exit');
  String get close => _t(pt: 'Fechar', es: 'Cerrar', en: 'Close');
  String get edit => _t(pt: 'Editar', es: 'Editar', en: 'Edit');
  String get delete => _t(pt: 'Excluir', es: 'Eliminar', en: 'Delete');

  // Home / Search Screen
  String get searchHint => _t(
        pt: 'Buscar por cliente, telefone, endereço ou aparelho...',
        es: 'Buscar por cliente, teléfono, dirección o equipo...',
        en: 'Search by client, phone, address, or appliance...',
      );
  String get clearFilterTooltip => _t(
        pt: 'Limpar filtro',
        es: 'Limpiar filtro',
        en: 'Clear filter',
      );
  String get showingRecentOrders => _t(
        pt: 'Exibindo as 10 OS mais recentes',
        es: 'Mostrando las 10 OS más recientes',
        en: 'Showing the 10 most recent orders',
      );
  String searchResultsCount(int count) {
    if (count == 1) {
      return _t(
        pt: '1 resultado encontrado',
        es: '1 resultado encontrado',
        en: '1 result found',
      );
    }
    return _t(
      pt: '$count resultados encontrados',
      es: '$count resultados encontrados',
      en: '$count results found',
    );
  }

  String get fabNewOrder => _t(
        pt: '+ Nova OS',
        es: '+ Nueva OS',
        en: '+ New Order',
      );
  String partsReplacedPrefix(String parts) => _t(
        pt: 'Peças trocadas: $parts',
        es: 'Repuestos cambiados: $parts',
        en: 'Parts replaced: $parts',
      );
  String get emptySearchTitle => _t(
        pt: 'Nenhuma OS encontrada para esta busca',
        es: 'No se encontraron OS para esta búsqueda',
        en: 'No service orders found for this search',
      );
  String get emptyOrdersTitle => _t(
        pt: 'Nenhuma Ordem de Serviço registrada',
        es: 'No hay Órdenes de Servicio registradas',
        en: 'No Service Orders recorded yet',
      );
  String get emptySearchSubtitle => _t(
        pt: 'Verifique o nome, telefone, endereço ou modelo do aparelho.',
        es: 'Verifique el nombre, teléfono, dirección o modelo del equipo.',
        en: 'Check the name, phone, address, or appliance model.',
      );
  String get emptyOrdersSubtitle => _t(
        pt: 'Cadastre seu primeiro atendimento offline clicando no botão abaixo.',
        es: 'Registre su primer servicio offline tocando el botón de abajo.',
        en: 'Record your first offline service order using the button below.',
      );
  String get clearSearchButton => _t(
        pt: 'Limpar busca',
        es: 'Limpiar búsqueda',
        en: 'Clear search',
      );
  String get registerFirstOrderButton => _t(
        pt: 'Cadastrar primeira OS',
        es: 'Registrar primera OS',
        en: 'Create first order',
      );

  // Appliance standard types (canonical keys stored in DB)
  static const List<String> canonicalApplianceTypes = <String>[
    'Geladeira',
    'Fogão',
    'Micro-ondas',
    'Máquina de Lavar',
    'Refrigeração',
    'Purificador',
    'Ar-condicionado',
    'Outro',
  ];

  String translateApplianceType(String canonicalOrCustom) {
    switch (canonicalOrCustom) {
      case 'Geladeira':
        return _t(pt: 'Geladeira', es: 'Refrigerador', en: 'Refrigerator');
      case 'Fogão':
        return _t(pt: 'Fogão', es: 'Estufa / Cocina', en: 'Stove / Oven');
      case 'Micro-ondas':
        return _t(pt: 'Micro-ondas', es: 'Microondas', en: 'Microwave');
      case 'Máquina de Lavar':
        return _t(
          pt: 'Máquina de Lavar',
          es: 'Lavadora',
          en: 'Washing Machine',
        );
      case 'Refrigeração':
        return _t(
          pt: 'Refrigeração',
          es: 'Refrigeración',
          en: 'Refrigeration',
        );
      case 'Purificador':
        return _t(
          pt: 'Purificador',
          es: 'Purificador',
          en: 'Water Purifier',
        );
      case 'Ar-condicionado':
        return _t(
          pt: 'Ar-condicionado',
          es: 'Aire Acondicionado',
          en: 'Air Conditioner',
        );
      case 'Outro':
        return _t(pt: 'Outro', es: 'Otro', en: 'Other');
      default:
        return canonicalOrCustom;
    }
  }

  String formatApplianceDisplay(String type, String? brandModel) {
    final localizedType = translateApplianceType(type);
    final brand = brandModel?.trim() ?? '';
    return brand.isEmpty ? localizedType : '$localizedType - $brand';
  }

  /// Resolves localized search tokens to canonical appliance type keys so
  /// searching "Refrigerator" or "Lavadora" also finds stored canonical types.
  static List<String> matchingCanonicalApplianceTypes(String token) {
    final lower = token.toLowerCase().trim();
    if (lower.isEmpty) return const <String>[];
    final matches = <String>[];
    for (final canonical in canonicalApplianceTypes) {
      if (canonical == 'Outro') continue;
      final ptLabel = pt.translateApplianceType(canonical).toLowerCase();
      final esLabel = es.translateApplianceType(canonical).toLowerCase();
      final enLabel = en.translateApplianceType(canonical).toLowerCase();
      if (ptLabel.contains(lower) ||
          esLabel.contains(lower) ||
          enLabel.contains(lower)) {
        matches.add(canonical);
      }
    }
    return matches;
  }

  // New Order & Edit Order Screens
  String get newOrderAppBarSubtitle => _t(
        pt: 'Novo Cadastro / OS',
        es: 'Nuevo Registro / OS',
        en: 'New Order / Entry',
      );
  String get editOrderTitle => _t(
        pt: 'Editar Atendimento / OS',
        es: 'Editar Servicio / OS',
        en: 'Edit Service Order',
      );
  String get clearFormTooltip => _t(
        pt: 'Limpar formulário',
        es: 'Limpiar formulario',
        en: 'Clear form',
      );
  String get sectionClient => _t(
        pt: '1. Cliente',
        es: '1. Cliente',
        en: '1. Client',
      );
  String get sectionAppliance => _t(
        pt: '2. Aparelho',
        es: '2. Equipo',
        en: '2. Appliance',
      );
  String get sectionServiceParts => _t(
        pt: '3. Serviço & Peças',
        es: '3. Servicio y Repuestos',
        en: '3. Service & Parts',
      );
  String get sectionExpenses => _t(
        pt: '4. Despesas',
        es: '4. Gastos',
        en: '4. Expenses',
      );
  String get sectionValueWarranty => _t(
        pt: '5. Valor & Garantia',
        es: '5. Valor y Garantía',
        en: '5. Amount & Warranty',
      );
  String get sectionProfit => _t(
        pt: '6. Lucro',
        es: '6. Ganancia',
        en: '6. Profit',
      );
  String get expensesHelperText => _t(
        pt: 'Lance peças compradas ou custos deste atendimento (opcional).',
        es: 'Registre repuestos comprados o costos de este servicio (opcional).',
        en: 'Add purchased parts or costs for this service order (optional).',
      );
  String get expenseDescriptionLabel => _t(
        pt: 'Descrição da Despesa',
        es: 'Descripción del Gasto',
        en: 'Expense Description',
      );
  String get expenseDescriptionHint => _t(
        pt: 'Ex.: Termostato, gás R134a, frete',
        es: 'Ej.: Termostato, gas R134a, envío',
        en: 'e.g., Thermostat, refrigerant, shipping',
      );
  String get expenseAmountLabel => _t(
        pt: 'Valor (R\$)',
        es: 'Valor (R\$)',
        en: 'Cost (R\$)',
      );
  String get addExpenseButton => _t(
        pt: 'Adicionar Despesa',
        es: 'Agregar Gasto',
        en: 'Add Expense',
      );
  String get expenseValidationRequired => _t(
        pt: 'Informe a descrição e um valor maior que zero para adicionar a despesa.',
        es: 'Ingrese la descripción y un valor mayor que cero para agregar el gasto.',
        en: 'Enter a description and an amount greater than zero to add the expense.',
      );
  String get noExpensesAdded => _t(
        pt: 'Nenhuma despesa lançada neste atendimento.',
        es: 'No hay gastos registrados en este servicio.',
        en: 'No expenses added for this service order.',
      );
  String get expenseTableDescription => _t(
        pt: 'Descrição',
        es: 'Descripción',
        en: 'Description',
      );
  String get expenseTableValue => _t(
        pt: 'Valor',
        es: 'Valor',
        en: 'Amount',
      );
  String get removeExpenseTooltip => _t(
        pt: 'Remover despesa',
        es: 'Quitar gasto',
        en: 'Remove expense',
      );
  String get totalValueLabel => _t(
        pt: 'Valor Total',
        es: 'Valor Total',
        en: 'Total Charged',
      );
  String get expensesTotalLabel => _t(
        pt: 'Despesas',
        es: 'Gastos',
        en: 'Expenses',
      );
  String get balanceLabel => _t(
        pt: 'Saldo',
        es: 'Saldo',
        en: 'Balance',
      );
  String get historyExpensesTitle => _t(
        pt: 'Despesas & Lucro',
        es: 'Gastos y Ganancia',
        en: 'Expenses & Profit',
      );
  String profitCompactLabel(String formattedValue) => _t(
        pt: 'Lucro: $formattedValue',
        es: 'Ganancia: $formattedValue',
        en: 'Profit: $formattedValue',
      );

  // Wallet Screen
  String get walletAppBarSubtitle => _t(
        pt: 'Carteira Financeira',
        es: 'Cartera Financiera',
        en: 'Financial Wallet',
      );
  String get periodMonthly => _t(pt: 'Mensal', es: 'Mensual', en: 'Monthly');
  String get periodQuarterly => _t(
        pt: 'Trimestral',
        es: 'Trimestral',
        en: 'Quarterly',
      );
  String get periodSemiannual => _t(
        pt: 'Semestral',
        es: 'Semestral',
        en: 'Semiannual',
      );
  String get periodAnnual => _t(pt: 'Anual', es: 'Anual', en: 'Annual');
  String get previousPeriodTooltip => _t(
        pt: 'Período anterior',
        es: 'Período anterior',
        en: 'Previous period',
      );
  String get nextPeriodTooltip => _t(
        pt: 'Próximo período',
        es: 'Próximo período',
        en: 'Next period',
      );
  String get walletTableClient => _t(
        pt: 'Cliente',
        es: 'Cliente',
        en: 'Client',
      );
  String get walletTableCharged => _t(
        pt: 'Cobrado',
        es: 'Cobrado',
        en: 'Charged',
      );
  String get walletTableExpenses => _t(
        pt: 'Despesas',
        es: 'Gastos',
        en: 'Expenses',
      );
  String get walletTableBalance => _t(
        pt: 'Saldo',
        es: 'Saldo',
        en: 'Balance',
      );
  String get walletTableTotal => _t(
        pt: 'TOTAL',
        es: 'TOTAL',
        en: 'TOTAL',
      );
  String walletOrderCountBadge(int count) {
    if (count == 1) {
      return _t(pt: '1 serviço', es: '1 servicio', en: '1 service');
    }
    return _t(
      pt: '$count serviços',
      es: '$count servicios',
      en: '$count services',
    );
  }

  String get walletEmptyTitle => _t(
        pt: 'Nenhum atendimento neste período',
        es: 'No hay servicios en este período',
        en: 'No service orders in this period',
      );
  String get walletEmptySubtitle => _t(
        pt: 'Registre atendimentos ou altere o filtro de período acima para ver o resumo financeiro.',
        es: 'Registre servicios o cambie el filtro de período arriba para ver el resumen financiero.',
        en: 'Record service orders or change the period filter above to view the financial summary.',
      );
  String get walletTapClientHint => _t(
        pt: 'Toque em um cliente para abrir o histórico',
        es: 'Toque un cliente para abrir su historial',
        en: 'Tap a client to open their history',
      );
  String quarterLabel(int quarter, int year) => _t(
        pt: '$quarterº Trimestre $year',
        es: '$quarterº Trimestre $year',
        en: 'Q$quarter $year',
      );
  String semesterLabel(int semester, int year) => _t(
        pt: '$semesterº Semestre $year',
        es: '$semesterº Semestre $year',
        en: 'H$semester $year',
      );
  String yearLabel(int year) => _t(
        pt: 'Ano $year',
        es: 'Año $year',
        en: 'Year $year',
      );
  String monthName(int month) {
    const ptMonths = <String>[
      'Janeiro',
      'Fevereiro',
      'Março',
      'Abril',
      'Maio',
      'Junho',
      'Julho',
      'Agosto',
      'Setembro',
      'Outubro',
      'Novembro',
      'Dezembro',
    ];
    const esMonths = <String>[
      'Enero',
      'Febrero',
      'Marzo',
      'Abril',
      'Mayo',
      'Junio',
      'Julio',
      'Agosto',
      'Septiembre',
      'Octubre',
      'Noviembre',
      'Diciembre',
    ];
    const enMonths = <String>[
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    final idx = (month - 1).clamp(0, 11);
    return _t(pt: ptMonths[idx], es: esMonths[idx], en: enMonths[idx]);
  }
  String get existingClientLinkedBanner => _t(
        pt: 'Cliente existente vinculado ao histórico.',
        es: 'Cliente existente vinculado al historial.',
        en: 'Existing client linked to history.',
      );
  String get newClientAction => _t(
        pt: 'Novo cliente',
        es: 'Nuevo cliente',
        en: 'New client',
      );
  String get clientNameLabel => _t(
        pt: 'Nome do Cliente *',
        es: 'Nombre del Cliente *',
        en: 'Client Name *',
      );
  String get clientNameHint => _t(
        pt: 'Ex.: Maria Silva',
        es: 'Ej.: María García',
        en: 'e.g., Mary Smith',
      );
  String get clientNameRequired => _t(
        pt: 'Informe o nome do cliente',
        es: 'Ingrese el nombre del cliente',
        en: 'Enter the client name',
      );
  String get clientPhoneLabel => _t(
        pt: 'Telefone / WhatsApp',
        es: 'Teléfono / WhatsApp',
        en: 'Phone / WhatsApp',
      );
  String get clientPhoneHint => _t(
        pt: 'Ex.: (11) 99999-0000',
        es: 'Ej.: +34 600 000 000',
        en: 'e.g., (555) 123-4567',
      );
  String get existingClientsSuggestionHeader => _t(
        pt: 'Clientes já cadastrados (toque para preencher):',
        es: 'Clientes registrados (toque para completar):',
        en: 'Registered clients (tap to autofill):',
      );
  String get addressLabel => _t(
        pt: 'Endereço',
        es: 'Dirección',
        en: 'Address',
      );
  String get addressHint => _t(
        pt: 'Rua, número, bairro',
        es: 'Calle, número, barrio',
        en: 'Street, number, neighborhood',
      );
  String get clientAppliancesOptional => _t(
        pt: 'Aparelhos deste cliente (opcional):',
        es: 'Equipos de este cliente (opcional):',
        en: 'Appliances for this client (optional):',
      );
  String get newApplianceChip => _t(
        pt: 'Novo aparelho',
        es: 'Nuevo equipo',
        en: 'New appliance',
      );
  String get applianceTypeLabel => _t(
        pt: 'Tipo do Aparelho *',
        es: 'Tipo de Equipo *',
        en: 'Appliance Type *',
      );
  String get specifyApplianceLabel => _t(
        pt: 'Especifique o Aparelho *',
        es: 'Especifique el Equipo *',
        en: 'Specify Appliance *',
      );
  String get specifyApplianceHint => _t(
        pt: 'Ex.: Lava-louças, Freezer horizontal',
        es: 'Ej.: Lavavajillas, Congelador horizontal',
        en: 'e.g., Dishwasher, Chest Freezer',
      );
  String get applianceTypeRequired => _t(
        pt: 'Informe o tipo do aparelho',
        es: 'Ingrese el tipo de equipo',
        en: 'Enter the appliance type',
      );
  String get brandModelLabel => _t(
        pt: 'Marca / Modelo',
        es: 'Marca / Modelo',
        en: 'Brand / Model',
      );
  String get brandModelHint => _t(
        pt: 'Ex.: Brastemp BRM44',
        es: 'Ej.: Samsung RT38',
        en: 'e.g., Whirlpool WRT318',
      );
  String get serviceDateLabel => _t(
        pt: 'Data do Atendimento *',
        es: 'Fecha del Servicio *',
        en: 'Service Date *',
      );
  String get serviceDatePickerHelp => _t(
        pt: 'Data do Atendimento',
        es: 'Fecha del Servicio',
        en: 'Service Date',
      );
  String get applianceNotesLabel => _t(
        pt: 'Observação do Aparelho',
        es: 'Observación del Equipo',
        en: 'Appliance Notes',
      );
  String get applianceNotesHint => _t(
        pt: 'Ex.: 127V, inox, detalhe na porta',
        es: 'Ej.: 220V, acero inox, detalle en la puerta',
        en: 'e.g., 120V, stainless steel, door dent',
      );
  String get defectLabel => _t(
        pt: 'Defeito Relatado / Constatado *',
        es: 'Falla Reportada / Detectada *',
        en: 'Reported / Found Defect *',
      );
  String get defectTitle => _t(
        pt: 'Defeito Relatado / Constatado',
        es: 'Falla Reportada / Detectada',
        en: 'Reported / Found Defect',
      );
  String get defectHint => _t(
        pt: 'Descreva detalhadamente o defeito relatado pelo cliente e o diagnóstico técnico...',
        es: 'Describa en detalle la falla reportada por el cliente y el diagnóstico técnico...',
        en: 'Describe the reported issue and technical diagnosis in detail...',
      );
  String get defectRequired => _t(
        pt: 'Descreva o defeito relatado ou constatado',
        es: 'Describa la falla reportada o detectada',
        en: 'Describe the reported or found defect',
      );
  String get partsLabel => _t(
        pt: 'Peças Trocadas',
        es: 'Repuestos Cambiados',
        en: 'Parts Replaced',
      );
  String get partsHint => _t(
        pt: 'Liste peças substituídas, códigos, carga de gás ou serviços executados...',
        es: 'Liste repuestos sustituidos, códigos, carga de gas o trabajos realizados...',
        en: 'List replaced parts, part numbers, refrigerant charge, or work done...',
      );
  String get amountLabel => _t(
        pt: 'Valor (R\$)',
        es: 'Valor (R\$)',
        en: 'Amount (R\$)',
      );
  String get warrantyTermLabel => _t(
        pt: 'Prazo de Garantia',
        es: 'Plazo de Garantía',
        en: 'Warranty Period',
      );
  String get noWarrantyLabel => _t(
        pt: 'Sem garantia',
        es: 'Sin garantía',
        en: 'No warranty',
      );
  String monthOption(int months) {
    if (months == 1) {
      return _t(pt: '1 mês', es: '1 mes', en: '1 month');
    }
    return _t(pt: '$months meses', es: '$months meses', en: '$months months');
  }

  String warrantyEndPreview(DateTime? endDate) {
    if (endDate == null) {
      return _t(
        pt: 'Fim da garantia: Não se aplica',
        es: 'Fin de la garantía: No aplica',
        en: 'Warranty end: Not applicable',
      );
    }
    final formatted = WarrantyCalculator.formatBrDate(endDate);
    return _t(
      pt: 'Fim da garantia: $formatted',
      es: 'Fin de la garantía: $formatted',
      en: 'Warranty end: $formatted',
    );
  }

  String get savingLabel => _t(
        pt: 'Salvando...',
        es: 'Guardando...',
        en: 'Saving...',
      );
  String get saveAndOpenHistoryButton => _t(
        pt: 'Salvar Atendimento e Abrir Histórico',
        es: 'Guardar Servicio y Abrir Historial',
        en: 'Save Service Order & Open History',
      );
  String get saveChangesButton => _t(
        pt: 'Salvar Alterações',
        es: 'Guardar Cambios',
        en: 'Save Changes',
      );
  String get orderSavedSuccess => _t(
        pt: 'Atendimento salvo com sucesso!',
        es: '¡Servicio guardado con éxito!',
        en: 'Service order saved successfully!',
      );
  String get orderUpdatedSuccess => _t(
        pt: 'Atendimento atualizado com sucesso!',
        es: '¡Servicio actualizado con éxito!',
        en: 'Service order updated successfully!',
      );
  String errorSavingOrder(Object error) => _t(
        pt: 'Erro ao salvar atendimento: $error',
        es: 'Error al guardar el servicio: $error',
        en: 'Error saving service order: $error',
      );
  String errorUpdatingOrder(Object error) => _t(
        pt: 'Erro ao atualizar atendimento: $error',
        es: 'Error al actualizar el servicio: $error',
        en: 'Error updating service order: $error',
      );
  String get editClientSharedHint => _t(
        pt: 'Alterações nos dados do cliente ou aparelho refletem em todo o histórico vinculado.',
        es: 'Los cambios en el cliente o equipo se reflejan en todo su historial.',
        en: 'Changes to client or appliance details apply across linked history.',
      );

  // Warranty badges
  String warrantyStatusLabel({
    required bool noWarranty,
    required DateTime? warrantyEndDate,
    DateTime? referenceDate,
  }) {
    final status = WarrantyCalculator.evaluateStatus(
      noWarranty: noWarranty,
      warrantyEndDate: warrantyEndDate,
      referenceDate: referenceDate,
    );
    switch (status) {
      case WarrantyStatus.none:
        return noWarrantyLabel;
      case WarrantyStatus.active:
        final date = WarrantyCalculator.formatBrDate(warrantyEndDate!);
        return _t(
          pt: 'Na garantia até $date',
          es: 'En garantía hasta $date',
          en: 'Under warranty until $date',
        );
      case WarrantyStatus.expired:
        final date = WarrantyCalculator.formatBrDate(warrantyEndDate!);
        return _t(
          pt: 'Garantia vencida ($date)',
          es: 'Garantía vencida ($date)',
          en: 'Warranty expired ($date)',
        );
    }
  }

  String warrantyCompactStatusLabel({
    required bool noWarranty,
    required DateTime? warrantyEndDate,
    DateTime? referenceDate,
  }) {
    final status = WarrantyCalculator.evaluateStatus(
      noWarranty: noWarranty,
      warrantyEndDate: warrantyEndDate,
      referenceDate: referenceDate,
    );
    switch (status) {
      case WarrantyStatus.none:
        return noWarrantyLabel;
      case WarrantyStatus.active:
        final date = WarrantyCalculator.formatBrDate(warrantyEndDate!);
        return _t(pt: 'Até $date', es: 'Hasta $date', en: 'Until $date');
      case WarrantyStatus.expired:
        return _t(pt: 'Vencida', es: 'Vencida', en: 'Expired');
    }
  }

  String warrantyDurationSummary(bool noWarranty, int months) {
    if (noWarranty) return noWarrantyLabel;
    if (months == 1) {
      return _t(
        pt: '1 mês de garantia',
        es: '1 mes de garantía',
        en: '1 month warranty',
      );
    }
    return _t(
      pt: '$months meses de garantia',
      es: '$months meses de garantía',
      en: '$months months warranty',
    );
  }

  // Client History Screen
  String get historyAppBarSubtitle => _t(
        pt: 'Histórico do Cliente',
        es: 'Historial del Cliente',
        en: 'Client History',
      );
  String get deleteOrderDialogTitle => _t(
        pt: 'Excluir Ordem de Serviço?',
        es: '¿Eliminar Orden de Servicio?',
        en: 'Delete Service Order?',
      );
  String deleteOrderDialogMessage(String date, String applianceDisplay) => _t(
        pt: 'Deseja remover permanentemente a OS de $date ($applianceDisplay)?',
        es: '¿Desea eliminar permanentemente la OS del $date ($applianceDisplay)?',
        en: 'Do you want to permanently remove the order from $date ($applianceDisplay)?',
      );
  String get orderDeletedSuccess => _t(
        pt: 'Ordem de serviço excluída.',
        es: 'Orden de servicio eliminada.',
        en: 'Service order deleted.',
      );
  String get editThisOrderTooltip => _t(
        pt: 'Editar esta OS',
        es: 'Editar esta OS',
        en: 'Edit this order',
      );
  String get deleteThisOrderTooltip => _t(
        pt: 'Excluir esta OS',
        es: 'Eliminar esta OS',
        en: 'Delete this order',
      );
  String get viewDetailsTooltip => _t(
        pt: 'Detalhar serviço',
        es: 'Ver detalle',
        en: 'View details',
      );
  String get detailsAction => _t(
        pt: 'Detalhar',
        es: 'Detallar',
        en: 'Details',
      );
  String get serviceDetailsModalTitle => _t(
        pt: 'Detalhes do Serviço',
        es: 'Detalle del Servicio',
        en: 'Service Details',
      );
  String notesPrefix(String notes) => _t(
        pt: 'Obs.: $notes',
        es: 'Obs.: $notes',
        en: 'Notes: $notes',
      );
  String datePillLabel(String date) => _t(
        pt: 'Data: $date',
        es: 'Fecha: $date',
        en: 'Date: $date',
      );
  String get noPartsInformed => _t(
        pt: 'Nenhuma peça trocada informada.',
        es: 'No se informaron repuestos cambiados.',
        en: 'No replaced parts informed.',
      );
  String get sendWhatsAppSummaryButton => _t(
        pt: 'Enviar Resumo no WhatsApp',
        es: 'Enviar Resumen por WhatsApp',
        en: 'Send Summary on WhatsApp',
      );
  String get newOrderForClientButton => _t(
        pt: 'Novo Atendimento para este Cliente',
        es: 'Nuevo Servicio para este Cliente',
        en: 'New Service for this Client',
      );
  String clientServicesHeader(int count) => _t(
        pt: 'Serviços deste Cliente ($count)',
        es: 'Servicios de este Cliente ($count)',
        en: 'Services for this Client ($count)',
      );
  String get clientServicesHint => _t(
        pt: 'Toque em um atendimento para visualizar acima ou use os botões para editar/excluir',
        es: 'Toque un servicio para verlo arriba o use los botones para editar/eliminar',
        en: 'Tap a service to view above or use the buttons to edit/delete',
      );
  String get emptyHistoryTitle => _t(
        pt: 'Nenhum cliente selecionado',
        es: 'Ningún cliente seleccionado',
        en: 'No client selected',
      );
  String get emptyHistorySubtitle => _t(
        pt: 'Selecione um atendimento na aba Buscar ou cadastre uma nova OS para visualizar o histórico completo.',
        es: 'Seleccione un servicio en la pestaña Buscar o registre una nueva OS para ver el historial completo.',
        en: 'Select a service order in the Search tab or create a new order to view full history.',
      );
  String get goToSearchButton => _t(
        pt: 'Ir para Busca',
        es: 'Ir a Buscar',
        en: 'Go to Search',
      );

  // WhatsApp Preview Sheet & Receipt Template
  String get whatsAppSheetTitle => _t(
        pt: 'Resumo para WhatsApp',
        es: 'Resumen para WhatsApp',
        en: 'WhatsApp Summary',
      );
  String get whatsAppSheetSubtitle => _t(
        pt: 'Prévia pronta para enviar ao cliente',
        es: 'Vista previa lista para enviar al cliente',
        en: 'Preview ready to send to the client',
      );
  String get copyButton => _t(pt: 'Copiar', es: 'Copiar', en: 'Copy');
  String get shareButton => _t(
        pt: 'Compartilhar',
        es: 'Compartir',
        en: 'Share',
      );
  String get copiedToClipboard => _t(
        pt: 'Resumo copiado para a área de transferência!',
        es: '¡Resumen copiado al portapapeles!',
        en: 'Summary copied to clipboard!',
      );
  String shareError(Object error) => _t(
        pt: 'Não foi possível abrir o compartilhamento: $error',
        es: 'No se pudo abrir la opción de compartir: $error',
        en: 'Could not open sharing sheet: $error',
      );
  String get whatsAppShareSubject => _t(
        pt: 'Resumo de Atendimento - Peça & Garantia',
        es: 'Resumen de Servicio - Peça & Garantia',
        en: 'Service Summary - Peça & Garantia',
      );

  // Receipt fields
  String get receiptHeader => _t(
        pt: '*RESUMO DE ATENDIMENTO*',
        es: '*RESUMEN DE SERVICIO*',
        en: '*SERVICE SUMMARY*',
      );
  String get receiptClient => _t(pt: 'Cliente', es: 'Cliente', en: 'Client');
  String get receiptAppliance => _t(
        pt: 'Aparelho',
        es: 'Equipo',
        en: 'Appliance',
      );
  String get receiptDate => _t(pt: 'Data', es: 'Fecha', en: 'Date');
  String get receiptDefect => _t(pt: 'Defeito', es: 'Falla', en: 'Defect');
  String get receiptParts => _t(
        pt: 'Peças trocadas',
        es: 'Repuestos cambiados',
        en: 'Parts replaced',
      );
  String get receiptValue => _t(pt: 'Valor', es: 'Valor', en: 'Amount');
  String get receiptWarranty => _t(
        pt: 'Garantia',
        es: 'Garantía',
        en: 'Warranty',
      );
  String receiptWarrantyValidUntil(int months, String formattedDate) {
    final unit = monthOption(months);
    return _t(
      pt: '$unit - válida até $formattedDate',
      es: '$unit - válida hasta $formattedDate',
      en: '$unit - valid until $formattedDate',
    );
  }

  String get receiptTechnician => _t(
        pt: 'Técnico',
        es: 'Técnico',
        en: 'Technician',
      );

  // Settings & Backup Screen
  String get settingsAppBarSubtitle => _t(
        pt: 'Configurações e Backup',
        es: 'Configuración y Respaldo',
        en: 'Settings & Backup',
      );
  String get languageCardTitle => _t(
        pt: 'Idioma do Aplicativo',
        es: 'Idioma de la Aplicación',
        en: 'App Language',
      );
  String get languageCardSubtitle => _t(
        pt: 'Escolha o idioma das telas, mensagens e resumos do WhatsApp.',
        es: 'Elija el idioma de las pantallas, mensajes y resúmenes de WhatsApp.',
        en: 'Choose the language for screens, messages, and WhatsApp summaries.',
      );
  String languageChangedMessage(String languageName) => _t(
        pt: 'Idioma alterado para $languageName.',
        es: 'Idioma cambiado a $languageName.',
        en: 'Language changed to $languageName.',
      );
  String get defaultWarrantyTitle => _t(
        pt: 'Garantia Padrão',
        es: 'Garantía Predeterminada',
        en: 'Default Warranty',
      );
  String get defaultWarrantySubtitle => _t(
        pt: 'Pré-selecionada automaticamente ao abrir um novo atendimento.',
        es: 'Preseleccionada automáticamente al abrir un nuevo servicio.',
        en: 'Automatically preselected when creating a new service order.',
      );
  String get defaultWarrantyTermLabel => _t(
        pt: 'Prazo padrão (1 a 24 meses)',
        es: 'Plazo predeterminado (1 a 24 meses)',
        en: 'Default period (1 to 24 months)',
      );
  String get defaultNoWarrantyCheckbox => _t(
        pt: "Marcar 'Sem garantia' por padrão",
        es: "Marcar 'Sin garantía' por defecto",
        en: "Select 'No warranty' by default",
      );
  String get technicianDataTitle => _t(
        pt: 'Dados do Técnico (Opcional)',
        es: 'Datos del Técnico (Opcional)',
        en: 'Technician Info (Optional)',
      );
  String get technicianDataSubtitle => _t(
        pt: 'Exibidos como assinatura no resumo enviado pelo WhatsApp.',
        es: 'Se muestran como firma en el resumen enviado por WhatsApp.',
        en: 'Displayed as a signature in the WhatsApp summary.',
      );
  String get technicianNameLabel => _t(
        pt: 'Nome do Técnico / Empresa',
        es: 'Nombre del Técnico / Empresa',
        en: 'Technician / Company Name',
      );
  String get technicianNameHint => _t(
        pt: 'Ex.: João Refrigeração',
        es: 'Ej.: Juan Refrigeración',
        en: 'e.g., John Appliance Repair',
      );
  String get technicianPhoneLabel => _t(
        pt: 'Telefone / WhatsApp do Técnico',
        es: 'Teléfono / WhatsApp del Técnico',
        en: 'Technician Phone / WhatsApp',
      );
  String get technicianPhoneHint => _t(
        pt: 'Ex.: (11) 98888-7777',
        es: 'Ej.: +34 611 222 333',
        en: 'e.g., (555) 987-6543',
      );
  String get saveSettingsButton => _t(
        pt: 'Salvar Configurações',
        es: 'Guardar Configuración',
        en: 'Save Settings',
      );
  String get settingsSavedSuccess => _t(
        pt: 'Configurações salvas com sucesso!',
        es: '¡Configuración guardada con éxito!',
        en: 'Settings saved successfully!',
      );
  String errorSavingSettings(Object error) => _t(
        pt: 'Erro ao salvar configurações: $error',
        es: 'Error al guardar la configuración: $error',
        en: 'Error saving settings: $error',
      );
  String get backupTitle => _t(
        pt: 'Backup Local (JSON)',
        es: 'Respaldo Local (JSON)',
        en: 'Local Backup (JSON)',
      );
  String get backupSubtitle => _t(
        pt: 'Exporte seus clientes, aparelhos, OS e configurações em arquivo .json simples para guardar no celular, Google Drive ou transferir de aparelho.',
        es: 'Exporte sus clientes, equipos, OS y configuración en un archivo .json simple para guardarlo en el teléfono, Google Drive o transferir de dispositivo.',
        en: 'Export your clients, appliances, service orders, and settings as a plain .json file to store on your device, Google Drive, or transfer phones.',
      );
  String get exportBackupButton => _t(
        pt: 'Exportar Backup (.json)',
        es: 'Exportar Respaldo (.json)',
        en: 'Export Backup (.json)',
      );
  String get exportingBackupLabel => _t(
        pt: 'Gerando backup...',
        es: 'Generando respaldo...',
        en: 'Generating backup...',
      );
  String get importBackupButton => _t(
        pt: 'Importar Backup (.json)',
        es: 'Importar Respaldo (.json)',
        en: 'Import Backup (.json)',
      );
  String get importingBackupLabel => _t(
        pt: 'Lendo arquivo...',
        es: 'Leyendo archivo...',
        en: 'Reading file...',
      );
  String get backupShareSubject => _t(
        pt: 'Backup Peça & Garantia (.json)',
        es: 'Respaldo Peça & Garantia (.json)',
        en: 'Peça & Garantia Backup (.json)',
      );
  String get backupShareText => _t(
        pt: 'Backup local do aplicativo Peça & Garantia.',
        es: 'Respaldo local de la aplicación Peça & Garantia.',
        en: 'Local backup for the Peça & Garantia app.',
      );
  String backupGeneratedMessage(String fileName) => _t(
        pt: 'Backup gerado: $fileName',
        es: 'Respaldo generado: $fileName',
        en: 'Backup created: $fileName',
      );
  String errorExportingBackup(Object error) => _t(
        pt: 'Erro ao exportar backup: $error',
        es: 'Error al exportar el respaldo: $error',
        en: 'Error exporting backup: $error',
      );
  String errorImportingBackup(Object error) => _t(
        pt: 'Erro ao importar backup: $error',
        es: 'Error al importar el respaldo: $error',
        en: 'Error importing backup: $error',
      );
  String get restoreDialogTitle => _t(
        pt: 'Restaurar Backup',
        es: 'Restaurar Respaldo',
        en: 'Restore Backup',
      );
  String get restoreDialogQuestion => _t(
        pt: 'Substituir dados atuais pelos dados do backup?',
        es: '¿Reemplazar los datos actuales con los del respaldo?',
        en: 'Replace current data with the backup data?',
      );
  String restoreClientsCount(int count) => _t(
        pt: '• Clientes: $count',
        es: '• Clientes: $count',
        en: '• Clients: $count',
      );
  String restoreAppliancesCount(int count) => _t(
        pt: '• Aparelhos: $count',
        es: '• Equipos: $count',
        en: '• Appliances: $count',
      );
  String restoreOrdersCount(int count) => _t(
        pt: '• Ordens de Serviço: $count',
        es: '• Órdenes de Servicio: $count',
        en: '• Service Orders: $count',
      );
  String get restoreDialogWarning => _t(
        pt: 'Esta ação substituirá todos os registros atuais salvos neste dispositivo.',
        es: 'Esta acción reemplazará todos los registros actuales guardados en este dispositivo.',
        en: 'This action will replace all current records stored on this device.',
      );
  String get restoreConfirmButton => _t(
        pt: 'Substituir e Restaurar',
        es: 'Reemplazar y Restaurar',
        en: 'Replace & Restore',
      );
  String backupRestoredSuccess(int ordersCount) => _t(
        pt: 'Backup restaurado! $ordersCount OS importadas.',
        es: '¡Respaldo restaurado! $ordersCount OS importadas.',
        en: 'Backup restored! $ordersCount orders imported.',
      );
  String get cannotReadSelectedFile => _t(
        pt: 'Não foi possível ler o arquivo selecionado.',
        es: 'No se pudo leer el archivo seleccionado.',
        en: 'Could not read the selected file.',
      );
  String get appInfoFooter => _t(
        pt: 'Peça & Garantia v1.0.0 • 100% Offline\nTodos os dados ficam armazenados exclusivamente no seu dispositivo.',
        es: 'Peça & Garantia v1.0.0 • 100% Offline\nTodos los datos se almacenan exclusivamente en su dispositivo.',
        en: 'Peça & Garantia v1.0.0 • 100% Offline\nAll data is stored exclusively on your device.',
      );

  // Backup validation error messages
  String get backupErrorInvalidJson => _t(
        pt: 'O arquivo selecionado não contém um JSON válido.',
        es: 'El archivo seleccionado no contiene un JSON válido.',
        en: 'The selected file does not contain valid JSON.',
      );
  String get backupErrorRootObject => _t(
        pt: 'Estrutura de backup inválida: o conteúdo raiz deve ser um objeto JSON.',
        es: 'Estructura de respaldo inválida: la raíz debe ser un objeto JSON.',
        en: 'Invalid backup structure: root content must be a JSON object.',
      );
  String get backupErrorUnsupportedVersion => _t(
        pt: 'Versão de backup não suportada.',
        es: 'Versión de respaldo no compatible.',
        en: 'Unsupported backup version.',
      );
  String get backupErrorMissingLists => _t(
        pt: 'Arquivo de backup incompleto: as listas clients, appliances e service_orders são obrigatórias.',
        es: 'Archivo de respaldo incompleto: las listas clients, appliances y service_orders son obligatorias.',
        en: 'Incomplete backup file: clients, appliances, and service_orders lists are required.',
      );
  String get backupErrorInvalidClient => _t(
        pt: 'Registro de cliente inválido no backup.',
        es: 'Registro de cliente inválido en el respaldo.',
        en: 'Invalid client record in backup.',
      );
  String get backupErrorClientMissingFields => _t(
        pt: 'Cliente inválido no backup: id e nome são obrigatórios.',
        es: 'Cliente inválido en el respaldo: id y nombre son obligatorios.',
        en: 'Invalid client in backup: id and name are required.',
      );
  String backupErrorDuplicateClientId(int id) => _t(
        pt: 'ID de cliente duplicado no backup: $id.',
        es: 'ID de cliente duplicado en el respaldo: $id.',
        en: 'Duplicate client ID in backup: $id.',
      );
  String get backupErrorInvalidAppliance => _t(
        pt: 'Registro de aparelho inválido no backup.',
        es: 'Registro de equipo inválido en el respaldo.',
        en: 'Invalid appliance record in backup.',
      );
  String get backupErrorApplianceMissingClient => _t(
        pt: 'Aparelho inválido no backup: client_id ausente.',
        es: 'Equipo inválido en el respaldo: falta client_id.',
        en: 'Invalid appliance in backup: missing client_id.',
      );
  String get backupErrorApplianceMissingFields => _t(
        pt: 'Aparelho inválido no backup: id e tipo são obrigatórios.',
        es: 'Equipo inválido en el respaldo: id y tipo son obligatorios.',
        en: 'Invalid appliance in backup: id and type are required.',
      );
  String backupErrorApplianceOrphan(int applianceId, int clientId) => _t(
        pt: 'Inconsistência no backup: aparelho $applianceId aponta para cliente inexistente ($clientId).',
        es: 'Inconsistencia en el respaldo: el equipo $applianceId apunta a un cliente inexistente ($clientId).',
        en: 'Backup inconsistency: appliance $applianceId references missing client ($clientId).',
      );
  String backupErrorDuplicateApplianceId(int id) => _t(
        pt: 'ID de aparelho duplicado no backup: $id.',
        es: 'ID de equipo duplicado en el respaldo: $id.',
        en: 'Duplicate appliance ID in backup: $id.',
      );
  String get backupErrorInvalidOrder => _t(
        pt: 'Registro de ordem de serviço inválido no backup.',
        es: 'Registro de orden de servicio inválido en el respaldo.',
        en: 'Invalid service order record in backup.',
      );
  String get backupErrorOrderMissingFields => _t(
        pt: 'OS inválida no backup: appliance_id e service_date são obrigatórios.',
        es: 'OS inválida en el respaldo: appliance_id y service_date son obligatorios.',
        en: 'Invalid order in backup: appliance_id and service_date are required.',
      );
  String get backupErrorOrderMissingId => _t(
        pt: 'OS inválida no backup: id ausente.',
        es: 'OS inválida en el respaldo: falta id.',
        en: 'Invalid order in backup: missing id.',
      );
  String backupErrorOrderOrphan(int orderId, int applianceId) => _t(
        pt: 'Inconsistência no backup: OS $orderId aponta para aparelho inexistente ($applianceId).',
        es: 'Inconsistencia en el respaldo: la OS $orderId apunta a un equipo inexistente ($applianceId).',
        en: 'Backup inconsistency: order $orderId references missing appliance ($applianceId).',
      );
  String backupErrorDuplicateOrderId(int id) => _t(
        pt: 'ID de OS duplicado no backup: $id.',
        es: 'ID de OS duplicado en el respaldo: $id.',
        en: 'Duplicate order ID in backup: $id.',
      );
  String get backupErrorInvalidExpense => _t(
        pt: 'Registro de despesa inválido no backup.',
        es: 'Registro de gasto inválido en el respaldo.',
        en: 'Invalid expense record in backup.',
      );
  String backupErrorExpenseOrphan(int orderId) => _t(
        pt: 'Inconsistência no backup: despesa aponta para OS inexistente ($orderId).',
        es: 'Inconsistencia en el respaldo: gasto apunta a una OS inexistente ($orderId).',
        en: 'Backup inconsistency: expense references missing order ($orderId).',
      );
}

extension AppLocalizationsContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}
