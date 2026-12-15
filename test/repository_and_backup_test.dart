import 'package:flutter_test/flutter_test.dart';
import 'package:peca_e_garantia/core/l10n/app_localizations.dart';
import 'package:peca_e_garantia/data/database/app_database.dart';
import 'package:peca_e_garantia/data/models/app_settings.dart';
import 'package:peca_e_garantia/data/models/expense_model.dart';
import 'package:peca_e_garantia/data/repositories/service_repository.dart';
import 'package:peca_e_garantia/data/services/json_backup_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  late AppDatabase appDb;
  late ServiceRepository repository;
  late JsonBackupService backupService;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    appDb = AppDatabase(
      customPath: inMemoryDatabasePath,
      databaseFactoryOverride: databaseFactoryFfi,
    );
    repository = ServiceRepository(appDatabase: appDb);
    backupService = JsonBackupService(repository: repository);
  });

  tearDown(() async {
    await appDb.close();
  });

  test('retorna exatamente as 10 OS mais recentes ordenadas por data DESC, id DESC', () async {
    for (var i = 1; i <= 12; i++) {
      await repository.createCompleteOrder(
        clientName: 'Cliente $i',
        clientPhone: '119999900${i.toString().padLeft(2, '0')}',
        clientAddress: 'Rua $i, nº $i',
        applianceType: 'Geladeira',
        applianceBrandModel: 'Modelo $i',
        serviceDate: DateTime(2026, 1, i),
        defectDescription: 'Defeito $i',
        partsReplaced: 'Peça $i',
        amountCents: i * 10000,
        noWarranty: false,
        warrantyMonths: 3,
      );
    }

    final recent = await repository.getRecentOrders(limit: 10);
    expect(recent.length, 10);
    expect(recent.first.client.name, 'Cliente 12');
    expect(recent.last.client.name, 'Cliente 3');
  });

  test('filtra OS por nome, telefone, endereço, tipo e marca/modelo', () async {
    await repository.createCompleteOrder(
      clientName: 'Ana Paula',
      clientPhone: '11987654321',
      clientAddress: 'Av Paulista, 1000',
      applianceType: 'Máquina de Lavar',
      applianceBrandModel: 'Electrolux LAC13',
      serviceDate: DateTime(2026, 4, 1),
      defectDescription: 'Não centrifuga',
      partsReplaced: 'Bomba de drenagem',
      amountCents: 24000,
      noWarranty: false,
      warrantyMonths: 6,
    );
    await repository.createCompleteOrder(
      clientName: 'Roberto Lima',
      clientPhone: '21911112222',
      clientAddress: 'Rua das Flores, 50',
      applianceType: 'Fogão',
      applianceBrandModel: 'Consul CFO4',
      serviceDate: DateTime(2026, 4, 2),
      defectDescription: 'Acendedor falhando',
      partsReplaced: 'Usina ignição',
      amountCents: 15000,
      noWarranty: true,
      warrantyMonths: 0,
    );

    expect((await repository.searchOrders('Ana')).length, 1);
    expect((await repository.searchOrders('987654321')).length, 1);
    expect((await repository.searchOrders('Flores')).first.client.name, 'Roberto Lima');
    expect((await repository.searchOrders('Fogão')).first.client.name, 'Roberto Lima');
    expect((await repository.searchOrders('LAC13')).first.client.name, 'Ana Paula');
  });

  test('exporta e restaura backup JSON preservando clientes, aparelhos, OS e configurações', () async {
    await repository.saveSettings(
      const AppSettings(
        defaultWarrantyMonths: 6,
        defaultNoWarranty: false,
        technicianName: 'Oficina Central',
        technicianPhone: '(11) 97777-6666',
      ),
    );

    final firstOrder = await repository.createCompleteOrder(
      clientName: 'Carlos Mendes',
      clientPhone: '11955554444',
      clientAddress: 'Rua B, 200',
      applianceType: 'Geladeira',
      applianceBrandModel: 'Brastemp BRM44',
      serviceDate: DateTime(2026, 3, 15),
      defectDescription: 'Compressor não parte',
      partsReplaced: 'Relé PTC e protetor térmico',
      amountCents: 28000,
      noWarranty: false,
      warrantyMonths: 6,
    );

    await repository.createCompleteOrder(
      existingClientId: firstOrder.clientId,
      clientName: firstOrder.client.name,
      clientPhone: firstOrder.client.phone,
      clientAddress: firstOrder.client.address,
      existingApplianceId: firstOrder.applianceId,
      applianceType: firstOrder.appliance.type,
      applianceBrandModel: firstOrder.appliance.brandModel,
      serviceDate: DateTime(2026, 4, 1),
      defectDescription: 'Revisão preventiva',
      partsReplaced: 'Limpeza de dreno',
      amountCents: 12000,
      noWarranty: true,
      warrantyMonths: 0,
    );

    final exportedJson = await backupService.buildBackupJson();
    final parsed = backupService.parseAndValidate(exportedJson);
    expect(parsed.clients.length, 1);
    expect(parsed.appliances.length, 1);
    expect(parsed.serviceOrders.length, 2);
    expect(parsed.settings.defaultWarrantyMonths, 6);
    expect(parsed.settings.technicianName, 'Oficina Central');

    // Wipe database and reset settings
    await repository.replaceAllData(
      clients: const [],
      appliances: const [],
      serviceOrders: const [],
      settings: const AppSettings(),
    );
    expect((await repository.getRecentOrders()).isEmpty, isTrue);

    // Restore backup
    await backupService.restorePayload(parsed);

    final restoredOrders = await repository.getClientOrders(firstOrder.clientId);
    final restoredSettings = await repository.loadSettings();
    expect(restoredOrders.length, 2);
    expect(restoredSettings.defaultWarrantyMonths, 6);
    expect(restoredSettings.technicianName, 'Oficina Central');
  });

  test('rejeita JSON malformado ou com chave estrangeira inválida', () {
    expect(
      () => backupService.parseAndValidate('nao e json'),
      throwsFormatException,
    );

    expect(
      () => backupService.parseAndValidate(
        '{"schema_version":1,"clients":[],"appliances":[{"id":1,"client_id":99,"type":"Fogão"}],"service_orders":[]}',
      ),
      throwsFormatException,
    );
  });

  test('edita todos os campos de cliente, aparelho e OS atomicamente', () async {
    final created = await repository.createCompleteOrder(
      clientName: 'Joao Errado',
      clientPhone: '11000000000',
      clientAddress: 'Rua Antiga, 1',
      applianceType: 'Geladeira',
      applianceBrandModel: 'Modelo Errado',
      applianceNotes: '110V',
      serviceDate: DateTime(2026, 2, 1),
      defectDescription: 'Defeito digitado errado',
      partsReplaced: 'Peça errada',
      amountCents: 10000,
      noWarranty: true,
      warrantyMonths: 0,
    );

    final updated = await repository.updateCompleteOrder(
      orderId: created.orderId,
      clientId: created.clientId,
      applianceId: created.applianceId,
      clientName: 'João Corrigido',
      clientPhone: '11999998888',
      clientAddress: 'Rua Nova, 99',
      applianceType: 'Máquina de Lavar',
      applianceBrandModel: 'Brastemp BWK12',
      applianceNotes: '220V',
      serviceDate: DateTime(2026, 3, 15),
      defectDescription: 'Não drenava água',
      partsReplaced: 'Eletrobomba de drenagem',
      amountCents: 27550,
      noWarranty: false,
      warrantyMonths: 6,
    );

    expect(updated.client.name, 'João Corrigido');
    expect(updated.client.phone, '11999998888');
    expect(updated.client.address, 'Rua Nova, 99');
    expect(updated.appliance.type, 'Máquina de Lavar');
    expect(updated.appliance.brandModel, 'Brastemp BWK12');
    expect(updated.appliance.notes, '220V');
    expect(updated.order.serviceDate, '2026-03-15');
    expect(updated.order.defectDescription, 'Não drenava água');
    expect(updated.order.partsReplaced, 'Eletrobomba de drenagem');
    expect(updated.order.amountCents, 27550);
    expect(updated.order.noWarranty, isFalse);
    expect(updated.order.warrantyMonths, 6);
    expect(updated.order.warrantyEndDate, '2026-09-15');

    // Localized search alias finds canonical appliance type
    final searchEn = await repository.searchOrders('Washing');
    expect(searchEn.length, 1);
    expect(searchEn.first.orderId, created.orderId);
  });

  test('persiste idioma em configurações, backup JSON e traduz erros de validação', () async {
    await repository.saveSettings(
      const AppSettings(
        defaultWarrantyMonths: 12,
        languageCode: 'en',
      ),
    );
    final loaded = await repository.loadSettings();
    expect(loaded.language, AppLanguage.en);

    final exportedJson = await backupService.buildBackupJson();
    final parsed = backupService.parseAndValidate(exportedJson);
    expect(parsed.settings.language, AppLanguage.en);

    expect(
      () => backupService.parseAndValidate('invalid', l10n: AppLocalizations.en),
      throwsA(
        isA<FormatException>().having(
          (e) => e.message,
          'message',
          contains('valid JSON'),
        ),
      ),
    );
  });

  test('persiste despesas, soma corretamente por cliente na Carteira e restaura no backup JSON', () async {
    final os1 = await repository.createCompleteOrder(
      clientName: 'Cliente A',
      applianceType: 'Geladeira',
      serviceDate: DateTime(2026, 6, 5),
      defectDescription: 'Não gela',
      partsReplaced: 'Compressor + gás',
      amountCents: 50000, // R$ 500,00
      noWarranty: false,
      warrantyMonths: 3,
      expenses: const <ExpenseModel>[
        ExpenseModel(description: 'Compressor', amountCents: 18000), // R$ 180,00
        ExpenseModel(description: 'Gás R134a', amountCents: 4000), // R$ 40,00
      ],
    );

    // Second order for the same client in the same month
    await repository.createCompleteOrder(
      existingClientId: os1.clientId,
      clientName: os1.client.name,
      existingApplianceId: os1.applianceId,
      applianceType: os1.appliance.type,
      serviceDate: DateTime(2026, 6, 20),
      defectDescription: 'Troca de borracha',
      partsReplaced: 'Gaxeta da porta',
      amountCents: 20000, // R$ 200,00
      noWarranty: true,
      warrantyMonths: 0,
      expenses: const <ExpenseModel>[
        ExpenseModel(description: 'Borracha', amountCents: 5000), // R$ 50,00
      ],
    );

    // Order for another client in another month (same year)
    await repository.createCompleteOrder(
      clientName: 'Cliente B',
      applianceType: 'Fogão',
      serviceDate: DateTime(2026, 9, 10),
      defectDescription: 'Acendedor',
      partsReplaced: 'Usina',
      amountCents: 15000, // R$ 150,00
      noWarranty: false,
      warrantyMonths: 3,
      expenses: const <ExpenseModel>[
        ExpenseModel(description: 'Usina', amountCents: 3000), // R$ 30,00
      ],
    );

    expect(os1.expenses.length, 2);
    expect(os1.totalExpensesCents, 22000);
    expect(os1.profitCents, 28000);

    // Monthly report for June 2026 -> only Cliente A with 2 orders summed
    final juneReport = await repository.getWalletReport(
      startDate: DateTime(2026, 6, 1),
      endDate: DateTime(2026, 6, 30),
    );
    expect(juneReport.rows.length, 1);
    expect(juneReport.rows.first.clientName, 'Cliente A');
    expect(juneReport.rows.first.orderCount, 2);
    expect(juneReport.rows.first.chargedCents, 70000);
    expect(juneReport.rows.first.expensesCents, 27000);
    expect(juneReport.rows.first.balanceCents, 43000);
    expect(juneReport.totalBalanceCents, 43000);

    // Annual report for 2026 -> both clients + grand totals
    final yearReport = await repository.getWalletReport(
      startDate: DateTime(2026, 1, 1),
      endDate: DateTime(2026, 12, 31),
    );
    expect(yearReport.rows.length, 2);
    expect(yearReport.totalOrders, 3);
    expect(yearReport.totalChargedCents, 85000);
    expect(yearReport.totalExpensesCents, 30000);
    expect(yearReport.totalBalanceCents, 55000);

    // Backup & restore preserves expenses
    final json = await backupService.buildBackupJson();
    final payload = backupService.parseAndValidate(json);
    expect(payload.expenses.length, 4);

    await repository.replaceAllData(
      clients: const [],
      appliances: const [],
      serviceOrders: const [],
      expenses: const [],
      settings: const AppSettings(),
    );
    await backupService.restorePayload(payload);

    final restoredOs1 = await repository.getOrderById(os1.orderId);
    expect(restoredOs1, isNotNull);
    expect(restoredOs1!.expenses.length, 2);
    expect(restoredOs1.totalExpensesCents, 22000);
  });
}
