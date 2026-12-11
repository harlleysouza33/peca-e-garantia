import 'dart:io';

import 'package:flutter/foundation.dart';

import '../../core/utils/whatsapp_formatter.dart';
import '../../data/models/app_settings.dart';
import '../../data/models/appliance_model.dart';
import '../../data/models/client_model.dart';
import '../../data/models/service_order_view.dart';
import '../../data/repositories/service_repository.dart';
import '../../data/services/json_backup_service.dart';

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

  final ServiceRepository _repository;
  final JsonBackupService _backupService;

  final List<int> _tabHistory = <int>[0];
  bool _isInitialized = false;
  bool _isLoading = false;

  String _searchQuery = '';
  List<ServiceOrderView> _orders = const <ServiceOrderView>[];

  int? _selectedClientId;
  List<ServiceOrderView> _clientHistoryOrders = const <ServiceOrderView>[];
  ServiceOrderView? _selectedOrder;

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

  AppSettings get settings => _settings;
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

      _isInitialized = true;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void _pushTab(int index) {
    if (index < 0 || index > 3 || _tabHistory.last == index) return;
    _tabHistory.add(index);
  }

  void setTabIndex(int index) {
    if (index < 0 || index > 3 || index == currentTabIndex) return;
    _pushTab(index);
    notifyListeners();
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
    _pushTab(2);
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
    _pushTab(1);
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
    );

    _orders = await _repository.searchOrders(_searchQuery);
    _selectedClientId = created.clientId;
    _clientHistoryOrders = await _repository.getClientOrders(created.clientId);
    _selectedOrder = created;
    _prefillCounter += 1;
    _prefill = NewOrderPrefill(nonce: _prefillCounter);
    _pushTab(2);
    notifyListeners();
    return created;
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

  Future<File> exportBackupFile() {
    return _backupService.createExportFile();
  }

  BackupPayload parseAndValidateBackup(String jsonContent) {
    return _backupService.parseAndValidate(jsonContent);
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
    );
  }
}
