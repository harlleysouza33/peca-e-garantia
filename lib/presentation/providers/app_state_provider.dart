import 'dart:io';
import 'dart:ui';

import 'package:flutter/foundation.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/utils/warranty_calculator.dart';
import '../../core/utils/whatsapp_formatter.dart';
import '../../data/models/app_settings.dart';
import '../../data/models/appliance_model.dart';
import '../../data/models/client_model.dart';
import '../../data/models/expense_model.dart';
import '../../data/models/service_order_view.dart';
import '../../data/models/wallet_models.dart';
import '../../data/repositories/service_repository.dart';
import '../../data/services/json_backup_service.dart';

enum WalletPeriod {
  monthly,
  quarterly,
  semiannual,
  annual,
}

class NewOrderPrefill {
  const NewOrderPrefill({
    required this.nonce,
    this.client,
    this.appliance,
  });

  final int nonce;
  final ClientModel? client;
  final ApplianceModel? appliance;
}

class AppStateProvider extends ChangeNotifier {
  AppStateProvider({
    required this._repository,
    required this._backupService,
  });

  static const int tabSearch = 0;
  static const int tabNewOrder = 1;
  static const int tabHistory = 2;
  static const int tabWallet = 3;
  static const int tabSettings = 4;

  final ServiceRepository _repository;
  final JsonBackupService _backupService;

  final List<int> _tabHistory = <int>[tabSearch];
  bool _isInitialized = false;
  bool _isLoading = false;

  String _searchQuery = '';
  List<ServiceOrderView> _orders = const <ServiceOrderView>[];

  int? _selectedClientId;
  List<ServiceOrderView> _clientHistoryOrders = const <ServiceOrderView>[];
  ServiceOrderView? _selectedOrder;

  WalletPeriod _walletPeriod = WalletPeriod.monthly;
  DateTime _walletAnchorDate = WarrantyCalculator.dateOnly(DateTime.now());
  WalletReport? _walletReport;

  AppSettings _settings = const AppSettings();

  int _prefillCounter = 0;
  NewOrderPrefill _prefill = const NewOrderPrefill(nonce: 0);

  int get currentTabIndex => _tabHistory.last;
  bool get canGoBack => _tabHistory.length > 1;
  bool get isInitialized => _isInitialized;
  bool get isLoading => _isLoading;

  String get searchQuery => _searchQuery;
  bool get isSearching => _searchQuery.trim().isNotEmpty;
  List<ServiceOrderView> get orders => _orders;

  int? get selectedClientId => _selectedClientId;
  List<ServiceOrderView> get clientHistoryOrders => _clientHistoryOrders;
  ServiceOrderView? get selectedOrder => _selectedOrder;

  WalletPeriod get walletPeriod => _walletPeriod;
  DateTime get walletAnchorDate => _walletAnchorDate;
  WalletReport? get walletReport => _walletReport;

  AppSettings get settings => _settings;
  AppLanguage get language => _settings.language;
  Locale get locale => _settings.language.locale;
  AppLocalizations get l10n => AppLocalizations.ofLanguage(language);
  NewOrderPrefill get prefill => _prefill;

  Future<void> initialize() async {
    if (_isInitialized) return;
    _isLoading = true;
    notifyListeners();

    try {
      _settings = await _repository.loadSettings();
      _orders = await _repository.getRecentOrders(limit: 10);

      if (_orders.isNotEmpty) {
        final latest = _orders.first;
        _selectedClientId = latest.clientId;
        _clientHistoryOrders =
            await _repository.getClientOrders(latest.clientId);
        _selectedOrder = _clientHistoryOrders.isNotEmpty
            ? _clientHistoryOrders.first
            : latest;
      }

      await _refreshWalletReportInternal();
      _isInitialized = true;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void _pushTab(int index) {
    if (index < tabSearch || index > tabSettings || _tabHistory.last == index) {
      return;
    }
    _tabHistory.add(index);
  }

  void setTabIndex(int index) {
    if (index < tabSearch || index > tabSettings || index == currentTabIndex) {
      return;
    }
    _pushTab(index);
    notifyListeners();
    if (index == tabWallet) {
      refreshWalletReport();
    }
  }

  /// Navigates back to the previously visited tab.
  /// Returns `true` if navigated back, or `false` if already at the last
  /// screen in the navigation stack.
  bool goBack() {
    if (_tabHistory.length <= 1) {
      return false;
    }
    _tabHistory.removeLast();
    notifyListeners();
    return true;
  }

  ({DateTime start, DateTime end}) walletDateRange({
    WalletPeriod? period,
    DateTime? anchorDate,
  }) {
    final p = period ?? _walletPeriod;
    final anchor = anchorDate ?? _walletAnchorDate;

    switch (p) {
      case WalletPeriod.monthly:
        final start = DateTime(anchor.year, anchor.month, 1);
        final end = DateTime(
          anchor.year,
          anchor.month,
          WarrantyCalculator.daysInMonth(anchor.year, anchor.month),
        );
        return (start: start, end: end);
      case WalletPeriod.quarterly:
        final quarterStartMonth = ((anchor.month - 1) ~/ 3) * 3 + 1;
        final quarterEndMonth = quarterStartMonth + 2;
        final start = DateTime(anchor.year, quarterStartMonth, 1);
        final end = DateTime(
          anchor.year,
          quarterEndMonth,
          WarrantyCalculator.daysInMonth(anchor.year, quarterEndMonth),
        );
        return (start: start, end: end);
      case WalletPeriod.semiannual:
        final semesterStartMonth = anchor.month <= 6 ? 1 : 7;
        final semesterEndMonth = semesterStartMonth + 5;
        final start = DateTime(anchor.year, semesterStartMonth, 1);
        final end = DateTime(
          anchor.year,
          semesterEndMonth,
          WarrantyCalculator.daysInMonth(anchor.year, semesterEndMonth),
        );
        return (start: start, end: end);
      case WalletPeriod.annual:
        final start = DateTime(anchor.year, 1, 1);
        final end = DateTime(anchor.year, 12, 31);
        return (start: start, end: end);
    }
  }

  Future<void> _refreshWalletReportInternal() async {
    final range = walletDateRange();
    _walletReport = await _repository.getWalletReport(
      startDate: range.start,
      endDate: range.end,
    );
  }

  Future<void> refreshWalletReport() async {
    await _refreshWalletReportInternal();
    notifyListeners();
  }

  Future<void> setWalletPeriod(WalletPeriod period) async {
    _walletPeriod = period;
    await _refreshWalletReportInternal();
    notifyListeners();
  }

  Future<void> shiftWalletPeriod(int delta) async {
    switch (_walletPeriod) {
      case WalletPeriod.monthly:
        _walletAnchorDate = DateTime(
          _walletAnchorDate.year,
          _walletAnchorDate.month + delta,
          1,
        );
      case WalletPeriod.quarterly:
        _walletAnchorDate = DateTime(
          _walletAnchorDate.year,
          _walletAnchorDate.month + (delta * 3),
          1,
        );
      case WalletPeriod.semiannual:
        _walletAnchorDate = DateTime(
          _walletAnchorDate.year,
          _walletAnchorDate.month + (delta * 6),
          1,
        );
      case WalletPeriod.annual:
        _walletAnchorDate = DateTime(
          _walletAnchorDate.year + delta,
          1,
          1,
        );
    }
    await _refreshWalletReportInternal();
    notifyListeners();
  }

  Future<void> updateSearchQuery(String query) async {
    _searchQuery = query;
    _orders = await _repository.searchOrders(query);
    notifyListeners();
  }

  Future<void> refreshOrders() async {
    _orders = await _repository.searchOrders(_searchQuery);
    if (_selectedClientId != null) {
      _clientHistoryOrders =
          await _repository.getClientOrders(_selectedClientId!);
      if (_clientHistoryOrders.isEmpty) {
        _selectedClientId = null;
        _selectedOrder = null;
      } else if (_selectedOrder != null) {
        final match = _clientHistoryOrders.where(
          (item) => item.orderId == _selectedOrder!.orderId,
        );
        _selectedOrder =
            match.isNotEmpty ? match.first : _clientHistoryOrders.first;
      } else {
        _selectedOrder = _clientHistoryOrders.first;
      }
    }
    await _refreshWalletReportInternal();
    notifyListeners();
  }

  Future<void> openClientHistory(ServiceOrderView orderView) async {
    _selectedClientId = orderView.clientId;
    _clientHistoryOrders =
        await _repository.getClientOrders(orderView.clientId);
    final match = _clientHistoryOrders.where(
      (item) => item.orderId == orderView.orderId,
    );
    _selectedOrder = match.isNotEmpty
        ? match.first
        : (_clientHistoryOrders.isNotEmpty
            ? _clientHistoryOrders.first
            : orderView);
    _pushTab(tabHistory);
    notifyListeners();
  }

  Future<void> openClientHistoryByClientId(int clientId) async {
    final orders = await _repository.getClientOrders(clientId);
    if (orders.isEmpty) return;
    _selectedClientId = clientId;
    _clientHistoryOrders = orders;
    _selectedOrder = orders.first;
    _pushTab(tabHistory);
    notifyListeners();
  }

  void selectHistoryOrder(ServiceOrderView orderView) {
    _selectedOrder = orderView;
    notifyListeners();
  }

  void startNewOrder({
    ClientModel? client,
    ApplianceModel? appliance,
  }) {
    _prefillCounter += 1;
    _prefill = NewOrderPrefill(
      nonce: _prefillCounter,
      client: client,
      appliance: appliance,
    );
    _pushTab(tabNewOrder);
    notifyListeners();
  }

  Future<List<ClientModel>> searchClientSuggestions(String query) {
    return _repository.searchClients(query);
  }

  Future<List<ApplianceModel>> getClientAppliances(int clientId) {
    return _repository.getClientAppliances(clientId);
  }

  Future<ServiceOrderView> createOrderAndOpenHistory({
    int? existingClientId,
    required String clientName,
    String? clientPhone,
    String? clientAddress,
    int? existingApplianceId,
    required String applianceType,
    String? applianceBrandModel,
    String? applianceNotes,
    required DateTime serviceDate,
    required String defectDescription,
    required String partsReplaced,
    required int amountCents,
    required bool noWarranty,
    required int warrantyMonths,
    List<ExpenseModel> expenses = const <ExpenseModel>[],
  }) async {
    final created = await _repository.createCompleteOrder(
      existingClientId: existingClientId,
      clientName: clientName,
      clientPhone: clientPhone,
      clientAddress: clientAddress,
      existingApplianceId: existingApplianceId,
      applianceType: applianceType,
      applianceBrandModel: applianceBrandModel,
      applianceNotes: applianceNotes,
      serviceDate: serviceDate,
      defectDescription: defectDescription,
      partsReplaced: partsReplaced,
      amountCents: amountCents,
      noWarranty: noWarranty,
      warrantyMonths: warrantyMonths,
      expenses: expenses,
    );

    _orders = await _repository.searchOrders(_searchQuery);
    _selectedClientId = created.clientId;
    _clientHistoryOrders = await _repository.getClientOrders(created.clientId);
    _selectedOrder = created;
    await _refreshWalletReportInternal();
    _prefillCounter += 1;
    _prefill = NewOrderPrefill(nonce: _prefillCounter);
    _pushTab(tabHistory);
    notifyListeners();
    return created;
  }

  Future<ServiceOrderView> updateOrder({
    required int orderId,
    required int clientId,
    required int applianceId,
    required String clientName,
    String? clientPhone,
    String? clientAddress,
    required String applianceType,
    String? applianceBrandModel,
    String? applianceNotes,
    required DateTime serviceDate,
    required String defectDescription,
    required String partsReplaced,
    required int amountCents,
    required bool noWarranty,
    required int warrantyMonths,
    List<ExpenseModel> expenses = const <ExpenseModel>[],
  }) async {
    final updated = await _repository.updateCompleteOrder(
      orderId: orderId,
      clientId: clientId,
      applianceId: applianceId,
      clientName: clientName,
      clientPhone: clientPhone,
      clientAddress: clientAddress,
      applianceType: applianceType,
      applianceBrandModel: applianceBrandModel,
      applianceNotes: applianceNotes,
      serviceDate: serviceDate,
      defectDescription: defectDescription,
      partsReplaced: partsReplaced,
      amountCents: amountCents,
      noWarranty: noWarranty,
      warrantyMonths: warrantyMonths,
      expenses: expenses,
    );

    _orders = await _repository.searchOrders(_searchQuery);
    _selectedClientId = updated.clientId;
    _clientHistoryOrders = await _repository.getClientOrders(updated.clientId);
    _selectedOrder = updated;
    await _refreshWalletReportInternal();
    notifyListeners();
    return updated;
  }

  Future<void> deleteOrder(int orderId) async {
    await _repository.deleteOrder(orderId);
    await refreshOrders();
    if (_selectedClientId == null && _orders.isNotEmpty) {
      final latest = _orders.first;
      _selectedClientId = latest.clientId;
      _clientHistoryOrders = await _repository.getClientOrders(latest.clientId);
      _selectedOrder = _clientHistoryOrders.isNotEmpty
          ? _clientHistoryOrders.first
          : latest;
      notifyListeners();
    }
  }

  Future<void> saveSettings(AppSettings newSettings) async {
    await _repository.saveSettings(newSettings);
    _settings = newSettings;
    notifyListeners();
  }

  Future<void> setLanguage(AppLanguage newLanguage) async {
    if (_settings.language == newLanguage) return;
    final updated = _settings.copyWith(languageCode: newLanguage.code);
    await _repository.saveSettings(updated);
    _settings = updated;
    notifyListeners();
  }

  Future<File> exportBackupFile() {
    return _backupService.createExportFile();
  }

  BackupPayload parseAndValidateBackup(String jsonContent) {
    return _backupService.parseAndValidate(jsonContent, l10n: l10n);
  }

  Future<void> restoreBackup(BackupPayload payload) async {
    await _backupService.restorePayload(payload);
    _settings = await _repository.loadSettings();
    _searchQuery = '';
    _orders = await _repository.getRecentOrders(limit: 10);

    if (_orders.isNotEmpty) {
      final latest = _orders.first;
      _selectedClientId = latest.clientId;
      _clientHistoryOrders = await _repository.getClientOrders(latest.clientId);
      _selectedOrder = _clientHistoryOrders.isNotEmpty
          ? _clientHistoryOrders.first
          : latest;
    } else {
      _selectedClientId = null;
      _clientHistoryOrders = const <ServiceOrderView>[];
      _selectedOrder = null;
    }
    await _refreshWalletReportInternal();
    notifyListeners();
  }

  String formatWhatsAppReceipt(ServiceOrderView view) {
    return WhatsAppReceiptFormatter.format(
      clientName: view.client.name,
      clientPhone: view.client.phone,
      applianceType: view.appliance.type,
      applianceBrandModel: view.appliance.brandModel,
      serviceDate: view.order.serviceDateTime,
      defectDescription: view.order.defectDescription,
      partsReplaced: view.order.partsReplaced,
      amountCents: view.order.amountCents,
      noWarranty: view.order.noWarranty,
      warrantyMonths: view.order.warrantyMonths,
      warrantyEndDate: view.order.warrantyEndDateTime,
      technicianName: _settings.technicianName,
      technicianPhone: _settings.technicianPhone,
      l10n: l10n,
    );
  }
}
