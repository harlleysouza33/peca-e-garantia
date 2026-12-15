import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/utils/warranty_calculator.dart';
import '../models/app_settings.dart';
import '../models/appliance_model.dart';
import '../models/client_model.dart';
import '../models/expense_model.dart';
import '../models/service_order_model.dart';
import '../repositories/service_repository.dart';

class BackupPayload {
  const BackupPayload({
    required this.schemaVersion,
    required this.exportedAt,
    required this.settings,
    required this.clients,
    required this.appliances,
    required this.serviceOrders,
    this.expenses = const <ExpenseModel>[],
  });

  final int schemaVersion;
  final String exportedAt;
  final AppSettings settings;
  final List<ClientModel> clients;
  final List<ApplianceModel> appliances;
  final List<ServiceOrderModel> serviceOrders;
  final List<ExpenseModel> expenses;
}

class JsonBackupService {
  JsonBackupService({required this._repository});

  static const int currentSchemaVersion = 2;
  static const String appIdentifier = 'peca_e_garantia';

  final ServiceRepository _repository;

  /// Serializes settings, clients, appliances, service orders and expenses
  /// into readable, unencrypted UTF-8 JSON.
  Future<String> buildBackupJson() async {
    final settings = await _repository.loadSettings();
    final raw = await _repository.getAllRawData();

    final payload = <String, Object?>{
      'schema_version': currentSchemaVersion,
      'app': appIdentifier,
      'exported_at': DateTime.now().toIso8601String(),
      'settings': settings.toJson(),
      'clients': raw.clients.map((c) => c.toMap(includeId: true)).toList(),
      'appliances':
          raw.appliances.map((a) => a.toMap(includeId: true)).toList(),
      'service_orders':
          raw.serviceOrders.map((o) => o.toMap(includeId: true)).toList(),
      'service_order_expenses':
          raw.expenses.map((e) => e.toMap(includeId: true)).toList(),
    };

    const encoder = JsonEncoder.withIndent('  ');
    return encoder.convert(payload);
  }

  /// Writes the backup JSON to a timestamped file in temporary storage so it
  /// can be shared or saved via native system dialogs.
  Future<File> createExportFile({Directory? targetDirectory}) async {
    final jsonString = await buildBackupJson();
    final dir = targetDirectory ?? await getTemporaryDirectory();
    final now = DateTime.now();
    final stamp =
        '${now.year.toString().padLeft(4, '0')}'
        '${now.month.toString().padLeft(2, '0')}'
        '${now.day.toString().padLeft(2, '0')}_'
        '${now.hour.toString().padLeft(2, '0')}'
        '${now.minute.toString().padLeft(2, '0')}'
        '${now.second.toString().padLeft(2, '0')}';

    final fileName = 'backup_peca_e_garantia_$stamp.json';
    final file = File(p.join(dir.path, fileName));
    await file.writeAsString(jsonString, encoding: utf8, flush: true);
    return file;
  }

  /// Parses and validates the schema and referential integrity of an imported
  /// JSON backup before prompting user confirmation.
  /// Remains backward-compatible with schema v1 backups without expenses.
  BackupPayload parseAndValidate(
    String jsonContent, {
    AppLocalizations l10n = AppLocalizations.pt,
  }) {
    final Object? decoded;
    try {
      decoded = jsonDecode(jsonContent);
    } catch (_) {
      throw FormatException(l10n.backupErrorInvalidJson);
    }

    if (decoded is! Map<String, dynamic>) {
      throw FormatException(l10n.backupErrorRootObject);
    }

    final schemaVersion = (decoded['schema_version'] as num?)?.toInt() ?? 1;
    if (schemaVersion < 1) {
      throw FormatException(l10n.backupErrorUnsupportedVersion);
    }

    final rawClients = decoded['clients'];
    final rawAppliances = decoded['appliances'];
    final rawOrders = decoded['service_orders'];

    if (rawClients is! List || rawAppliances is! List || rawOrders is! List) {
      throw FormatException(l10n.backupErrorMissingLists);
    }

    final rawSettings = decoded['settings'];
    final settings = rawSettings is Map<String, dynamic>
        ? AppSettings.fromJson(rawSettings)
        : const AppSettings();

    final clients = <ClientModel>[];
    final clientIds = <int>{};
    for (final entry in rawClients) {
      if (entry is! Map<String, dynamic>) {
        throw FormatException(l10n.backupErrorInvalidClient);
      }
      final client = ClientModel.fromMap(entry);
      if (client.id == null || client.name.trim().isEmpty) {
        throw FormatException(l10n.backupErrorClientMissingFields);
      }
      if (!clientIds.add(client.id!)) {
        throw FormatException(l10n.backupErrorDuplicateClientId(client.id!));
      }
      clients.add(client);
    }

    final appliances = <ApplianceModel>[];
    final applianceIds = <int>{};
    for (final entry in rawAppliances) {
      if (entry is! Map<String, dynamic>) {
        throw FormatException(l10n.backupErrorInvalidAppliance);
      }
      if (entry['client_id'] is! num) {
        throw FormatException(l10n.backupErrorApplianceMissingClient);
      }
      final appliance = ApplianceModel.fromMap(entry);
      if (appliance.id == null || appliance.type.trim().isEmpty) {
        throw FormatException(l10n.backupErrorApplianceMissingFields);
      }
      if (!clientIds.contains(appliance.clientId)) {
        throw FormatException(
          l10n.backupErrorApplianceOrphan(appliance.id!, appliance.clientId),
        );
      }
      if (!applianceIds.add(appliance.id!)) {
        throw FormatException(
          l10n.backupErrorDuplicateApplianceId(appliance.id!),
        );
      }
      appliances.add(appliance);
    }

    final serviceOrders = <ServiceOrderModel>[];
    final orderIds = <int>{};
    for (final entry in rawOrders) {
      if (entry is! Map<String, dynamic>) {
        throw FormatException(l10n.backupErrorInvalidOrder);
      }
      if (entry['appliance_id'] is! num || entry['service_date'] is! String) {
        throw FormatException(l10n.backupErrorOrderMissingFields);
      }
      final order = ServiceOrderModel.fromMap(entry);
      if (order.id == null) {
        throw FormatException(l10n.backupErrorOrderMissingId);
      }
      if (!applianceIds.contains(order.applianceId)) {
        throw FormatException(
          l10n.backupErrorOrderOrphan(order.id!, order.applianceId),
        );
      }
      WarrantyCalculator.parseIsoDate(order.serviceDate);
      if (!order.noWarranty && order.warrantyEndDate != null) {
        WarrantyCalculator.parseIsoDate(order.warrantyEndDate!);
      }
      if (!orderIds.add(order.id!)) {
        throw FormatException(l10n.backupErrorDuplicateOrderId(order.id!));
      }
      serviceOrders.add(order);
    }

    final expenses = <ExpenseModel>[];
    final rawExpenses = decoded['service_order_expenses'];
    if (rawExpenses != null) {
      if (rawExpenses is! List) {
        throw FormatException(l10n.backupErrorInvalidExpense);
      }
      for (final entry in rawExpenses) {
        if (entry is! Map<String, dynamic>) {
          throw FormatException(l10n.backupErrorInvalidExpense);
        }
        final expense = ExpenseModel.fromMap(entry);
        if (expense.serviceOrderId == null) {
          throw FormatException(l10n.backupErrorInvalidExpense);
        }
        if (!orderIds.contains(expense.serviceOrderId)) {
          throw FormatException(
            l10n.backupErrorExpenseOrphan(expense.serviceOrderId!),
          );
        }
        expenses.add(expense);
      }
    }

    return BackupPayload(
      schemaVersion: schemaVersion,
      exportedAt: (decoded['exported_at'] as String?) ?? '',
      settings: settings,
      clients: clients,
      appliances: appliances,
      serviceOrders: serviceOrders,
      expenses: expenses,
    );
  }

  /// Restores validated backup data, replacing all current local records.
  Future<void> restorePayload(BackupPayload payload) async {
    await _repository.replaceAllData(
      clients: payload.clients,
      appliances: payload.appliances,
      serviceOrders: payload.serviceOrders,
      expenses: payload.expenses,
      settings: payload.settings,
    );
  }
}
