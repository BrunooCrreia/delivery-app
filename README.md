# TransDelivery

O TransDelivery é um aplicativo Flutter de **vagas de turno para entregadores**. Restaurantes publicam turnos com data, horário e valor fixo, e entregadores da região agendam esses turnos. Não é um app de pedidos ou de coleta e entrega.

O backend é a API Spring Boot do repositório `delivery-backend-api`.

O visual é um tema escuro único, igual ao site (azul-marinho, azul e dourado, títulos em Anton). A descrição completa do app atual (telas, tema, desempenho do mapa, endpoints e pendências) está em [docs/ESTADO_ATUAL.md](docs/ESTADO_ATUAL.md).

## Funcionalidades

**Entregador (MOTOBOY)**
- **Mapa:** mostra as vagas abertas como pins com o valor, a vaga mais próxima e o próximo turno agendado.
- **Vagas:** lista de vagas abertas com filtros (Todas, Hoje, Amanhã, Até 5 km) e a distância até cada uma.
- **Agendar:** o entregador confirma o turno e ele vai para a Agenda.
- **Agenda:** separa próximos turnos e histórico, mostra o valor a receber e o total já realizado, e permite cancelar um turno*.
- **Perfil:** dados da conta, edição* e "Como funciona".

**Restaurante**
- **Início:** painel com vagas abertas, vagas preenchidas, turnos de hoje e custo dos próximos 7 dias. Avisa quando há vaga começando em menos de 24 h sem entregador.
- **Vagas:** criar, editar, excluir e duplicar vagas, com filtros Próximas, Abertas, Preenchidas e Encerradas.
- **Escala:** mostra quem vem trabalhar em cada turno, com nome, telefone e veículo do entregador*. Permite concluir ou cancelar o turno*.
- **Cadastro:** a localização é capturada pelo GPS do aparelho. É por ela que as vagas aparecem no mapa dos entregadores.

\* Depende de endpoints novos na API, descritos em [docs/PROMPT_API.md](docs/PROMPT_API.md). Enquanto a API não tiver esses endpoints, o app mostra uma mensagem amigável em vez de quebrar.

## Rodando

```bash
flutter pub get
flutter run --dart-define=API_BASE_URL=http://SEU_IP:8080
```

Sem o `--dart-define`, o app usa a URL de desenvolvimento definida em `lib/utils/http_client.dart`.

## Estrutura

```
lib/
  theme/       paleta (AppColors), ThemeData (AppTheme) e widgets do visual
  core/        entidades, models, rotas, barras do sistema, strings, AppEvents
  services/    acesso à API (vagas, agendamentos, perfil, auth, CEP, GPS)
  screens/
    home_screen.dart          shell com abas por tipo de usuário e widgets compartilhados
    home/                     abas do restaurante, perfil e detalhe de agendamento
    register_*/               cadastros em etapas
  utils/       HttpClient, formatação, máscaras, tiles do mapa, navegação externa
```
