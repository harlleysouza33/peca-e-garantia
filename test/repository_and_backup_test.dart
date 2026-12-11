import 'package:flutter_test/flutter_test.dart';
import 'package:peca_e_garantia/data/database/app_database.dart';
import 'package:peca_e_garantia/data/models/app_settings.dart';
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
}
