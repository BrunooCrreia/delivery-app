# Prompt para o projeto `delivery-backend-api`

> Cole tudo abaixo da linha no agente que trabalha no repositório da API
> (`C:\Users\Bruno\OneDrive\Documentos\Workspace\delivery-backend-api`).

---

## Contexto

Você está trabalhando na API Spring Boot do **TransDelivery** (`com.wilder.delivery_api`). Leia o `AGENTS.md` antes de começar e siga as convenções dele: camadas `controller → service → repository → model → dto`, builders manuais (sem Lombok), mapeamento manual para DTO nos services, erros sempre no formato `{"error": "..."}` via `GlobalExceptionHandler`, e o usuário autenticado sempre vem do JWT (`@AuthenticationPrincipal User user`), nunca de um id enviado pelo cliente.

**O conceito do produto:** o TransDelivery é um marketplace de **vagas de turno** para entregadores. Não é um app de coleta e entrega estilo iFood: não existem pedidos, coletas nem rotas.
- O **restaurante** publica uma vaga: um turno com data, hora de início, hora de fim e valor fixo (ex.: "Entregador para o almoço, sáb 11:00–15:00, R$ 80").
- O **entregador (MOTOBOY)** vê as vagas abertas perto dele e agenda um turno. Cada vaga aceita um único entregador.
- O restaurante vê quem vem trabalhar (a "Escala") e, depois do turno, marca como concluído.

O app Flutter já foi atualizado para o contrato descrito abaixo e trata a ausência destes endpoints com mensagens amigáveis. Por isso cada item pode ser entregue separadamente, mas **os nomes de rota e de campo precisam ser exatamente os descritos aqui**.

### Regra importante sobre códigos HTTP

No app, **401 e 403 deslogam o usuário** (são tratados como token inválido). Então:
- Use **401** só para token ausente ou inválido.
- Regras de negócio (tipo de usuário errado, status inválido, horário passado etc.) devem responder **400** (requisição inválida), **404** (não existe ou não pertence ao usuário) ou **409** (conflito de estado), sempre com `{"error": "mensagem em português"}`.

---

## Parte 1 — Bugs que bloqueiam o fluxo atual (prioridade máxima)

### 1.1 Agendar não marca a vaga como preenchida
Em `AgendamentoService.create`, a vaga continua `ABERTA` depois de agendada. Por isso ela segue aparecendo para outros entregadores e o restaurante ainda consegue editá-la ou excluí-la.
- Ao criar o agendamento, mude `vaga.status` para `CONFIRMADA` na mesma transação.
- Antes de criar, valide que a vaga está `ABERTA` e que `data + horaInicio` ainda está no futuro. Se não estiver, responda **409** "Esta vaga não está mais disponível."
- Valide que o entregador não tem outro agendamento ativo (`PENDENTE` ou `CONFIRMADO`) com horário sobreposto no mesmo dia. Se tiver, responda **409** "Você já tem um turno nesse horário."
- Proteja contra corrida (dois entregadores agendando ao mesmo tempo): use lock pessimista na leitura da vaga (`@Lock(PESSIMISTIC_WRITE)` num `findByIdForUpdate`) ou um `@Version` em `Vaga`.

### 1.2 Restaurante novo nunca consegue publicar vaga
`AuthService.register` cria o `Restaurante` com `aprovado = null`, e `VagaService.create` exige `aprovado == true`. Hoje não existe nenhuma forma de aprovar um restaurante.
- Adicione a propriedade `app.restaurantes.aprovacao-automatica` (padrão `true`). Quando for `true`, o restaurante já nasce com `aprovado = true`.
- Crie `PATCH /admin/restaurantes/{id}/aprovar`, restrito a usuário `ADMIN` (403 para os demais), que marca `aprovado = true`.
- Inclua `aprovado` (Boolean, só para RESTAURANTE; `null` para os outros tipos) em `LoginResponse`, tanto no login quanto no registro. O app usa esse campo para mostrar o aviso "cadastro em análise".
- Troque a mensagem de `VagaService.create` para **409** "Seu cadastro ainda está em análise." (o app também reconhece o texto antigo, que contém "not approved").

### 1.3 `IllegalArgumentException` responde 401
`GlobalExceptionHandler.handleIllegalArgument` devolve `UNAUTHORIZED`. Isso faz o app deslogar, por exemplo, quando um restaurante tenta uma ação de entregador. Mude para **400**. Aproveite para corrigir o typo `"Database e22rror: "`.

### 1.4 Rota inexistente responde 500
Hoje uma rota sem mapeamento cai em `handleAll` e responde 500 ("No static resource ..."). Trate `NoResourceFoundException` → **404** e `HttpRequestMethodNotSupportedException` → **405**.

### 1.5 `Agendamento.vaga` é `@OneToOne(unique = true)`
Com essa restrição, depois que um agendamento for cancelado ninguém mais consegue pegar a mesma vaga. Troque para `@ManyToOne` (remova o `unique`), e substitua `existsByVaga` por `existsByVagaIdAndStatusIn(vagaId, [PENDENTE, CONFIRMADO])`. Se o banco for gerenciado com `ddl-auto`, documente como remover a constraint unique existente (SQL Server).

---

## Parte 2 — Endpoints novos que o app já consome

### 2.1 Enums
- `AgendamentoStatus`: adicione `CONCLUIDO`. Fica `PENDENTE, CONFIRMADO, CANCELADO, CONCLUIDO`.
- `VagaStatus`: adicione `CONCLUIDA` e `CANCELADA`. Fica `ABERTA, CONFIRMADA, CONCLUIDA, CANCELADA`.

### 2.2 `PATCH /agendamentos/{id}/cancelar`
- Pode ser chamado pelo **entregador dono do agendamento** ou pelo **restaurante dono da vaga**. Para qualquer outro usuário, responda 404 (não vaze a existência do registro).
- Só é permitido se o status for `PENDENTE` ou `CONFIRMADO` e o turno ainda não tiver começado. Caso contrário, **409**.
- Efeito: agendamento → `CANCELADO`, vaga → `ABERTA` (volta a aparecer para outros entregadores).
- Resposta **200**: `AgendamentoDetalhadoResponse` (`{id, status, vaga}`).

### 2.3 `PATCH /agendamentos/{id}/concluir`
- Só pode ser chamado pelo **restaurante dono da vaga** (para os demais, 404).
- Só é permitido se o status for `CONFIRMADO` e o turno já tiver começado (`agora >= data + horaInicio`). Caso contrário, **409**.
- Efeito: agendamento → `CONCLUIDO`, vaga → `CONCLUIDA`.
- Resposta **200**: `AgendamentoDetalhadoResponse`.

### 2.4 `GET /agendamentos/restaurante`
Lista os agendamentos de todas as vagas do restaurante autenticado (qualquer status), ordenados por `vaga.data, vaga.horaInicio`. Se quem chamar não for RESTAURANTE, responda 400.

**Declare este mapeamento antes de `GET /agendamentos/{id}`** ou restrinja `{id}` com regex (`/{id:\\d+}`). Sem isso, "restaurante" é interpretado como id.

Formato de resposta (novo DTO `AgendamentoRestauranteResponse`):
```json
[
  {
    "id": 12,
    "status": "CONFIRMADO",
    "vaga": { /* mesmo VagaResponse de GET /vagas */ },
    "motoboy": {
      "id": 7,
      "nome": "João Silva",
      "telefone": "11987654321",
      "tipoVeiculo": "Moto",
      "marcaModelo": "Honda CG 160",
      "placa": "ABC1D23"
    }
  }
]
```
Não exponha CPF, RG, CNH, dados bancários nem endereço do entregador nesse DTO.

### 2.5 Endereço do restaurante em `VagaResponse`
Acrescente estes campos ao formato flat que já existe (todos podem ser `null`):
`restauranteEndereco`, `restauranteNumero`, `restauranteBairro`, `restauranteCidade`, `restauranteEstado`.
O entregador precisa saber para onde ir. O app já lê esses campos.

### 2.6 `GET /auth/me`
Retorna o `UserDTO` do usuário do JWT (401 sem token). Para RESTAURANTE, acrescente `aprovado` e use o endereço do `Restaurante` (o app mostra esses dados na aba Perfil).

**Declare este mapeamento antes de qualquer `/auth/{algo}` genérico.**

### 2.7 `PUT /auth/me`
Atualização **parcial**: só os campos presentes no body são alterados. Responde o `UserDTO` atualizado.
- Campos aceitos para MOTOBOY: `nome`, `telefone`, `tipoVeiculo`, `marcaModelo`, `placa`, `chavePix`, `regiaoAtuacao`, `horariosDisponiveis`.
- Campos aceitos para RESTAURANTE: `nome`, `telefone`, e opcionalmente `latitude`/`longitude`. Atualize também `Restaurante.nome`; se vierem coordenadas, atualize as do restaurante e as das vagas `ABERTA` dele.
- Ignore qualquer outro campo (principalmente `email`, `password`, `tipo` e `cpfCnpj`).

---

## Parte 3 — Regras e segurança

1. **`GET /auth/users/{id}` é público** e devolve CPF, RG, CNH e dados bancários de qualquer usuário. Exija autenticação e só permita o próprio usuário (ou ADMIN); para os demais, 404. O app só usa essa rota como fallback do `/auth/me` para o próprio id.
2. **Validação de `VagaRequest`:** `valor > 0` (`@Positive`); `data + horaInicio` no futuro; `horaFim != horaInicio` (fim menor que início significa turno que vira a noite, e isso é permitido); `descricao` com no máximo 120 caracteres.
3. **Editar ou excluir vaga:** além de exigir `status == ABERTA`, exija também que o turno não tenha começado (409).
4. **Excluir vaga com histórico:** uma vaga `ABERTA` pode ter agendamentos `CANCELADO` antigos (por causa do item 2.2). Remova esses registros na mesma transação antes do `delete`, ou faça soft delete com `VagaStatus.CANCELADA`.
5. **`GET /vagas`:** passe a devolver por padrão só vagas `ABERTA` com `data + horaInicio` no futuro, ordenadas por data e hora. Aceite `?status=` opcional para manter compatibilidade. O app continua filtrando do lado dele, então a mudança é segura.
6. **Coordenadas 0,0:** cadastros antigos do app enviavam `latitude = 0` e `longitude = 0`. Trate esses valores como "sem localização": não copie para a vaga e não considere em `/vagas/proximas`. O app novo já captura o GPS no cadastro e torna a localização obrigatória para restaurante.
7. **Segredos:** `application.yml` e `application.properties` têm a senha do banco versionada. Passe a ler de variável de ambiente (`${DB_PASSWORD}`) e documente isso no `AGENTS.md`.

---

## Parte 4 — Testes

Siga o padrão dos testes que já existem (`AgendamentoServiceTest`, `VagaServiceTest`, `*ControllerTest`) e cubra pelo menos:
- Agendar → vaga fica `CONFIRMADA`; agendar de novo a mesma vaga → 409; agendar vaga já começada → 409; turno sobreposto → 409.
- Cancelar pelo entregador dono, pelo restaurante dono e por um terceiro (404); cancelar depois do início → 409; a vaga volta para `ABERTA` e pode ser agendada de novo.
- Concluir antes do início → 409; concluir por quem não é o restaurante dono → 404.
- `GET /agendamentos/restaurante` não devolve agendamentos de outro restaurante e não traz CPF nem dados bancários.
- `GET /auth/me` sem token → 401; `PUT /auth/me` ignora `email` e `tipo`.
- `GET /auth/users/{id}` de outro usuário → 404.
- `IllegalArgumentException` → 400.

Ao final, atualize o `AGENTS.md` com as rotas novas, a propriedade `app.restaurantes.aprovacao-automatica` e a regra de códigos HTTP (401/403 só para autenticação).

## Critério de pronto
- `.\gradlew.bat test` passando.
- Fluxo manual com o perfil `test` (H2): registrar restaurante → publicar vaga → registrar entregador → `GET /vagas` mostra a vaga → `POST /agendamentos` → a vaga some de `GET /vagas` e aparece em `GET /agendamentos/restaurante` com o entregador → `PATCH .../cancelar` faz a vaga voltar → agendar de novo → após o horário, `PATCH .../concluir`.
