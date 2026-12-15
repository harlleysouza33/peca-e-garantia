import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'core/l10n/app_localizations.dart';
import 'core/theme/app_theme.dart';
import 'data/database/app_database.dart';
import 'data/repositories/service_repository.dart';
import 'data/services/json_backup_service.dart';
import 'presentation/providers/app_state_provider.dart';
import 'presentation/screens/splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Future.wait<void>(<Future<void>>[
    initializeDateFormatting('pt_BR'),
    initializeDateFormatting('es_ES'),
    initializeDateFormatting('en_US'),
  ]);

  final appDatabase = AppDatabase();
  final repository = ServiceRepository(appDatabase: appDatabase);
  final backupService = JsonBackupService(repository: repository);

  runApp(
    PecaGarantiaApp(
      repository: repository,
      backupService: backupService,
    ),
  );
}

class PecaGarantiaApp extends StatelessWidget {
  const PecaGarantiaApp({
    super.key,
    required this.repository,
    required this.backupService,
    this.splashMinimumDuration = const Duration(milliseconds: 1100),
  });

  final ServiceRepository repository;
  final JsonBackupService backupService;
  final Duration splashMinimumDuration;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<AppStateProvider>(
      create: (_) => AppStateProvider(
        repository: repository,
        backupService: backupService,
      ),
      child: Selector<AppStateProvider, Locale>(
        selector: (_, state) => state.locale,
        builder: (context, locale, _) {
          return MaterialApp(
            title: 'Peça & Garantia',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            locale: locale,
            supportedLocales: AppLanguage.values
                .map((lang) => lang.locale)
                .toList(),
            localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: SplashScreen(minimumDuration: splashMinimumDuration),
          );
        },
      ),
    );
  }
}
