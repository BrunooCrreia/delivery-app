# TransDelivery: estado atual do app (v1.0.0)

Este documento descreve o app Flutter como ele está hoje: o que cada tela faz, como o código está organizado, as decisões de visual e desempenho e o que ainda depende do backend.

## Visão geral

O TransDelivery é um marketplace de **turnos de entrega**. Restaurantes publicam vagas de turno com data, horário e valor fixo. Entregadores da região escolhem e agendam esses turnos.

| Item | Valor |
|---|---|
| Flutter / Dart | 3.41 / 3.11 |
| Backend | API Spring Boot `delivery-backend-api` (JWT) |
| Papéis | `MOTOBOY` (entregador) e `RESTAURANTE` |
| Mapa | `flutter_map` 8.2 com tiles escuros |
| Visual | Tema escuro único, igual ao site (azul-marinho, azul e dourado) |

## Fluxo de navegação

```
AuthGate ──(sessão salva válida)──▶ /home  (HomeScreen)
    └────(sem sessão)──────────────▶ /login
/login ──▶ /register-type ──▶ /register-motoboy      (7 etapas)
                          └──▶ /register-restaurante (5 etapas)
```

- O `AuthGate` (em `main.dart`) lê a sessão do `AuthStorage` e decide a tela inicial.
- Rotas nomeadas em `core/routes/app_routes.dart` e `app_router.dart`.
- Se a API responder 401 ou 403, o `HttpClient` lança `TokenException`. A Home trata isso como sessão expirada: limpa a sessão e volta para o login.

## Telas

### Login (`screens/login_screen.dart`)
- Card com gradiente, título "ACESSE SUA CONTA" em Anton e eyebrow dourado.
- Campos de e-mail e senha com rótulo acima, ícones e opção de mostrar a senha.
- "Lembrar senha" salva as credenciais no `SharedPreferences`.
- Erros da API aparecem num banner vermelho dentro do card.
- `ScaffoldMessenger` e `Navigator` são capturados antes dos `await`, para não usar um `context` que já saiu da árvore.

### Cadastro
- `register_type_screen.dart`: escolha entre entregador e restaurante, em dois `AppCard` com ícone em bloco.
- **Entregador**, 7 etapas: conta, acesso, endereço (CEP com busca automática), CNH, veículo, dados bancários, operacional (com termos).
- **Restaurante**, 5 etapas: conta, dados do restaurante, endereço, responsável, operacional. A localização vem do GPS do aparelho, e é ela que posiciona as vagas no mapa dos entregadores.
- Cada fluxo tem um controller próprio (`register_*_controller.dart`) e widgets compartilhados em `screens/widgets/`: barra de progresso, campo, erro, etapa de endereço e título de seção.

### Home do entregador (4 abas)

Barra de navegação flutuante: **Mapa · Vagas · Agenda · Perfil**. A aba Agenda mostra um selo dourado com o número de turnos futuros.

**Mapa** (`_HomeTab` e `home/mapa_entregador.dart`)
- Pins por restaurante mostram o maior valor de turno livre. A cor indica se ainda há vaga livre.
- **Agrupamento (clustering):** restaurantes que ficariam sobrepostos viram uma bolha "N · até R$ X". O agrupamento é calculado por distância em pixels no nível de zoom inteiro e fica em cache por zoom. Ao aproximar, a bolha se desfaz em pins.
- Barra de status no topo, botões de centralizar e de zoom, e marcador de localização animado.
- Tocar num pin abre a folha do restaurante com os turnos. O botão **Ir** abre a rota no Waze ou no Google Maps (`utils/navegacao.dart`).
- Limites de zoom definidos em `_MapaEstilo` (mínimo e máximo).

**Vagas** (`_VagasTab`)
- Lista agrupada por dia, com cabeçalhos "Hoje", "Amanhã" e data.
- Filtros: Todas, Hoje, Amanhã, Até 5 km.
- Ordenação: Padrão (data), Mais próximas, Mais longe, Valor maior, Valor menor. As ordenações por distância pedem a localização.
- As vagas indisponíveis ficam recolhidas num botão no fim de cada dia.
- O card mostra o restaurante, o horário, a distância e o valor em destaque. Tocar abre o detalhe e o botão de agendar.

**Agenda** (`_AgendamentosTab`)
- Separa próximos turnos e histórico.
- O resumo mostra o valor a receber e o total já realizado.
- O detalhe do turno (`home/agendamento_sheets.dart`) permite cancelar.

**Perfil** (`home/perfil_tab.dart`)
- Cabeçalho com o nome em Anton e uma pílula dourada com o papel.
- Dados da conta, edição de perfil, "Como funciona" e "Sair da conta".

### Home do restaurante (4 abas)

Abas: **Início · Vagas · Escala · Perfil** (`home/restaurante_tabs.dart` e `home_screen.dart`).
- **Início:** painel com vagas abertas, vagas preenchidas, turnos de hoje e custo dos próximos 7 dias. Avisa quando uma vaga começa em menos de 24 h sem entregador.
- **Vagas:** criar, editar, excluir e duplicar. Filtros: Próximas, Abertas, Preenchidas, Encerradas. Status: Aberta (verde), Preenchida (ciano), Concluída ou Expirada (cinza).
- **Escala:** mostra quem vem em cada turno (nome, telefone e veículo). Os turnos podem ser concluídos (botão verde) ou cancelados (contorno vermelho).

### Sincronização entre abas

As abas vivem num `IndexedStack`. Quando uma ação muda dados que outra aba mostra, por exemplo agendar uma vaga pelo mapa, quem fez a ação chama `AppEvents.notificarDadosAlterados()`. As abas interessadas escutam `AppEvents.dadosAlterados` e recarregam.

## Visual (tema)

O app tem um tema escuro único (`themeMode: ThemeMode.dark`), igual ao site. Não há mais seletor de tema claro/escuro.

| Arquivo | Conteúdo |
|---|---|
| `lib/theme/app_colors.dart` | Paleta `AppColors`: `bg` #070E26, `navy` #0A1230, `card` #0E1A40, `blue` #1E7BFF, `cyan` #4FC3FF, `gold` #F5B301, `text` #EAF0FF, `muted` #9FB0D8, `green` #25D366, `red` #FF5D6C e variações, além do gradiente dos cards. |
| `lib/theme/app_theme.dart` | `AppTheme.dark` (Material 3), com ColorScheme, TextTheme e temas de AppBar, Card, botões, campos, Chip, SnackBar, BottomSheet, Dialog, Checkbox, Switch, ListTile e progresso. Inclui também `AppButtonStyles`. |
| `lib/theme/app_widgets.dart` | `AppBackground`, `Eyebrow`, `AppTitle`, `AppCard`, `AppIconBlock`, `AppField`. |

**Fontes** (`google_fonts`):
- **Anton** nos títulos: sempre em maiúsculas, espaçamento 0.5, altura 1.05.
- **Archivo** no corpo do texto.
- **Eyebrow:** Archivo 11, negrito, espaçamento 2.2, dourado.

**Botões:** em pílula (StadiumBorder), padding 20×10, texto 14 em negrito. Variantes em `AppButtonStyles`:
- `primary`: azul com brilho;
- `green`;
- `outline`: ciano;
- `ghost`;
- `danger`;
- `dangerOutline`;
- `small(base)`: tamanho compacto, padding 14×6 e texto 12.

O brilho colorido é desenhado com `backgroundBuilder`. Botões desabilitados ficam com 50% de opacidade.

**Cards:** raio 16, borda azul a 20%, gradiente #0F1D47 → #0A1434 e sombra preta a 25%. Use `AppCard` ou `AppTheme.cardDecoration()`.

**Campos:** fundo navy a 80%, raio 12, borda azul a 25%, borda azul de 2 px com foco e vermelho para erro. O rótulo vai acima do campo, via `AppField`.

**Chips:** em pílula. O chip normal é navy com borda azul. O selecionado é dourado a 10%, com borda e texto dourados.

**Regra:** nas telas, use `AppColors.*` ou `Theme.of(context)` em vez de escrever cores. As únicas cores fixas que sobram, de propósito, são:
- o cinza de fundo do mapa, que combina com os tiles;
- as cores das marcas Waze e Google Maps.

## Desempenho do mapa

- `utils/map_tile_provider.dart` usa um único cliente HTTP com keep-alive e retry para todos os tiles.
  - Usa o cache em disco do `flutter_map`.
  - Cancela os tiles que deixaram de ser necessários quando o zoom muda rápido.
  - Um tile que falha vira transparente.
- Os tiles dos zooms mais afastados em volta da posição são baixados com antecedência, então afastar o zoom é instantâneo.
- O agrupamento de pins fica em cache por nível de zoom. Uma lista de vagas nova invalida esse cache.
- A animação de câmera usa um `AnimationController` criado no `initState`.
  - Antes ele era `late final` com inicializador preguiçoso e acabava sendo criado no `dispose`.
  - Isso deixava um Scaffold "fantasma" registrado no `ScaffoldMessenger` e quebrava o SnackBar do login seguinte.

## Camadas do código

```
lib/
  main.dart                 TransDeliveryApp (MaterialApp + tema) e AuthGate
  theme/                    paleta, ThemeData e widgets do visual
  core/
    entities/               VagaEntity, AgendamentoEntity, UserEntity, RestauranteEntity
    models/                 conversão JSON ⇄ entidade
    resources/app_strings   textos do app
    routes/                 rotas nomeadas
    theme/system_bars       estilo da barra de status/navegação
    app_events.dart         barramento de "dados alterados"
  services/                 acesso à API e ao aparelho
  screens/
    home_screen.dart        shell das abas e widgets compartilhados (com `part`s em home/)
    home/                   mapa (clustering), abas do restaurante, perfil, sheets de agendamento
    register_*/             cadastros em etapas (controller + steps)
    widgets/                peças comuns do cadastro
  utils/                    HttpClient, formatação, máscaras, tiles do mapa, navegação externa
```

### Endpoints usados

| Serviço | Endpoints |
|---|---|
| `auth_service` | `POST /auth/login`, `POST /auth/register` |
| `perfil_service` | `GET/PUT /auth/me`, `GET /auth/users/{id}` |
| `vagas_service` | `GET/POST /vagas`, `GET/PUT/DELETE /vagas/{id}`, `GET /vagas/minhas` |
| `agendamento_service` | `GET/POST /agendamentos`, `GET /agendamentos/{id}`, `GET /agendamentos/restaurante`, `PATCH /agendamentos/{id}/{acao}` |
| `address_service` | `GET /address/{cep}` |

A URL base vem de `--dart-define=API_BASE_URL=...`. Sem ela, o app usa o padrão definido em `utils/http_client.dart`. Os endpoints que a API ainda não tem estão descritos em [PROMPT_API.md](PROMPT_API.md). Enquanto eles não existirem, o app mostra uma mensagem amigável.

## Testes

- `test/core_test.dart`: 18 testes de entidades, models e formatação. Rode com `flutter test`.
- `integration_test/click_criar_conta_test.dart`: fluxo de "Criar conta".
- `flutter analyze` está sem avisos.

## Pendências conhecidas

- As vagas de teste do backend (perfil `test`) estão vencidas, então as listas aparecem vazias. É preciso gerar vagas futuras para ver os cards preenchidos.
- O `google_fonts` baixa Anton e Archivo na primeira execução. Sem internet, o app usa a fonte padrão. Para funcionar offline, as fontes podem ser embutidas em `assets/`.
- A edição de perfil, a escala do restaurante e a conclusão ou o cancelamento de turnos dependem dos endpoints descritos em `PROMPT_API.md`.
