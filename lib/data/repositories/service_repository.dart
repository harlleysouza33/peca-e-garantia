import 'package:shared_preferences/shared_preferences.dart';

import '../../core/utils/warranty_calculator.dart';
import '../database/app_database.dart';
import '../models/app_settings.dart';
import '../models/appliance_model.dart';
import '../models/client_model.dart';
import '../models/service_order_model.dart';
import '../models/service_order_view.dart';

class ServiceRepository {
  ServiceRepository({
    required this._appDatabase,
    Future<SharedPreferences> Function()? prefsProvider,
  }) : _prefsProvider = prefsProvider ?? SharedPreferences.getInstance;

  final AppDatabase _appDatabase;
  final Future<SharedPreferences> Function() _prefsProvider;

  static const String _joinedSelect = '''
    SELECT
      so.id AS order_id,
      so.appliance_id AS appliance_id,
      so.service_date AS service_date,
      so.defect_description AS defect_description,
      so.parts_replaced AS parts_replaced,
      so.amount_cents AS amount_cents,
      so.no_warranty AS no_warranty,
      so.warranty_months AS warranty_months,
      so.warranty_end_date AS warranty_end_date,
      so.created_at AS order_created_at,
      a.type AS appliance_type,
      a.brand_model AS appliance_brand_model,
      a.notes AS appliance_notes,
      c.id AS client_id,
      c.name AS client_name,
      c.phone AS client_phone,
      c.address AS client_address,
      c.created_at AS client_created_at
    FROM service_orders so
    INNER JOIN appliances a ON a.id = so.appliance_id
    INNER JOIN clients c ON c.id = a.client_id
  ''';

  /// Returns the most recent [limit] service orders ordered by
  /// `service_date DESC, id DESC`.
  Future<List<ServiceOrderView>> getRecentOrders({int limit = 10}) async {
    final db = await _appDatabase.database;
    final rows = await db.rawQuery(
      '$_joinedSelect ORDER BY so.service_date DESC, so.id DESC LIMIT ?',
      <Object?>[limit],
    );
    return rows.map(ServiceOrderView.fromJoinedMap).toList();
  }

  /// Searches service orders in real time by client name, phone, address,
  /// appliance type or appliance brand/model.
  /// If [query] is blank, returns the 10 most recent orders.
  Future<List<ServiceOrderView>> searchOrders(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      return getRecentOrders(limit: 10);
    }

    final db = await _appDatabase.database;
    final tokens = trimmed
        .split(RegExp(r'\s+'))
        .where((token) => token.isNotEmpty)
        .toList();

    final whereClauses = <String>[];
    final args = <Object?>[];

    for (final token in tokens) {
      final likePattern = '%${token.toLowerCase()}%';
      whereClauses.add('''
        (
          LOWER(COALESCE(c.name, '')) LIKE ? OR
          LOWER(COALESCE(c.phone, '')) LIKE ? OR
          LOWER(COALESCE(c.address, '')) LIKE ? OR
          LOWER(COALESCE(a.type, '')) LIKE ? OR
          LOWER(COALESCE(a.brand_model, '')) LIKE ?
        )
      ''');
      args.addAll(<Object?>[
        likePattern,
        likePattern,
        likePattern,
        likePattern,
        likePattern,
      ]);
    }

    final rows = await db.rawQuery(
      '$_joinedSelect WHERE ${whereClauses.join(' AND ')} '
      'ORDER BY so.service_date DESC, so.id DESC',
      args,
    );
    return rows.map(ServiceOrderView.fromJoinedMap).toList();
  }

  /// Returns all service orders for a specific client.
  Future<List<ServiceOrderView>> getClientOrders(int clientId) async {
    final db = await _appDatabase.database;
    final rows = await db.rawQuery(
      '$_joinedSelect WHERE c.id = ? ORDER BY so.service_date DESC, so.id DESC',
      <Object?>[clientId],
    );
    return rows.map(ServiceOrderView.fromJoinedMap).toList();
  }

  /// Fetches a single service order by ID.
  Future<ServiceOrderView?> getOrderById(int orderId) async {
    final db = await _appDatabase.database;
    final rows = await db.rawQuery(
      '$_joinedSelect WHERE so.id = ? LIMIT 1',
      <Object?>[orderId],
    );
    if (rows.isEmpty) {
      return null;
    }
    return ServiceOrderView.fromJoinedMap(rows.first);
  }

  /// Suggests existing clients by name or phone for quick selection during
  /// new order creation.
  Future<List<ClientModel>> searchClients(String query, {int limit = 6}) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      return const <ClientModel>[];
    }

    final db = await _appDatabase.database;
    final likePattern = '%${trimmed.toLowerCase()}%';
    final rows = await db.rawQuery(
      '''
      SELECT * FROM clients
      WHERE LOWER(name) LIKE ? OR LOWER(COALESCE(phone, '')) LIKE ?
      ORDER BY id DESC
      LIMIT ?
      ''',
      <Object?>[likePattern, likePattern, limit],
    );
    return rows.map(ClientModel.fromMap).toList();
  }

  /// Lists all appliances registered for [clientId].
  Future<List<ApplianceModel>> getClientAppliances(int clientId) async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      'appliances',
      where: 'client_id = ?',
      whereArgs: <Object?>[clientId],
      orderBy: 'id DESC',
    );
    return rows.map(ApplianceModel.fromMap).toList();
  }

  /// Creates (or reuses/updates) Client + Appliance + Service Order in one
  /// atomic transaction and returns the complete [ServiceOrderView].
  Future<ServiceOrderView> createCompleteOrder({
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
    final db = await _appDatabase.database;
    final nowIso = DateTime.now().toIso8601String();
    final serviceDateIso = WarrantyCalculator.formatIsoDate(serviceDate);
    final effectiveMonths = noWarranty
        ? 0
        : warrantyMonths.clamp(
            WarrantyCalculator.minMonths,
            WarrantyCalculator.maxMonths,
          );
    final warrantyEndDate = WarrantyCalculator.calculateEndDate(
      serviceDate,
      warrantyMonths: effectiveMonths,
      noWarranty: noWarranty,
    );
    final warrantyEndIso = warrantyEndDate != null
        ? WarrantyCalculator.formatIsoDate(warrantyEndDate)
        : null;

    final orderId = await db.transaction<int>((txn) async {
      late final int clientId;
      if (existingClientId != null) {
        clientId = existingClientId;
        await txn.update(
          'clients',
          <String, Object?>{
            'name': clientName.trim(),
            'phone': _emptyToNull(clientPhone),
            'address': _emptyToNull(clientAddress),
          },
          where: 'id = ?',
          whereArgs: <Object?>[clientId],
        );
      } else {
        final client = ClientModel(
          name: clientName.trim(),
          phone: _emptyToNull(clientPhone),
          address: _emptyToNull(clientAddress),
          createdAt: nowIso,
        );
        clientId = await txn.insert('clients', client.toMap(includeId: false));
      }

      late final int applianceId;
      if (existingApplianceId != null) {
        applianceId = existingApplianceId;
        await txn.update(
          'appliances',
          <String, Object?>{
            'type': applianceType.trim(),
            'brand_model': _emptyToNull(applianceBrandModel),
            'notes': _emptyToNull(applianceNotes),
          },
          where: 'id = ? AND client_id = ?',
          whereArgs: <Object?>[applianceId, clientId],
        );
      } else {
        final appliance = ApplianceModel(
          clientId: clientId,
          type: applianceType.trim(),
          brandModel: _emptyToNull(applianceBrandModel),
          notes: _emptyToNull(applianceNotes),
        );
        applianceId =
            await txn.insert('appliances', appliance.toMap(includeId: false));
      }

      final order = ServiceOrderModel(
        applianceId: applianceId,
        serviceDate: serviceDateIso,
        defectDescription: defectDescription.trim(),
        partsReplaced: partsReplaced.trim(),
        amountCents: amountCents,
        noWarranty: noWarranty,
        warrantyMonths: effectiveMonths,
        warrantyEndDate: warrantyEndIso,
        createdAt: nowIso,
      );

      return txn.insert('service_orders', order.toMap(includeId: false));
    });

    final created = await getOrderById(orderId);
    if (created == null) {
      throw StateError('Falha ao recuperar a ordem de serviço recém-criada.');
    }
    return created;
  }

  /// Deletes a single service order by ID.
  Future<void> deleteOrder(int orderId) async {
    final db = await _appDatabase.database;
    await db.delete(
      'service_orders',
      where: 'id = ?',
      whereArgs: <Object?>[orderId],
    );
  }

  /// Loads persisted settings from SharedPreferences.
  Future<AppSettings> loadSettings() async {
    final prefs = await _prefsProvider();
    final months =
        prefs.getInt(AppSettings.keyDefaultWarrantyMonths) ?? 3;
    final noWarranty =
        prefs.getBool(AppSettings.keyDefaultNoWarranty) ?? false;
    final techName = prefs.getString(AppSettings.keyTechnicianName) ?? '';
    final techPhone = prefs.getString(AppSettings.keyTechnicianPhone) ?? '';

    return AppSettings(
      defaultWarrantyMonths: months.clamp(
        WarrantyCalculator.minMonths,
        WarrantyCalculator.maxMonths,
      ),
      defaultNoWarranty: noWarranty,
      technicianName: techName,
      technicianPhone: techPhone,
    );
  }

  /// Saves settings to SharedPreferences.
  Future<void> saveSettings(AppSettings settings) async {
    final prefs = await _prefsProvider();
    await prefs.setInt(
      AppSettings.keyDefaultWarrantyMonths,
      settings.defaultWarrantyMonths.clamp(
        WarrantyCalculator.minMonths,
        WarrantyCalculator.maxMonths,
      ),
    );
    await prefs.setBool(
      AppSettings.keyDefaultNoWarranty,
      settings.defaultNoWarranty,
    );
    await prefs.setString(
      AppSettings.keyTechnicianName,
      settings.technicianName.trim(),
    );
    await prefs.setString(
      AppSettings.keyTechnicianPhone,
      settings.technicianPhone.trim(),
    );
  }

  /// Reads all raw tables for JSON backup export.
  Future<({
    List<ClientModel> clients,
    List<ApplianceModel> appliances,
    List<ServiceOrderModel> serviceOrders,
  })> getAllRawData() async {
    final db = await _appDatabase.database;
    final clientRows = await db.query('clients', orderBy: 'id ASC');
    final applianceRows = await db.query('appliances', orderBy: 'id ASC');
    final orderRows = await db.query('service_orders', orderBy: 'id ASC');

    return (
      clients: clientRows.map(ClientModel.fromMap).toList(),
      appliances: applianceRows.map(ApplianceModel.fromMap).toList(),
      serviceOrders: orderRows.map(ServiceOrderModel.fromMap).toList(),
    );
  }

  /// Replaces all local SQLite records and settings atomically during backup
  /// restoration.
  Future<void> replaceAllData({
    required List<ClientModel> clients,
    required List<ApplianceModel> appliances,
    required List<ServiceOrderModel> serviceOrders,
    required AppSettings settings,
  }) async {
    final db = await _appDatabase.database;

    await db.transaction((txn) async {
      await txn.delete('service_orders');
      await txn.delete('appliances');
      await txn.delete('clients');

      for (final client in clients) {
        await txn.insert('clients', client.toMap(includeId: true));
      }
      for (final appliance in appliances) {
        await txn.insert('appliances', appliance.toMap(includeId: true));
      }
      for (final order in serviceOrders) {
        await txn.insert('service_orders', order.toMap(includeId: true));
      }
    });

    await saveSettings(settings);
  }

  static String? _emptyToNull(String? value) {
    final trimmed = value?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }
}
