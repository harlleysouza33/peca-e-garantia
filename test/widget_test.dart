import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:peca_e_garantia/data/database/app_database.dart';
import 'package:peca_e_garantia/data/repositories/service_repository.dart';
import 'package:peca_e_garantia/data/services/json_backup_service.dart';
import 'package:peca_e_garantia/main.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() async {
    sqfliteFfiInit();
    await initializeDateFormatting('pt_BR');
    await initializeDateFormatting('es_ES');
    await initializeDateFormatting('en_US');
  });

  testWidgets(
    'Fluxo completo: Splash -> Nova OS -> Histórico -> WhatsApp -> Busca',
    (tester) async {
      // Use realistic tall mobile viewport for form interaction
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues(<String, Object>{});
      final appDb = AppDatabase(
        customPath: inMemoryDatabasePath,
        databaseFactoryOverride: databaseFactoryFfiNoIsolate,
      );
      final repository = ServiceRepository(appDatabase: appDb);
      final backupService = JsonBackupService(repository: repository);

      addTearDown(() async {
        await appDb.close();
      });

      await tester.pumpWidget(
        PecaGarantiaApp(
          repository: repository,
          backupService: backupService,
          splashMinimumDuration: const Duration(milliseconds: 20),
        ),
      );

      // Splash screen renders title
      expect(find.text('Peça & Garantia'), findsOneWidget);
      expect(find.text('OS, Peças e Garantia Offline'), findsOneWidget);

      // Allow real SQLite FFI initialization + splash delay to complete
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 250));
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();

      // Tab 1 - Buscar / 10 Recentes
      expect(find.text('Exibindo as 10 OS mais recentes'), findsOneWidget);
      expect(find.text('+ Nova OS'), findsOneWidget);

      // Tap FAB "+ Nova OS" to jump to Tab 2
      await tester.tap(find.text('+ Nova OS'));
      await tester.pumpAndSettle();

      Future<void> enterFormField(String label, String value) async {
        final fieldFinder = find.widgetWithText(TextFormField, label);
        await tester.scrollUntilVisible(
          fieldFinder,
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.enterText(fieldFinder, value);
        await tester.pump();
      }

      await enterFormField('Nome do Cliente *', 'Fernanda Costa');
      await enterFormField('Telefone / WhatsApp', '(11) 99888-7766');
      await enterFormField('Marca / Modelo', 'Consul CRM44');
      await enterFormField(
        'Defeito Relatado / Constatado *',
        'Geladeira congelando alimentos na gaveta',
      );
      await enterFormField('Peças Trocadas', 'Termostato original');
      await enterFormField('Valor (R\$)', '260,00');

      // Allow any debounced autocomplete SQLite queries to settle
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 150));
      });
      await tester.pumpAndSettle();

      // Scroll to warranty preview & save button
      final saveButton = find.text('Salvar Atendimento e Abrir Histórico');
      await tester.scrollUntilVisible(
        saveButton,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Fim da garantia:'), findsOneWidget);

      await tester.tap(saveButton);

      // Allow real SQLite insert & history query to finish
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 250));
      });
      await tester.pumpAndSettle();

      // Automatically navigated to Tab 3 - Histórico do Cliente
      expect(find.text('Fernanda Costa'), findsOneWidget);
      expect(
        find.text('Geladeira congelando alimentos na gaveta'),
        findsOneWidget,
      );
      // Appears both in the top detail card and in the bottom client history table
      expect(find.text('Termostato original'), findsNWidgets(2));
      expect(find.text('Serviços deste Cliente (1)'), findsOneWidget);

      // Open WhatsApp preview bottom sheet
      final whatsAppButton = find.text('Enviar Resumo no WhatsApp');
      await tester.ensureVisible(whatsAppButton);
      await tester.pumpAndSettle();
      await tester.tap(whatsAppButton);
      await tester.pumpAndSettle();
      expect(find.text('Resumo para WhatsApp'), findsOneWidget);
      expect(find.textContaining('*RESUMO DE ATENDIMENTO*'), findsOneWidget);

      // Close bottom sheet
      await tester.tap(find.byTooltip('Fechar'));
      await tester.pumpAndSettle();

      // Switch back to Tab 1 (Buscar) and verify the new order appears
      await tester.tap(find.text('Buscar'));
      await tester.pumpAndSettle();
      expect(find.text('Fernanda Costa'), findsOneWidget);
      expect(find.text('Peças trocadas: Termostato original'), findsOneWidget);
    },
  );

  testWidgets(
    'Botão voltar retorna para telas anteriores e pergunta se deseja sair na última',
    (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final appDb = AppDatabase(
        customPath: inMemoryDatabasePath,
        databaseFactoryOverride: databaseFactoryFfiNoIsolate,
      );
      final repository = ServiceRepository(appDatabase: appDb);
      final backupService = JsonBackupService(repository: repository);

      addTearDown(() async {
        await appDb.close();
      });

      await tester.pumpWidget(
        PecaGarantiaApp(
          repository: repository,
          backupService: backupService,
          splashMinimumDuration: const Duration(milliseconds: 20),
        ),
      );

      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 150));
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();

      // Starts on Tab 0 (Buscar)
      expect(find.text('Exibindo as 10 OS mais recentes'), findsOneWidget);

      // Navigate: Buscar (0) -> Nova OS (1) -> Config (3)
      await tester.tap(find.text('Nova OS'));
      await tester.pumpAndSettle();
      expect(find.text('Novo Cadastro / OS'), findsOneWidget);

      await tester.tap(find.text('Config'));
      await tester.pumpAndSettle();
      expect(find.text('Configurações e Backup'), findsOneWidget);

      // First system Back -> returns to Nova OS (1)
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Novo Cadastro / OS'), findsOneWidget);

      // Second system Back -> returns to Buscar (0)
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Exibindo as 10 OS mais recentes'), findsOneWidget);

      // Third system Back (last screen in stack) -> asks if user wants to exit
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Sair do aplicativo?'), findsOneWidget);
      expect(find.text('Deseja sair do Peça & Garantia?'), findsOneWidget);

      // Canceling keeps the app open
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(find.text('Sair do aplicativo?'), findsNothing);
      expect(find.text('Exibindo as 10 OS mais recentes'), findsOneWidget);
    },
  );

  testWidgets(
    'Edição completa no Histórico (card principal e demais serviços) e troca de idioma PT/ES/EN',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues(<String, Object>{});
      final appDb = AppDatabase(
        customPath: inMemoryDatabasePath,
        databaseFactoryOverride: databaseFactoryFfiNoIsolate,
      );
      final repository = ServiceRepository(appDatabase: appDb);
      final backupService = JsonBackupService(repository: repository);

      addTearDown(() async {
        await appDb.close();
      });

      // Seed a client with 2 service orders
      final first = await repository.createCompleteOrder(
        clientName: 'Marcos Silva',
        clientPhone: '11911112222',
        clientAddress: 'Rua Um, 10',
        applianceType: 'Geladeira',
        applianceBrandModel: 'Brastemp BRM44',
        serviceDate: DateTime(2026, 4, 10),
        defectDescription: 'Defeito inicial 1',
        partsReplaced: 'Peça 1',
        amountCents: 15000,
        noWarranty: false,
        warrantyMonths: 3,
      );
      await repository.createCompleteOrder(
        existingClientId: first.clientId,
        clientName: first.client.name,
        clientPhone: first.client.phone,
        clientAddress: first.client.address,
        existingApplianceId: first.applianceId,
        applianceType: first.appliance.type,
        applianceBrandModel: first.appliance.brandModel,
        serviceDate: DateTime(2026, 5, 10),
        defectDescription: 'Defeito inicial 2',
        partsReplaced: 'Peça 2',
        amountCents: 22000,
        noWarranty: false,
        warrantyMonths: 3,
      );

      await tester.pumpWidget(
        PecaGarantiaApp(
          repository: repository,
          backupService: backupService,
          splashMinimumDuration: const Duration(milliseconds: 20),
        ),
      );

      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 150));
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();

      // Go to History tab
      await tester.tap(find.text('Histórico'));
      await tester.pumpAndSettle();
      expect(find.text('Serviços deste Cliente (2)'), findsOneWidget);

      // Edit the selected order via top edit icon button
      await tester.tap(find.byTooltip('Editar esta OS'));
      await tester.pumpAndSettle();
      expect(find.text('Editar Atendimento / OS'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nome do Cliente *'),
        'Marcos Silva Atualizado',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Peças Trocadas'),
        'Compressor novo',
      );

      final saveChangesBtn = find.text('Salvar Alterações');
      await tester.scrollUntilVisible(
        saveChangesBtn,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(saveChangesBtn);

      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 150));
      });
      await tester.pumpAndSettle();

      // Verify updated data in History
      expect(find.text('Marcos Silva Atualizado'), findsOneWidget);
      expect(find.text('Compressor novo'), findsNWidgets(2));

      // Wait for floating SnackBar to dismiss before tapping bottom list row
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      // Open "Detalhar" on the second service in the client's services list
      final detailButtons = find.text('Detalhar');
      expect(detailButtons, findsNWidgets(2));
      await tester.ensureVisible(detailButtons.last);
      await tester.pumpAndSettle();
      await tester.tap(detailButtons.last);
      await tester.pumpAndSettle();
      expect(find.text('Detalhes do Serviço'), findsOneWidget);
      expect(find.text('Defeito inicial 1'), findsWidgets);
      await tester.tap(find.byTooltip('Fechar'));
      await tester.pumpAndSettle();

      // Delete the second service directly from the bottom list row
      final rowDeleteButtons = find.byTooltip('Excluir');
      expect(rowDeleteButtons, findsNWidgets(2));
      await tester.tap(rowDeleteButtons.last);
      await tester.pumpAndSettle();
      expect(find.text('Excluir Ordem de Serviço?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Excluir'));

      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 150));
      });
      await tester.pumpAndSettle();
      expect(find.text('Serviços deste Cliente (1)'), findsOneWidget);

      // Switch to Settings and test Spanish + English translation
      await tester.tap(find.text('Config'));
      await tester.pumpAndSettle();
      expect(find.text('Idioma do Aplicativo'), findsOneWidget);

      // Switch to Español
      await tester.tap(find.text('Español'));
      await tester.pumpAndSettle();
      expect(find.text('Idioma de la Aplicación'), findsOneWidget);
      expect(find.text('Historial'), findsOneWidget);
      expect(find.text('Nueva OS'), findsOneWidget);

      // Switch to English
      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();
      expect(find.text('App Language'), findsOneWidget);
      expect(find.text('History'), findsOneWidget);
      expect(find.text('New Order'), findsOneWidget);
      expect(find.text('Settings'), findsOneWidget);

      // Check History & WhatsApp receipt are translated to English
      await tester.tap(find.text('History'));
      await tester.pumpAndSettle();
      expect(find.text('Services for this Client (1)'), findsOneWidget);
      expect(find.text('Refrigerator - Brastemp BRM44'), findsNWidgets(2));

      final whatsAppBtn = find.text('Send Summary on WhatsApp');
      await tester.ensureVisible(whatsAppBtn);
      await tester.pumpAndSettle();
      await tester.tap(whatsAppBtn);
      await tester.pumpAndSettle();
      expect(find.text('WhatsApp Summary'), findsOneWidget);
      expect(find.textContaining('*SERVICE SUMMARY*'), findsOneWidget);
    },
  );

  testWidgets(
    'Despesas e Lucro na OS + Carteira com filtros e totalizadores',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues(<String, Object>{});
      final appDb = AppDatabase(
        customPath: inMemoryDatabasePath,
        databaseFactoryOverride: databaseFactoryFfiNoIsolate,
      );
      final repository = ServiceRepository(appDatabase: appDb);
      final backupService = JsonBackupService(repository: repository);

      addTearDown(() async {
        await appDb.close();
      });

      await tester.pumpWidget(
        PecaGarantiaApp(
          repository: repository,
          backupService: backupService,
          splashMinimumDuration: const Duration(milliseconds: 20),
        ),
      );

      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 150));
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();

      // Open Nova OS
      await tester.tap(find.text('Nova OS'));
      await tester.pumpAndSettle();

      Future<void> scrollAndEnter(Finder finder, String text) async {
        await tester.scrollUntilVisible(
          finder,
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.enterText(finder, text);
        await tester.pump();
      }

      await scrollAndEnter(
        find.widgetWithText(TextFormField, 'Nome do Cliente *'),
        'Ricardo Lima',
      );
      await scrollAndEnter(
        find.widgetWithText(TextFormField, 'Defeito Relatado / Constatado *'),
        'Não liga',
      );

      // Add an expense in 4. Despesas
      await scrollAndEnter(
        find.widgetWithText(TextField, 'Descrição da Despesa'),
        'Placa eletrônica',
      );
      await scrollAndEnter(
        find.widgetWithText(TextField, 'Valor (R\$)').first,
        '120,00',
      );
      final addExpenseBtn = find.text('Adicionar Despesa');
      await tester.scrollUntilVisible(
        addExpenseBtn,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(addExpenseBtn);
      await tester.pumpAndSettle();

      expect(find.text('Placa eletrônica'), findsOneWidget);

      // Enter service amount in 5. Valor & Garantia
      await scrollAndEnter(
        find.widgetWithText(TextFormField, 'Valor (R\$)'),
        '350,00',
      );

      // Verify 6. Lucro shows R$ 350,00 - R$ 120,00 = R$ 230,00
      final profitTitle = find.text('6. Lucro');
      await tester.scrollUntilVisible(
        profitTitle,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(profitTitle, findsOneWidget);
      expect(find.text('R\$ 350,00'), findsOneWidget);
      expect(find.text('- R\$ 120,00'), findsOneWidget);
      expect(find.text('R\$ 230,00'), findsOneWidget);

      // Save order -> opens History automatically
      final saveBtn = find.text('Salvar Atendimento e Abrir Histórico');
      await tester.scrollUntilVisible(
        saveBtn,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(saveBtn);
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 200));
      });
      await tester.pumpAndSettle();

      // Verify 6. Lucro details on top card and compact profit in bottom list
      expect(find.text('6. Lucro'), findsWidgets);
      expect(find.text('Lucro: R\$ 230,00'), findsOneWidget);

      // Open Carteira tab (right before Config)
      await tester.tap(find.text('Carteira'));
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 150));
      });
      await tester.pumpAndSettle();

      expect(find.text('Carteira Financeira'), findsOneWidget);
      expect(find.text('Mensal'), findsOneWidget);
      expect(find.text('Trimestral'), findsOneWidget);
      expect(find.text('Semestral'), findsOneWidget);
      expect(find.text('Anual'), findsOneWidget);
      expect(find.text('Ricardo Lima'), findsOneWidget);
      expect(find.text('TOTAL'), findsOneWidget);
      expect(find.text('R\$ 230,00'), findsWidgets);

      // Test switching to Anual filter
      await tester.tap(find.text('Anual'));
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 150));
      });
      await tester.pumpAndSettle();
      expect(find.text('Ricardo Lima'), findsOneWidget);
    },
  );
}
