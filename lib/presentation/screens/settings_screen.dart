import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/warranty_calculator.dart';
import '../../data/models/app_settings.dart';
import '../providers/app_state_provider.dart';
import '../widgets/app_header.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final TextEditingController _techNameController = TextEditingController();
  final TextEditingController _techPhoneController = TextEditingController();

  int _defaultWarrantyMonths = 3;
  bool _defaultNoWarranty = false;
  AppLanguage _selectedLanguage = AppLanguage.pt;

  bool _isSaving = false;
  bool _isExporting = false;
  bool _isImporting = false;
  AppSettings? _lastSyncedSettings;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final settings = context.watch<AppStateProvider>().settings;
    if (_lastSyncedSettings == null ||
        _lastSyncedSettings!.defaultWarrantyMonths !=
            settings.defaultWarrantyMonths ||
        _lastSyncedSettings!.defaultNoWarranty != settings.defaultNoWarranty ||
        _lastSyncedSettings!.technicianName != settings.technicianName ||
        _lastSyncedSettings!.technicianPhone != settings.technicianPhone ||
        _lastSyncedSettings!.languageCode != settings.languageCode) {
      _lastSyncedSettings = settings;
      _defaultWarrantyMonths = settings.defaultWarrantyMonths;
      _defaultNoWarranty = settings.defaultNoWarranty;
      _selectedLanguage = settings.language;
      _techNameController.text = settings.technicianName;
      _techPhoneController.text = settings.technicianPhone;
    }
  }

  @override
  void dispose() {
    _techNameController.dispose();
    _techPhoneController.dispose();
    super.dispose();
  }

  Future<void> _selectLanguage(AppLanguage language) async {
    if (_selectedLanguage == language) return;
    setState(() => _selectedLanguage = language);

    final appState = context.read<AppStateProvider>();
    await appState.setLanguage(language);
    _lastSyncedSettings = appState.settings;

    if (!mounted) return;
    final newL10n = AppLocalizations.ofLanguage(language);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(newL10n.languageChangedMessage(language.nativeName)),
      ),
    );
  }

  Future<void> _saveSettings() async {
    final l10n = context.l10n;
    setState(() => _isSaving = true);
    try {
      final updated = AppSettings(
        defaultWarrantyMonths: _defaultWarrantyMonths,
        defaultNoWarranty: _defaultNoWarranty,
        technicianName: _techNameController.text.trim(),
        technicianPhone: _techPhoneController.text.trim(),
        languageCode: _selectedLanguage.code,
      );
      await context.read<AppStateProvider>().saveSettings(updated);
      _lastSyncedSettings = updated;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.settingsSavedSuccess),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.errorSavingSettings(e))),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _exportBackup() async {
    final l10n = context.l10n;
    setState(() => _isExporting = true);
    try {
      final file = await context.read<AppStateProvider>().exportBackupFile();
      await SharePlus.instance.share(
        ShareParams(
          files: <XFile>[XFile(file.path, mimeType: 'application/json')],
          subject: l10n.backupShareSubject,
          text: l10n.backupShareText,
        ),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            l10n.backupGeneratedMessage(file.uri.pathSegments.last),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.errorExportingBackup(e))),
      );
    } finally {
      if (mounted) {
        setState(() => _isExporting = false);
      }
    }
  }

  Future<void> _importBackup() async {
    final l10n = context.l10n;
    setState(() => _isImporting = true);
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const <String>['json'],
        withData: true,
      );

      if (result == null || result.files.isEmpty) {
        return;
      }

      final pickedFile = result.files.first;
      String jsonContent;
      if (pickedFile.bytes != null) {
        jsonContent = utf8.decode(pickedFile.bytes!);
      } else if (pickedFile.path != null) {
        jsonContent = await File(pickedFile.path!).readAsString(encoding: utf8);
      } else {
        throw FormatException(l10n.cannotReadSelectedFile);
      }

      if (!mounted) return;
      final appState = context.read<AppStateProvider>();
      final payload = appState.parseAndValidateBackup(jsonContent);

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: Text(l10n.restoreDialogTitle),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.restoreDialogQuestion,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                Text(l10n.restoreClientsCount(payload.clients.length)),
                Text(l10n.restoreAppliancesCount(payload.appliances.length)),
                Text(l10n.restoreOrdersCount(payload.serviceOrders.length)),
                const SizedBox(height: 10),
                Text(
                  l10n.restoreDialogWarning,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(l10n.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: Text(l10n.restoreConfirmButton),
              ),
            ],
          );
        },
      );

      if (confirmed == true && mounted) {
        await appState.restoreBackup(payload);
        if (!mounted) return;
        final updatedL10n = appState.l10n;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              updatedL10n.backupRestoredSuccess(payload.serviceOrders.length),
            ),
          ),
        );
      }
    } on FormatException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.errorImportingBackup(e))),
      );
    } finally {
      if (mounted) {
        setState(() => _isImporting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Scaffold(
      appBar: PecaGarantiaAppBar(
        subtitle: l10n.settingsAppBarSubtitle,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.language_rounded,
                        color: AppColors.navyPrimary,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.languageCardTitle,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.navyPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l10n.languageCardSubtitle,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<AppLanguage>(
                      showSelectedIcon: true,
                      segments: AppLanguage.values
                          .map(
                            (lang) => ButtonSegment<AppLanguage>(
                              value: lang,
                              label: Text(lang.nativeName),
                            ),
                          )
                          .toList(),
                      selected: <AppLanguage>{_selectedLanguage},
                      onSelectionChanged: (selection) {
                        if (selection.isNotEmpty) {
                          _selectLanguage(selection.first);
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.verified_user_outlined,
                        color: AppColors.navyPrimary,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.defaultWarrantyTitle,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.navyPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l10n.defaultWarrantySubtitle,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<int>(
                    key: ValueKey<String>(
                      'default_warranty_${_defaultWarrantyMonths}_${l10n.language.code}',
                    ),
                    initialValue: _defaultWarrantyMonths,
                    decoration: InputDecoration(
                      labelText: l10n.defaultWarrantyTermLabel,
                      prefixIcon: const Icon(Icons.shield_outlined),
                    ),
                    items: List<DropdownMenuItem<int>>.generate(
                      WarrantyCalculator.maxMonths,
                      (index) {
                        final months = index + 1;
                        return DropdownMenuItem<int>(
                          value: months,
                          child: Text(l10n.monthOption(months)),
                        );
                      },
                    ),
                    onChanged: _defaultNoWarranty
                        ? null
                        : (value) {
                            if (value != null) {
                              setState(() => _defaultWarrantyMonths = value);
                            }
                          },
                  ),
                  const SizedBox(height: 6),
                  CheckboxListTile(
                    value: _defaultNoWarranty,
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: Text(
                      l10n.defaultNoWarrantyCheckbox,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    onChanged: (checked) {
                      setState(() => _defaultNoWarranty = checked ?? false);
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.badge_outlined,
                        color: AppColors.navyPrimary,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.technicianDataTitle,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.navyPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l10n.technicianDataSubtitle,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _techNameController,
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(
                      labelText: l10n.technicianNameLabel,
                      hintText: l10n.technicianNameHint,
                      prefixIcon: const Icon(Icons.person_outline),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _techPhoneController,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: l10n.technicianPhoneLabel,
                      hintText: l10n.technicianPhoneHint,
                      prefixIcon: const Icon(Icons.phone_outlined),
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: _isSaving ? null : _saveSettings,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(double.infinity, 48),
                    ),
                    icon: _isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.check_rounded),
                    label: Text(
                      _isSaving ? l10n.savingLabel : l10n.saveSettingsButton,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.storage_rounded,
                        color: AppColors.navyPrimary,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.backupTitle,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.navyPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l10n.backupSubtitle,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: _isExporting ? null : _exportBackup,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.tealAccent,
                      minimumSize: const Size(double.infinity, 48),
                    ),
                    icon: _isExporting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.upload_file_rounded),
                    label: Text(
                      _isExporting
                          ? l10n.exportingBackupLabel
                          : l10n.exportBackupButton,
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: _isImporting ? null : _importBackup,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 48),
                    ),
                    icon: _isImporting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.download_rounded),
                    label: Text(
                      _isImporting
                          ? l10n.importingBackupLabel
                          : l10n.importBackupButton,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.navyPrimary.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.borderLight),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.offline_bolt_outlined,
                  color: AppColors.navyPrimary,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l10n.appInfoFooter,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
