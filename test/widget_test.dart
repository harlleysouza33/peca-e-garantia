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
}
