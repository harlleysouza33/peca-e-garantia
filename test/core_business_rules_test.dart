import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:peca_e_garantia/core/l10n/app_localizations.dart';
import 'package:peca_e_garantia/core/utils/currency_formatter.dart';
import 'package:peca_e_garantia/core/utils/warranty_calculator.dart';
import 'package:peca_e_garantia/core/utils/whatsapp_formatter.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('pt_BR');
  });

  group('WarrantyCalculator', () {
    test('retorna null quando sem garantia', () {
      final result = WarrantyCalculator.calculateEndDate(
        DateTime(2026, 1, 15),
        warrantyMonths: 3,
        noWarranty: true,
      );
      expect(result, isNull);
    });

    test('ajusta fim de mês em ano não bissexto (31/01/2026 + 1 mês = 28/02/2026)', () {
      final result = WarrantyCalculator.calculateEndDate(
        DateTime(2026, 1, 31),
        warrantyMonths: 1,
        noWarranty: false,
      );
      expect(result, DateTime(2026, 2, 28));
    });

    test('ajusta fim de mês em ano bissexto (31/01/2024 + 1 mês = 29/02/2024)', () {
      final result = WarrantyCalculator.calculateEndDate(
        DateTime(2024, 1, 31),
        warrantyMonths: 1,
        noWarranty: false,
      );
      expect(result, DateTime(2024, 2, 29));
    });

    test('calcula corretamente 24 meses e respeita limite 1..24', () {
      final result24 = WarrantyCalculator.calculateEndDate(
        DateTime(2026, 3, 10),
        warrantyMonths: 24,
        noWarranty: false,
      );
      expect(result24, DateTime(2028, 3, 10));

      final clampedMax = WarrantyCalculator.calculateEndDate(
        DateTime(2026, 3, 10),
        warrantyMonths: 36,
        noWarranty: false,
      );
      expect(clampedMax, DateTime(2028, 3, 10));
    });

    test('classifica corretamente status ativo, vencido e sem garantia', () {
      final ref = DateTime(2026, 6, 15);

      expect(
        WarrantyCalculator.evaluateStatus(
          noWarranty: true,
          warrantyEndDate: null,
          referenceDate: ref,
        ),
        WarrantyStatus.none,
      );
      expect(
        WarrantyCalculator.statusLabel(
          noWarranty: true,
          warrantyEndDate: null,
          referenceDate: ref,
        ),
        'Sem garantia',
      );

      expect(
        WarrantyCalculator.evaluateStatus(
          noWarranty: false,
          warrantyEndDate: DateTime(2026, 6, 15),
          referenceDate: ref,
        ),
        WarrantyStatus.active,
      );
      expect(
        WarrantyCalculator.statusLabel(
          noWarranty: false,
          warrantyEndDate: DateTime(2026, 6, 15),
          referenceDate: ref,
        ),
        'Na garantia até 15/06/2026',
      );

      expect(
        WarrantyCalculator.evaluateStatus(
          noWarranty: false,
          warrantyEndDate: DateTime(2026, 6, 14),
          referenceDate: ref,
        ),
        WarrantyStatus.expired,
      );
      expect(
        WarrantyCalculator.statusLabel(
          noWarranty: false,
          warrantyEndDate: DateTime(2026, 6, 14),
          referenceDate: ref,
        ),
        'Garantia vencida (14/06/2026)',
      );
    });
  });

  group('CurrencyFormatter', () {
    test('formata e converte valores em centavos corretamente', () {
      expect(CurrencyFormatter.formatCents(0), 'R\$ 0,00');
      expect(CurrencyFormatter.formatCents(125050), 'R\$ 1.250,50');
      expect(CurrencyFormatter.parseToCents('250'), 25000);
      expect(CurrencyFormatter.parseToCents('250,50'), 25050);
      expect(CurrencyFormatter.parseToCents('1.250,75'), 125075);
      expect(CurrencyFormatter.parseToCents('R\$ 150,00'), 15000);
      expect(CurrencyFormatter.parseToCents(''), 0);
    });
  });

  group('WhatsAppReceiptFormatter', () {
    test('gera recibo completo com assinatura do técnico', () {
      final text = WhatsAppReceiptFormatter.format(
        clientName: 'Maria Silva',
        clientPhone: '(11) 99999-1111',
        applianceType: 'Geladeira',
        applianceBrandModel: 'Brastemp BRM44',
        serviceDate: DateTime(2026, 5, 10),
        defectDescription: 'Não gela na parte inferior',
        partsReplaced: 'Sensor de degelo e bimetal',
        amountCents: 32000,
        noWarranty: false,
        warrantyMonths: 3,
        warrantyEndDate: DateTime(2026, 8, 10),
        technicianName: 'Carlos Técnico',
        technicianPhone: '(11) 98888-2222',
      );

      expect(
        text,
        '*RESUMO DE ATENDIMENTO*\n'
        'Cliente: Maria Silva ((11) 99999-1111)\n'
        'Aparelho: Geladeira - Brastemp BRM44\n'
        'Data: 10/05/2026\n'
        'Defeito: Não gela na parte inferior\n'
        'Peças trocadas: Sensor de degelo e bimetal\n'
        'Valor: R\$ 320,00\n'
        'Garantia: 3 meses - válida até 10/08/2026\n'
        '\n'
        'Técnico: Carlos Técnico • (11) 98888-2222',
      );
    });

    test('omite campos opcionais vazios e trata sem garantia', () {
      final text = WhatsAppReceiptFormatter.format(
        clientName: 'João Souza',
        clientPhone: '',
        applianceType: 'Micro-ondas',
        applianceBrandModel: null,
        serviceDate: DateTime(2026, 5, 10),
        defectDescription: 'Não aquece',
        partsReplaced: '',
        amountCents: 18000,
        noWarranty: true,
        warrantyMonths: 0,
        warrantyEndDate: null,
        technicianName: '',
        technicianPhone: '',
      );

      expect(
        text,
        '*RESUMO DE ATENDIMENTO*\n'
        'Cliente: João Souza\n'
        'Aparelho: Micro-ondas\n'
        'Data: 10/05/2026\n'
        'Defeito: Não aquece\n'
        'Valor: R\$ 180,00\n'
        'Garantia: Sem garantia',
      );
    });

    test('traduz recibo do WhatsApp para espanhol e inglês', () {
      final esText = WhatsAppReceiptFormatter.format(
        clientName: 'María García',
        clientPhone: '+34 600 111 222',
        applianceType: 'Geladeira',
        applianceBrandModel: 'LG GT32',
        serviceDate: DateTime(2026, 5, 10),
        defectDescription: 'No enfría',
        partsReplaced: 'Sensor',
        amountCents: 20000,
        noWarranty: false,
        warrantyMonths: 1,
        warrantyEndDate: DateTime(2026, 6, 10),
        technicianName: 'Pedro',
        l10n: AppLocalizations.es,
      );

      expect(esText, contains('*RESUMEN DE SERVICIO*'));
      expect(esText, contains('Equipo: Refrigerador - LG GT32'));
      expect(esText, contains('Repuestos cambiados: Sensor'));
      expect(esText, contains('Garantía: 1 mes - válida hasta 10/06/2026'));

      final enText = WhatsAppReceiptFormatter.format(
        clientName: 'John Doe',
        applianceType: 'Máquina de Lavar',
        applianceBrandModel: 'Whirlpool',
        serviceDate: DateTime(2026, 5, 10),
        defectDescription: 'Not spinning',
        partsReplaced: 'Drain pump',
        amountCents: 25000,
        noWarranty: false,
        warrantyMonths: 3,
        warrantyEndDate: DateTime(2026, 8, 10),
        technicianName: 'Mike',
        l10n: AppLocalizations.en,
      );

      expect(enText, contains('*SERVICE SUMMARY*'));
      expect(enText, contains('Appliance: Washing Machine - Whirlpool'));
      expect(enText, contains('Parts replaced: Drain pump'));
      expect(enText, contains('Warranty: 3 months - valid until 10/08/2026'));
      expect(enText, contains('Technician: Mike'));
    });
  });
}
