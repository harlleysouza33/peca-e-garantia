# Software Design Document (SDD) — **Peça & Garantia**

## 1. Visão Geral do Produto e Arquitetura

* **Nome do Aplicativo:** Peça & Garantia
* **Subtítulo sugerido na Google Play Store:** OS, Peças e Garantia Offline
* **Modelo de Negócio:** Aplicativo pago na Google Play Store (**R$ 9,90**, compra única, sem assinatura, sem anúncios, sem cadastro ou login obrigatório).
* **Público-Alvo:** Técnicos autônomos de linha branca e eletrodomésticos (refrigeração, geladeira, fogão, micro-ondas, máquina de lavar, purificador, ar-condicionado).
* **Identidade Visual & Ícone:**
  * Conceito: Chave fixa técnica cruzada com selo de garantia (checkmark e fitas douradas) sobre fundo azul-escuro profissional.
  * Aplicações obrigatórias no app:
    1. Ícone oficial do aplicativo (`flutter_launcher_icons`).
    2. Tela de abertura (`Splash Screen`) centralizada com o nome **Peça & Garantia**.
    3. Cabeçalho (`AppBar`) antes do título: `[Ícone] Peça & Garantia`.
* **Princípios Arquiteturais:**
  * **100% Offline-First:** Toda operação de leitura, escrita, busca, cálculo de garantia e backup roda localmente no dispositivo sem dependência de rede ou servidor backend.
  * **Arquitetura Limpa em Camadas (Feature-First + MVVM/Repository):** Separação clara entre Camada de Apresentação (Flutter Widgets + State Management leve com `ChangeNotifier`/`Provider`), Camada de Domínio/Regras de Negócio (cálculo de data final de garantia, formatação de recibo WhatsApp, serialização de backup JSON) e Camada de Dados (`sqflite` + `shared_preferences`).
  * **Zero Atrito em Campo:** Cadastro unificado de **Cliente + Aparelho + Ordem de Serviço (OS)** em uma única tela, com campos amplos multilinha para descrição técnica de defeitos e peças trocadas.

```text
┌───────────────────────────────────────────────────────────┐
│                    UI Layer (Flutter)                     │
│  [Busca & 10 Recentes] [Nova OS] [Histórico] [Config]     │
└─────────────────────────────┬─────────────────────────────┘
                              │
┌─────────────────────────────▼─────────────────────────────┐
│              State & Domain Logic (Dart)                  │
│  • WarrantyCalculator (1–24 meses / Sem garantia)         │
│  • WhatsAppReceiptFormatter                               │
│  • JsonBackupService (Export / Import sem criptografia)   │
└─────────────────────────────┬─────────────────────────────┘
                              │
┌─────────────────────────────▼─────────────────────────────┐
│                 Local Persistence Layer                   │
│  • SQLite (sqflite): clients, appliances, service_orders  │
│  • SharedPreferences: app_settings                        │
└───────────────────────────────────────────────────────────┘
```

---

## 2. Histórias de Usuário e Critérios de Aceite (Escopo MVP)

| ID | História de Usuário | Critérios de Aceite |
| :--- | :--- | :--- |
| **HU-01** | **Busca e Destaque das 10 OS Recentes:** Como técnico em campo, quero ver automaticamente as 10 OS mais recentes ao abrir o app e filtrar por nome, telefone ou endereço, com destaque visual do status de garantia e peças trocadas. | • Sem texto na busca: exibe exatamente as **10 OS mais recentes** ordenadas por `service_date DESC, id DESC`.<br>• Com texto na busca: filtra em tempo real por `client.name`, `client.phone`, `client.address`, `appliance.type` ou `appliance.brand_model`.<br>• Cada card exibe badge verde (**Na garantia até DD/MM/AAAA**), âmbar (**Garantia vencida**) ou neutro (**Sem garantia**), além das peças trocadas. |
| **HU-02** | **Histórico do Cliente e Seleção de Serviços:** Como técnico, ao selecionar um item da busca, quero abrir a tela de histórico mostrando em destaque o serviço selecionado (ou o mais recente) e, logo abaixo em uma tabela/lista interativa, os demais serviços daquele cliente. | • Topo exibe os detalhes completos da OS selecionada (cliente, aparelho, data, defeito, peças, valor e validade da garantia).<br>• Container/tabela inferior lista todas as OS do cliente; tocar em qualquer linha atualiza imediatamente o painel superior com os dados daquela OS. |
| **HU-03** | **Cadastro Rápido de Cliente, Aparelho e OS:** Como técnico, quero registrar Cliente, Aparelho e Atendimento em um único fluxo rápido, definindo garantia de 1 a 24 meses ou "Sem garantia", com cálculo automático da data final e campos amplos para defeito e peças. | • Campos **Defeito Relatado / Constatado** e **Peças Trocadas** em largura total, multilinha (`minLines: 3`, `maxLines: 5`).<br>• Seletor de garantia de **1 a 24 meses** + checkbox **Sem garantia**.<br>• Ao selecionar data de atendimento ou quantidade de meses, a **Data Fim da Garantia** é recalculada e exibida automaticamente na tela (ou "Não se aplica" se marcada como sem garantia). |
| **HU-04** | **Resumo Rápido para WhatsApp:** Como técnico, quero gerar um resumo textual limpo do atendimento selecionado para compartilhar no WhatsApp do cliente ou copiar para a área de transferência. | • Gera texto estruturado com: Cliente, Aparelho, Data, Defeito, Peças trocadas, Valor, Validade da Garantia e assinatura opcional do técnico (se preenchida em Configurações).<br>• Botão de compartilhamento nativo (`share_plus`) e botão de copiar texto. |
| **HU-05** | **Configurações e Backup JSON Local:** Como técnico usando um app 100% offline, quero configurar a garantia padrão, meus dados de contato opcionais e exportar/importar meus dados em JSON simples. | • Configuração de prazo padrão (1 a 24 meses) ou checkbox "Sem garantia" por padrão.<br>• Campos opcionais: Nome do Técnico/Empresa e Telefone.<br>• Botão **Exportar Backup (.json)** (gera arquivo JSON legível sem criptografia via seletor/compartilhamento do sistema) e **Importar Backup (.json)** com validação de estrutura e confirmação antes de restaurar. |

---

## 3. Modelagem de Dados (SQLite + Preferências Locais)

Embora o fluxo de cadastro seja unificado na UI para agilidade em campo, o banco SQLite mantém a estrutura relacional **Cliente → Aparelho → Atendimentos/OS** com integridade referencial (`ON DELETE CASCADE`) e índices nas colunas de busca.

### 3.1. Tabela `clients`
| Coluna | Tipo SQLite | Restrições | Descrição |
| :--- | :--- | :--- | :--- |
| `id` | `INTEGER` | `PRIMARY KEY AUTOINCREMENT` | Identificador único do cliente |
| `name` | `TEXT` | `NOT NULL` | Nome completo ou identificação do cliente |
| `phone` | `TEXT` | `NULL` | Telefone / WhatsApp |
| `address` | `TEXT` | `NULL` | Endereço completo (rua, número, bairro) |
| `created_at` | `TEXT` | `NOT NULL` | Timestamp ISO-8601 de criação |

### 3.2. Tabela `appliances`
| Coluna | Tipo SQLite | Restrições | Descrição |
| :--- | :--- | :--- | :--- |
| `id` | `INTEGER` | `PRIMARY KEY AUTOINCREMENT` | Identificador único do aparelho |
| `client_id` | `INTEGER` | `NOT NULL, FK -> clients(id)` | Vínculo com o cliente |
| `type` | `TEXT` | `NOT NULL` | Tipo (Geladeira, Fogão, Micro-ondas, Máquina de Lavar, Refrigeração, Outro) |
| `brand_model` | `TEXT` | `NULL` | Marca e modelo (ex.: Brastemp BRM44) |
| `notes` | `TEXT` | `NULL` | Observação do aparelho (ex.: 127V, detalhe físico) |

### 3.3. Tabela `service_orders`
| Coluna | Tipo SQLite | Restrições | Descrição |
| :--- | :--- | :--- | :--- |
| `id` | `INTEGER` | `PRIMARY KEY AUTOINCREMENT` | Identificador único da OS |
| `appliance_id` | `INTEGER` | `NOT NULL, FK -> appliances(id)` | Vínculo com o aparelho atendido |
| `service_date` | `TEXT` | `NOT NULL` | Data do atendimento no formato `YYYY-MM-DD` |
| `defect_description` | `TEXT` | `NOT NULL` | Defeito relatado / constatado (texto longo multilinha) |
| `parts_replaced` | `TEXT` | `NOT NULL` | Peças trocadas / serviços executados (texto longo multilinha) |
| `amount_cents` | `INTEGER` | `NOT NULL DEFAULT 0` | Valor cobrado armazenado em centavos (evita erro de ponto flutuante) |
| `no_warranty` | `INTEGER` | `NOT NULL DEFAULT 0` | `1` = Sem garantia, `0` = Com garantia |
| `warranty_months` | `INTEGER` | `NOT NULL DEFAULT 3` | Prazo entre `1` e `24` meses (`0` se `no_warranty = 1`) |
| `warranty_end_date` | `TEXT` | `NULL` | Data final calculada (`YYYY-MM-DD`) ou `NULL` se sem garantia |
| `created_at` | `TEXT` | `NOT NULL` | Timestamp ISO-8601 de registro |

**Índices recomendados:**
* `CREATE INDEX idx_clients_search ON clients(name, phone, address);`
* `CREATE INDEX idx_os_service_date ON service_orders(service_date DESC, id DESC);`

### 3.4. Preferências Locais (`SharedPreferences`)
* `default_warranty_months` (`int`, padrão `3`, intervalo `1..24`)
* `default_no_warranty` (`bool`, padrão `false`)
* `technician_name` (`String`, padrão `""`)
* `technician_phone` (`String`, padrão `""`)

---

## 4. Fluxo de UX/UI e Telas do Aplicativo

Todas as telas principais exibem no `AppBar` o ícone do aplicativo à esquerda do título **Peça & Garantia**. O aplicativo utiliza navegação direta por **4 abas principais (`NavigationBar` inferior)**:

1. **Aba 1 — Buscar / 10 Recentes (Tela Inicial):**
   * Campo de busca fixo no topo com ícone de limpar filtro.
   * Subtítulo dinâmico: *"Exibindo as 10 OS mais recentes"* ou *"X resultados encontrados"*.
   * Cards clicáveis com: Nome do cliente, Telefone, Endereço, Aparelho + Marca/Modelo, Data, Valor, resumo das **Peças trocadas** e **Badge colorido de Garantia**.
   * Botão flutuante (`FAB`) **"+ Nova OS"** como atalho rápido para a Aba 2.
2. **Aba 2 — Novo Cadastro / OS:**
   * Formulário em seção única otimizado para uso com uma mão em campo:
     * **Bloco Cliente:** Nome *, Telefone/WhatsApp, Endereço *(com sugestão/seleção rápida caso o cliente já exista pelo nome/telefone)*.
     * **Bloco Aparelho:** Tipo * (dropdown com opções de linha branca + campo livre), Marca/Modelo, Data do Atendimento * (padrão: hoje), Observação do Aparelho.
     * **Bloco Serviço & Peças (largura total e multilinha para detalhamento completo):**
       * **Defeito Relatado / Constatado *** (`TextFormField` largura total, `minLines: 3`, `maxLines: 5`, `textCapitalization: TextCapitalization.sentences`).
       * **Peças Trocadas** (`TextFormField` largura total, `minLines: 3`, `maxLines: 5`, `textCapitalization: TextCapitalization.sentences`).
     * **Bloco Valor & Garantia:** Valor (R$), Dropdown **1 a 24 meses**, Checkbox **Sem garantia**, e texto destacado em tempo real: **`Fim da garantia: DD/MM/AAAA`**.
   * Botão primário: **"Salvar Atendimento e Abrir Histórico"**.
3. **Aba 3 — Histórico do Cliente:**
   * **Card Superior (Serviço em Exibição):** Mostra todos os detalhes da OS selecionada (inicia pela OS clicada na busca ou pela mais recente do cliente), exibindo integralmente os textos de *Defeito Relatado / Constatado* e *Peças Trocadas*.
   * **Ações do Serviço:** Botão **"Enviar Resumo no WhatsApp"** (abre bottom sheet com prévia do texto + botões *Compartilhar* e *Copiar*) e botão **"Novo Atendimento para este Cliente"** (pré-preenche dados do cliente/aparelho na Aba 2).
   * **Container/Tabela Inferior (Demais Serviços do Cliente):** Lista todas as OS daquele cliente (Data, Aparelho, Resumo de Peças, Status Garantia, Valor). Ao tocar em uma linha, a linha fica destacada e o Card Superior carrega aquela OS.
4. **Aba 4 — Configurações e Backup:**
   * **Garantia Padrão:** Seletor de 1 a 24 meses + checkbox "Marcar 'Sem garantia' por padrão".
   * **Dados do Técnico (Opcional):** Nome/Empresa e Telefone para assinatura no recibo WhatsApp.
   * **Backup Local (JSON):**
     * **Exportar Backup (.json):** Serializa `settings`, `clients`, `appliances` e `service_orders` em JSON puro (UTF-8, identado, sem criptografia) e abre o diálogo nativo para salvar em Downloads/Drive ou compartilhar.
     * **Importar Backup (.json):** Lê arquivo `.json` via `file_picker`, valida o schema básico e exibe diálogo de confirmação (*"Substituir dados atuais pelos dados do backup?"*) antes de gravar no SQLite.

---

## 5. Regras de Negócio Críticas

### 5.1. Cálculo Automático da Data Final de Garantia
* Se `no_warranty == true`: `warranty_months = 0` e `warranty_end_date = null`.
* Se `no_warranty == false`: soma-se `warranty_months` (1 a 24) à `service_date`.
* **Tratamento de fim de mês:** Se o dia de início não existir no mês de destino (ex.: `31/01/2026` + `1 mês`), ajusta para o último dia válido do mês destino (`28/02/2026`).
* **Classificação de Status na UI:**
  * `no_warranty == true` → **Sem garantia** (Neutro).
  * `warranty_end_date >= data_atual_local` → **Na garantia até DD/MM/AAAA** (Verde).
  * `warranty_end_date < data_atual_local` → **Garantia vencida (DD/MM/AAAA)** (Âmbar).

### 5.2. Formato Padrão do Resumo para WhatsApp
```text
*RESUMO DE ATENDIMENTO*
Cliente: {client.name} ({client.phone})
Aparelho: {appliance.type} - {appliance.brand_model}
Data: {DD/MM/AAAA}
Defeito: {service_order.defect_description}
Peças trocadas: {service_order.parts_replaced}
Valor: R$ {valor_formatado}
Garantia: {Sem garantia | X mês(es) - válida até DD/MM/AAAA}

Técnico: {technician_name} • {technician_phone}
```
*(Linhas opcionais vazias — telefone ausente, marca/modelo ausente ou assinatura do técnico não preenchida — são omitidas automaticamente para manter o texto limpo.)*

---

## 6. Stack Técnica Recomendada (Flutter)

* **SDK:** Flutter (Canal Stable, Dart 3.x, Material 3)
* **Banco de Dados Local:** `sqflite` + `path`
* **Preferências:** `shared_preferences`
* **Compartilhamento & Arquivos (Backup JSON / WhatsApp):** `share_plus`, `file_picker`, `path_provider`
* **Formatação de Datas e Moeda:** `intl` (locale `pt_BR`)
* **Ícone e Splash:** `flutter_launcher_icons` + `flutter_native_splash`

### Estrutura de Pastas Sugerida
```text
assets/
└── images/
    └── app_icon.png
lib/
├── main.dart
├── core/
│   ├── theme/app_theme.dart
│   ├── utils/warranty_calculator.dart
│   ├── utils/currency_formatter.dart
│   └── utils/whatsapp_formatter.dart
├── data/
│   ├── database/app_database.dart
│   ├── models/client_model.dart
│   ├── models/appliance_model.dart
│   ├── models/service_order_model.dart
│   ├── repositories/service_repository.dart
│   └── services/json_backup_service.dart
└── presentation/
    ├── providers/app_state_provider.dart
    ├── screens/splash_screen.dart
    ├── screens/home_search_screen.dart
    ├── screens/new_order_screen.dart
    ├── screens/client_history_screen.dart
    └── screens/settings_screen.dart
```

---

## 7. Segurança, Privacidade e Checklist Google Play Store

* **Privacidade e LGPD:** Como o app não coleta telemetria, não possui login, não envia dados para servidores externos e mantém tudo exclusivamente no armazenamento local do dispositivo do técnico, a **Declaração de Segurança de Dados (Data Safety)** na Google Play Console declara que **nenhum dado do usuário é coletado ou compartilhado com terceiros**.
* **Checklist de Publicação (AAB):**
  1. Configurar `applicationId` único (`br.com.pecaegarantia.app`) e `versionCode` / `versionName` (`1.0.0`).
  2. Configurar ícone adaptativo (512×512 PNG) e screenshots de vitrine destacando: *(1) Busca com selo de garantia visível, (2) Cadastro rápido em campo, (3) Histórico do cliente, (4) Resumo pronto no WhatsApp*.
  3. Definir preço único de **R$ 9,90** na Play Console (categoria *Produtividade* ou *Negócios*).
  4. Gerar build assinado com `flutter build appbundle --release` e testar instalação offline em dispositivo real antes de enviar para revisão.