import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/utils/warranty_calculator.dart';
import '../database/app_database.dart';
import '../models/app_settings.dart';
import '../models/appliance_model.dart';
import '../models/client_model.dart';
import '../models/expense_model.dart';
import '../models/service_order_model.dart';
import '../models/service_order_view.dart';
import '../models/wallet_models.dart';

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

  Future<List<ServiceOrderView>> _attachExpenses(
    Database db,
    List<ServiceOrderView> views,
  ) async {
    if (views.isEmpty) return views;
    final orderIds = views.map((v) => v.orderId).toList();
    final placeholders = List<String>.filled(orderIds.length, '?').join(', ');
    final expenseRows = await db.rawQuery(
      'SELECT * FROM service_order_expenses '
      'WHERE service_order_id IN ($placeholders) '
      'ORDER BY id ASC',
      orderIds,
    );

    final byOrderId = <int, List<ExpenseModel>>{};
    for (final row in expenseRows) {
      final expense = ExpenseModel.fromMap(row);
      final orderId = expense.serviceOrderId;
      if (orderId != null) {
        byOrderId.putIfAbsent(orderId, () => <ExpenseModel>[]).add(expense);
      }
    }

    return views
        .map(
          (view) => view.copyWith(
            expenses: byOrderId[view.orderId] ?? const <ExpenseModel>[],
          ),
        )
        .toList();
  }

  /// Returns the most recent [limit] service orders ordered by
  /// `service_date DESC, id DESC`.
  Future<List<ServiceOrderView>> getRecentOrders({int limit = 10}) async {
    final db = await _appDatabase.database;
    final rows = await db.rawQuery(
      '$_joinedSelect ORDER BY so.service_date DESC, so.id DESC LIMIT ?',
      <Object?>[limit],
    );
    final views = rows.map(ServiceOrderView.fromJoinedMap).toList();
    return _attachExpenses(db, views);
  }

  /// Searches service orders in real time by client name, phone, address,
  /// appliance type (including localized aliases) or appliance brand/model.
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
      final canonicalTypes =
          AppLocalizations.matchingCanonicalApplianceTypes(token);

      final orParts = <String>[
        "LOWER(COALESCE(c.name, '')) LIKE ?",
        "LOWER(COALESCE(c.phone, '')) LIKE ?",
        "LOWER(COALESCE(c.address, '')) LIKE ?",
        "LOWER(COALESCE(a.type, '')) LIKE ?",
        "LOWER(COALESCE(a.brand_model, '')) LIKE ?",
      ];
      args.addAll(<Object?>[
        likePattern,
        likePattern,
        likePattern,
        likePattern,
        likePattern,
      ]);

      for (final canonical in canonicalTypes) {
        orParts.add("LOWER(COALESCE(a.type, '')) = ?");
        args.add(canonical.toLowerCase());
      }

      whereClauses.add('(${orParts.join(' OR ')})');
    }

    final rows = await db.rawQuery(
      '$_joinedSelect WHERE ${whereClauses.join(' AND ')} '
      'ORDER BY so.service_date DESC, so.id DESC',
      args,
    );
    final views = rows.map(ServiceOrderView.fromJoinedMap).toList();
    return _attachExpenses(db, views);
  }

  /// Returns all service orders for a specific client.
  Future<List<ServiceOrderView>> getClientOrders(int clientId) async {
    final db = await _appDatabase.database;
    final rows = await db.rawQuery(
      '$_joinedSelect WHERE c.id = ? ORDER BY so.service_date DESC, so.id DESC',
      <Object?>[clientId],
    );
    final views = rows.map(ServiceOrderView.fromJoinedMap).toList();
    return _attachExpenses(db, views);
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
    final views = await _attachExpenses(
      db,
      <ServiceOrderView>[ServiceOrderView.fromJoinedMap(rows.first)],
    );
    return views.first;
  }

  /// Aggregates financial data per client within [startDate]..[endDate]
  /// inclusive for the Wallet screen.
  Future<WalletReport> getWalletReport({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final db = await _appDatabase.database;
    final startIso = WarrantyCalculator.formatIsoDate(startDate);
    final endIso = WarrantyCalculator.formatIsoDate(endDate);

    final rows = await db.rawQuery(
      '''
      SELECT
        c.id AS client_id,
        c.name AS client_name,
        COUNT(so.id) AS order_count,
        COALESCE(SUM(so.amount_cents), 0) AS charged_cents,
        COALESCE(SUM(COALESCE(exp.total_expense_cents, 0)), 0) AS expenses_cents
      FROM service_orders so
      INNER JOIN appliances a ON a.id = so.appliance_id
      INNER JOIN clients c ON c.id = a.client_id
      LEFT JOIN (
        SELECT service_order_id, SUM(amount_cents) AS total_expense_cents
        FROM service_order_expenses
        GROUP BY service_order_id
      ) exp ON exp.service_order_id = so.id
      WHERE so.service_date >= ? AND so.service_date <= ?
      GROUP BY c.id, c.name
      ORDER BY charged_cents DESC, c.name ASC
      ''',
      <Object?>[startIso, endIso],
    );

    return WalletReport(
      startDate: WarrantyCalculator.dateOnly(startDate),
      endDate: WarrantyCalculator.dateOnly(endDate),
      rows: rows.map(ClientWalletRow.fromMap).toList(),
    );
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

  /// Creates (or reuses/updates) Client + Appliance + Service Order + Expenses
  /// in one atomic transaction and returns the complete [ServiceOrderView].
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
    List<ExpenseModel> expenses = const <ExpenseModel>[],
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

      final insertedOrderId =
          await txn.insert('service_orders', order.toMap(includeId: false));

      for (final expense in expenses) {
        if (expense.description.trim().isEmpty && expense.amountCents <= 0) {
          continue;
        }
        await txn.insert(
          'service_order_expenses',
          expense
              .copyWith(serviceOrderId: insertedOrderId)
              .toMap(includeId: false),
        );
      }

      return insertedOrderId;
    });

    final created = await getOrderById(orderId);
    if (created == null) {
      throw StateError('Falha ao recuperar a ordem de serviço recém-criada.');
    }
    return created;
  }

  /// Updates Client, Appliance, Service Order and Expenses atomically in a
  /// single transaction and returns the refreshed [ServiceOrderView].
  Future<ServiceOrderView> updateCompleteOrder({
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
    final db = await _appDatabase.database;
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

    await db.transaction((txn) async {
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

      await txn.update(
        'service_orders',
        <String, Object?>{
          'service_date': serviceDateIso,
          'defect_description': defectDescription.trim(),
          'parts_replaced': partsReplaced.trim(),
          'amount_cents': amountCents,
          'no_warranty': noWarranty ? 1 : 0,
          'warranty_months': effectiveMonths,
          'warranty_end_date': warrantyEndIso,
        },
        where: 'id = ?',
        whereArgs: <Object?>[orderId],
      );

      await txn.delete(
        'service_order_expenses',
        where: 'service_order_id = ?',
        whereArgs: <Object?>[orderId],
      );

      for (final expense in expenses) {
        if (expense.description.trim().isEmpty && expense.amountCents <= 0) {
          continue;
        }
        await txn.insert(
          'service_order_expenses',
          expense.copyWith(serviceOrderId: orderId).toMap(includeId: false),
        );
      }
    });

    final updated = await getOrderById(orderId);
    if (updated == null) {
      throw StateError('Falha ao recuperar a ordem de serviço atualizada.');
    }
    return updated;
  }

  /// Deletes a single service order by ID (cascade removes expenses).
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
    final langCode = prefs.getString(AppSettings.keyLanguageCode) ?? 'pt';

    return AppSettings(
      defaultWarrantyMonths: months.clamp(
        WarrantyCalculator.minMonths,
        WarrantyCalculator.maxMonths,
      ),
      defaultNoWarranty: noWarranty,
      technicianName: techName,
      technicianPhone: techPhone,
      languageCode: AppLanguage.fromCode(langCode).code,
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
    await prefs.setString(
      AppSettings.keyLanguageCode,
      settings.language.code,
    );
  }

  /// Reads all raw tables for JSON backup export.
  Future<({
    List<ClientModel> clients,
    List<ApplianceModel> appliances,
    List<ServiceOrderModel> serviceOrders,
    List<ExpenseModel> expenses,
  })> getAllRawData() async {
    final db = await _appDatabase.database;
    final clientRows = await db.query('clients', orderBy: 'id ASC');
    final applianceRows = await db.query('appliances', orderBy: 'id ASC');
    final orderRows = await db.query('service_orders', orderBy: 'id ASC');
    final expenseRows =
        await db.query('service_order_expenses', orderBy: 'id ASC');

    return (
      clients: clientRows.map(ClientModel.fromMap).toList(),
      appliances: applianceRows.map(ApplianceModel.fromMap).toList(),
      serviceOrders: orderRows.map(ServiceOrderModel.fromMap).toList(),
      expenses: expenseRows.map(ExpenseModel.fromMap).toList(),
    );
  }

  /// Replaces all local SQLite records and settings atomically during backup
  /// restoration.
  Future<void> replaceAllData({
    required List<ClientModel> clients,
    required List<ApplianceModel> appliances,
    required List<ServiceOrderModel> serviceOrders,
    List<ExpenseModel> expenses = const <ExpenseModel>[],
    required AppSettings settings,
  }) async {
    final db = await _appDatabase.database;

    await db.transaction((txn) async {
      await txn.delete('service_order_expenses');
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
      for (final expense in expenses) {
        await txn.insert(
          'service_order_expenses',
          expense.toMap(includeId: expense.id != null),
        );
      }
    });

    await saveSettings(settings);
  }

  static String? _emptyToNull(String? value) {
    final trimmed = value?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }
}
