class AppStrings {
  AppStrings._();

  // ── App ──────────────────────────────────────────────────────────────────────
  static const appNome = 'Trans Delivery';
  static const appNomeDisplay = 'TransDelivery';

  // ── Home Screen ──────────────────────────────────────────────────────────────
  static const sair = 'Sair';
  static const tabHome = 'Home';
  static const tabVagas = 'Vagas';
  static const tabAgendamentos = 'Agendamentos';
  static const tabSettings = 'Settings';
  static const obtendoLocalizacao = 'Obtendo sua localização...';
  static const verVagasDisponiveis = 'Ver vagas disponíveis';
  static const vagasDisponiveis = 'Vagas disponíveis';
  static const atualizar = 'Atualizar';
  static const nenhumaVagaDisponivel = 'Nenhuma vaga disponível no momento.';
  static const settingsTema = 'Tema';
  static const settingsTemaSistema = 'Sistema';
  static const settingsModoClaro = 'Claro';
  static const settingsModoDark = 'Escuro';
  static const settingsAparencia = 'Aparência';
  static const settingsConta = 'Conta';
  static const settingsUsuario = 'Usuário';
  static const settingsSemNome = 'Usuário';
  static const verDetalhes = 'Ver detalhes';

  // ── Login Screen ─────────────────────────────────────────────────────────────
  static const bemVindo = 'Bem-vindo! Autenticacao realizada.';
  static const subtituloLogin =
      'Vagas de entregador em restaurantes perto de você';
  static const informeEmailOuTelefone = 'Informe e-mail ou telefone';
  static const informeSuaSenha = 'Informe sua senha';
  static const senhaMinCaracteres = 'A senha deve ter ao menos 6 caracteres';
  static const lembrarSenha = 'Lembrar senha';
  static const esqueciSenha = 'Esqueci minha senha';
  static const recuperacaoNaoImplementado =
      'Link de recuperacao ainda nao implementado.';
  static const entrar = 'Entrar';
  static const naoTemConta = 'Nao tem conta?';

  // ── Register Type Screen ──────────────────────────────────────────────────────
  static const descricaoEntregador = 'Quero me candidatar a vagas de entrega.';
  static const descricaoRestaurante =
      'Quero cadastrar meu restaurante e publicar vagas.';

  // ── Localização (cadastro) ────────────────────────────────────────────────────
  static const localizacaoTituloObrigatoria = 'Localização do estabelecimento';
  static const localizacaoTituloOpcional = 'Sua localização (opcional)';
  static const localizacaoCapturada = 'Localização capturada';
  static const localizacaoDica =
      'Faça isso no local — é por ela que suas vagas aparecem no mapa.';
  static const localizacaoObrigatoria =
      'Toque em "Usar GPS" para registrar a localização do estabelecimento.';

  // ── CEP / Endereço ────────────────────────────────────────────────────────────
  static const buscandoCep = 'Buscando endereco pelo CEP...';
  static const cepInvalido = 'CEP invalido. Verifique e tente novamente.';
  static const erroBuscarCep = 'Nao foi possivel buscar o endereco pelo CEP.';

  // ── Registro geral ────────────────────────────────────────────────────────────
  static const cadastroEntregador = 'Cadastro de Entregador';
  static const cadastroRestaurante = 'Cadastro de Restaurante';

  static const dadosPessoais = 'Dados pessoais';
  static const nome = 'Nome';
  static const sobrenome = 'Sobrenome';
  static const cpf = 'CPF';
  static const informeCpf = 'Informe seu CPF';
  static const cpfIncompleto = 'CPF incompleto';
  static const dataNascimento = 'Data de nascimento';
  static const informeDataNascimento = 'Informe sua data de nascimento';
  static const dataIncompleta = 'Data incompleta';

  static const tipocontaRestaurante = 'Restaurante';
  static const tipocontaEntregador = 'Entregador';
  static const comoVoceQuerSeCadastrar = 'Como você quer se cadastrar?';
  static const escolhaTipoConta = 'Escolha o tipo de conta que deseja criar.';
  static const emailESenha = 'E-mail e senha';
  static const email = 'E-mail';
  static const informeEmail = 'Informe seu e-mail';
  static const emailInvalido = 'E-mail invalido';
  static const telefone = 'Telefone / WhatsApp';
  static const informeTelefone = 'Informe seu telefone';
  static const telefoneInvalido = 'Telefone invalido';
  static const senha = 'Senha';
  static const informeSenha = 'Informe a senha';
  static const minimo6Caracteres = 'Minimo 6 caracteres';
  static const confirmarSenha = 'Confirmar senha';
  static const confirmeSenha = 'Confirme a senha';
  static const senhasNaoConferem = 'As senhas nao conferem';

  static const enderecoResidencial = 'Endereco residencial';
  static const endereco = 'Endereco';
  static const bairro = 'Bairro';
  static const numero = 'Numero';
  static const cidade = 'Cidade';
  static const uf = 'UF';
  static const cep = 'CEP';
  static const complemento = 'Complemento (opcional)';
  static const latitude = 'Latitude';
  static const longitude = 'Longitude';

  static const campoObrigatorio = 'Campo obrigatorio';
  static const obrigatorio = 'Obrigatorio';
  static const invalido = 'Invalido';

  static const precisaAceitarTermos = 'Voce precisa aceitar os termos de uso.';
  static const precisaLerTermos =
      'Leia os termos até o final para habilitar esta opção.';
  static const roleParaLerTudo = 'Role até o final para continuar';
  static const confirmar = 'Confirmar';
  static const termosTitulo = 'Termo de Condições de Uso';
  static const liEAceito = 'Li e aceito os ';
  static const termosUso = 'Termos de Uso';

  static const proximo = 'Proximo';
  static const voltar = 'Voltar';
  static const criarConta = 'Criar conta';
  static const entregadorCadastrado = 'Entregador cadastrado com sucesso!';
  static const restauranteCadastrado = 'Restaurante cadastrado com sucesso!';
  static const cadastroConcluidoLogin =
      'Cadastro concluido. Faca login para continuar.';

  // ── Restaurante - Step 1 (Conta) ──────────────────────────────────────────────
  static const dadosConta = 'Dados da conta';
  static const etapa1de7 = 'Etapa 1 de 5';

  // ── Restaurante - Step 2 (Estabelecimento) ────────────────────────────────────
  static const dadosEstabelecimento = 'Dados do estabelecimento';
  static const etapa2de7 = 'Etapa 2 de 5';
  static const razaoSocial = 'Razao social';
  static const cnpj = 'CNPJ';
  static const cnpjInvalido = 'CNPJ invalido (14 digitos)';
  static const informeCnpj = 'Informe o CNPJ';
  static const tipoNegocio = 'Tipo de negocio';
  static const informeTipoNegocio = 'Selecione o tipo de negocio';

  // ── Restaurante - Step 3 (Responsável) ───────────────────────────────────────
  static const dadosResponsavel = 'Responsavel pelo estabelecimento';
  static const etapa3de7 = 'Etapa 3 de 5';
  static const nomeResponsavel = 'Nome do responsavel';
  static const cpfResponsavel = 'CPF do responsavel';
  static const cpfResponsavelInvalido = 'CPF invalido (11 digitos)';
  static const cargoResponsavel = 'Cargo';
  static const informeCargo = 'Selecione o cargo';

  // ── Restaurante - Step 4 (Endereço) ──────────────────────────────────────────
  static const dadosEndereco = 'Endereco do estabelecimento';
  static const etapa4de7 = 'Etapa 4 de 5';

  // ── Restaurante - Step 5 (Operacional) ───────────────────────────────────────
  static const dadosOperacional = 'Dados operacionais';
  static const etapa5de7 = 'Etapa 5 de 5';
  static const diasFuncionamento = 'Dias de funcionamento';
  static const horarioFuncionamento = 'Horario de funcionamento';
  static const horarioAbertura = 'Hora de abertura';
  static const horarioFechamento = 'Hora de fechamento';
  static const raioEntrega = 'Raio maximo de entrega';
  static const veiculosAceitos = 'Tipos de veiculo aceitos';
  static const selecioneDias = 'Selecione pelo menos um dia de funcionamento.';
  static const informeHorario = 'Informe o horario de funcionamento.';
  static const selecioneVeiculo = 'Selecione pelo menos um tipo de veiculo.';
  static const dadosFinanceiro = 'Dados financeiros';
  static const cadastrarRestaurante = 'Cadastrar restaurante';

  // ── Entregador - Etapas ───────────────────────────────────────────────────────
  static const etapaEntregador1 = 'Etapa 1 de 7';
  static const etapaEntregador2 = 'Etapa 2 de 7';
  static const etapaEntregador3 = 'Etapa 3 de 7';
  static const etapaEntregador4 = 'Etapa 4 de 7';
  static const etapaEntregador5 = 'Etapa 5 de 7';
  static const etapaEntregador6 = 'Etapa 6 de 7';
  static const etapaEntregador7 = 'Etapa 7 de 7';

  // ── Entregador - Step 1 (Dados Pessoais) ─────────────────────────────────────
  static const nomeCompleto = 'Nome completo';
  static const informeNomeCompleto = 'Informe o nome completo';
  static const informeNomeSobrenome = 'Informe nome e sobrenome';
  static const rg = 'RG';
  static const informeRg = 'Informe o RG';
  static const rgInvalido = 'RG invalido';
  static const selfieDoc = 'Foto/Selfie (ID, URL ou referencia)';
  static const informeSelfie = 'Informe a selfie/documento de identificacao';
  static const nomeMae = 'Nome do contato de emergencia (opcional)';
  static const telefoneEmergencia = 'Telefone de emergencia';
  static const informeTelefoneEmergencia = 'Informe o telefone de emergencia';

  // ── Entregador - Step 2 (Acesso) ──────────────────────────────────────────────
  static const contatoEAcesso = 'Contato e acesso';

  // ── Entregador - Step 4 (CNH) ─────────────────────────────────────────────────
  static const cnhESeguranca = 'CNH e seguranca';
  static const cnhNumero = 'Numero da CNH';
  static const informeCnhNumero = 'Informe o numero da CNH';
  static const cnhNumeroInvalido = 'Numero de CNH invalido';
  static const cnhValidade = 'Validade da CNH';
  static const informeCnhValidade = 'Informe a validade da CNH';
  static const cnhFrente = 'CNH frente (ID, URL ou referencia)';
  static const informeCnhFrente = 'Informe a foto da frente da CNH';
  static const cnhVerso = 'CNH verso (ID, URL ou referencia)';
  static const informeCnhVerso = 'Informe a foto do verso da CNH';

  // ── Entregador - Step 5 (Veículo) ─────────────────────────────────────────────
  static const veiculoDeTrabalho = 'Veiculo de trabalho';
  static const tipoVeiculo = 'Tipo de veiculo';
  static const selecioneVeiculoTipo = 'Selecione o tipo do veiculo.';
  static const marcaEModelo = 'Marca e modelo';
  static const informeMarcaModelo = 'Informe a marca e modelo';
  static const ano = 'Ano';
  static const informeAno = 'Informe o ano';
  static const anoInvalido = 'Ano invalido';
  static const placa = 'Placa';
  static const informePlaca = 'Informe a placa';
  static const placaInvalida = 'Placa invalida';

  // ── Entregador - Step 6 (Bancário) ────────────────────────────────────────────
  static const dadosBancarios = 'Dados bancarios';
  static const banco = 'Banco';
  static const agencia = 'Agencia';
  static const conta = 'Conta';
  static const chavePix = 'Chave PIX';
  static const cpfTitularConta = 'CPF do titular da conta';
  static const informeCpfTitular = 'Informe o CPF do titular';

  // ── Entregador - Step 7 (Operacional) ─────────────────────────────────────────
  static const regiaoAtuacao = 'Regiao de atuacao';
  static const horariosDisponiveis = 'Horarios disponiveis';
  static const possuiMei = 'Possui MEI?';
  static const cnpjMei = 'CNPJ do MEI';
  static const informeCnpjMei = 'Informe o CNPJ do MEI';
  static const nomeEmpresarialMei = 'Nome empresarial do MEI';
  static const informeNomeEmpresarial = 'Informe o nome empresarial';

  // ── Legado ─────────────────────────────────────────────────────────────────────
  static const dadosRestaurante = 'Dados do restaurante';
  static const localizacao = 'Localizacao';
  static const nomeRestaurante = 'Nome do restaurante';
  static const cpfCnpj = 'CPF / CNPJ';
  static const taxaEntrega = 'Taxa de entrega (R\$)';
  static const estado = 'Estado';
  static const informeTaxaEntrega = 'Informe a taxa de entrega';
  static const valorInvalido = 'Valor invalido';
  static const etapa1de3 = 'Etapa 1 de 3';
  static const etapa2de3 = 'Etapa 2 de 3';
  static const etapa3de3 = 'Etapa 3 de 3';
}
