import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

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
        _lastSyncedSettings!.technicianPhone != settings.technicianPhone) {
      _lastSyncedSettings = settings;
      _defaultWarrantyMonths = settings.defaultWarrantyMonths;
      _defaultNoWarranty = settings.defaultNoWarranty;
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

  Future<void> _saveSettings() async {
    setState(() => _isSaving = true);
    try {
      final updated = AppSettings(
        defaultWarrantyMonths: _defaultWarrantyMonths,
        defaultNoWarranty: _defaultNoWarranty,
        technicianName: _techNameController.text.trim(),
        technicianPhone: _techPhoneController.text.trim(),
      );
      await context.read<AppStateProvider>().saveSettings(updated);
      _lastSyncedSettings = updated;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Configurações salvas com sucesso!'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao salvar configurações: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _exportBackup() async {
    setState(() => _isExporting = true);
    try {
      final file = await context.read<AppStateProvider>().exportBackupFile();
      await SharePlus.instance.share(
        ShareParams(
          files: <XFile>[XFile(file.path, mimeType: 'application/json')],
          subject: 'Backup Peça & Garantia (.json)',
          text: 'Backup local do aplicativo Peça & Garantia.',
        ),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Backup gerado: ${file.uri.pathSegments.last}',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao exportar backup: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isExporting = false);
      }
    }
  }

  Future<void> _importBackup() async {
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
        throw const FormatException('Não foi possível ler o arquivo selecionado.');
      }

      if (!mounted) return;
      final appState = context.read<AppStateProvider>();
      final payload = appState.parseAndValidateBackup(jsonContent);

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Restaurar Backup'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Substituir dados atuais pelos dados do backup?',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                Text('• Clientes: ${payload.clients.length}'),
                Text('• Aparelhos: ${payload.appliances.length}'),
                Text('• Ordens de Serviço: ${payload.serviceOrders.length}'),
                const SizedBox(height: 10),
                const Text(
                  'Esta ação substituirá todos os registros atuais salvos neste dispositivo.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text('Substituir e Restaurar'),
              ),
            ],
          );
        },
      );

      if (confirmed == true && mounted) {
        await appState.restoreBackup(payload);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Backup restaurado! ${payload.serviceOrders.length} OS importadas.',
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
        SnackBar(content: Text('Erro ao importar backup: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isImporting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const PecaGarantiaAppBar(
        subtitle: 'Configurações e Backup',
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
                  const Row(
                    children: [
                      Icon(
                        Icons.verified_user_outlined,
                        color: AppColors.navyPrimary,
                        size: 20,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Garantia Padrão',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.navyPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Pré-selecionada automaticamente ao abrir um novo atendimento.',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<int>(
                    key: ValueKey<int>(_defaultWarrantyMonths),
                    initialValue: _defaultWarrantyMonths,
                    decoration: const InputDecoration(
                      labelText: 'Prazo padrão (1 a 24 meses)',
                      prefixIcon: Icon(Icons.shield_outlined),
                    ),
                    items: List<DropdownMenuItem<int>>.generate(
                      WarrantyCalculator.maxMonths,
                      (index) {
                        final months = index + 1;
                        return DropdownMenuItem<int>(
                          value: months,
                          child: Text(
                            months == 1 ? '1 mês' : '$months meses',
                          ),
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
                    title: const Text(
                      "Marcar 'Sem garantia' por padrão",
                      style: TextStyle(fontWeight: FontWeight.w600),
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
                  const Row(
                    children: [
                      Icon(
                        Icons.badge_outlined,
                        color: AppColors.navyPrimary,
                        size: 20,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Dados do Técnico (Opcional)',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.navyPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Exibidos como assinatura no resumo enviado pelo WhatsApp.',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _techNameController,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Nome do Técnico / Empresa',
                      hintText: 'Ex.: João Refrigeração',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _techPhoneController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Telefone / WhatsApp do Técnico',
                      hintText: 'Ex.: (11) 98888-7777',
                      prefixIcon: Icon(Icons.phone_outlined),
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
                      _isSaving ? 'Salvando...' : 'Salvar Configurações',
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
                  const Row(
                    children: [
                      Icon(
                        Icons.storage_rounded,
                        color: AppColors.navyPrimary,
                        size: 20,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Backup Local (JSON)',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.navyPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Exporte seus clientes, aparelhos, OS e configurações em arquivo .json simples para guardar no celular, Google Drive ou transferir de aparelho.',
                    style: TextStyle(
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
                          ? 'Gerando backup...'
                          : 'Exportar Backup (.json)',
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
                          ? 'Lendo arquivo...'
                          : 'Importar Backup (.json)',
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
            child: const Row(
              children: [
                Icon(
                  Icons.offline_bolt_outlined,
                  color: AppColors.navyPrimary,
                  size: 20,
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Peça & Garantia v1.0.0 • 100% Offline\nTodos os dados ficam armazenados exclusivamente no seu dispositivo.',
                    style: TextStyle(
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
