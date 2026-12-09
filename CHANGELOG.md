# Changelog

Formato baseado em [Keep a Changelog](https://keepachangelog.com/pt-BR/1.1.0/);
versões seguem [SemVer](https://semver.org/lang/pt-BR/).

## [1.0.3] - 2026-12-09

### Adicionado
- Ao congelar, cria atalhos do Word, Excel e PowerPoint na área de trabalho do
  Aluno (só os que faltam; um atalho que já abre o programa, com outro nome,
  é mantido). Como entram no modelo, voltam a cada restauração.

## [1.0.2] - 2026-12-09

### Corrigido
- Word sem atalho no Menu Iniciar (a busca só mostrava o "WordPad"): a
  conferência dos atalhos do Office achava o "Wordpad.lnk" dos Acessórios e
  pensava que o Word já tinha atalho. Agora compara pelo nome exato ou pelo
  programa para onde o atalho aponta.

## [1.0.1] - 2026-12-09

### Corrigido
- Conta Aluno: o Windows pedia para definir uma senha no primeiro login. Agora,
  ao instalar, a conta fica sem senha, com "a senha nunca expira" e "o usuário
  não pode alterar a senha" marcados.
- Office instalado para todos sem atalho no Menu Iniciar (ex.: Excel): os
  atalhos que faltam são recriados ao instalar e ao congelar.
- App: motor antigo instalado não deixava ler o status; agora aparece "MOTOR
  DESATUALIZADO" e "Instalar / reparar" usa o motor embutido.

### Alterado
- App: botões desativados ficam cinza (antes pareciam clicáveis).
- README reescrito como guia passo a passo, com prints das telas.
- A opção "Remover Microsoft Store e jogos" também remove o app "Microsoft 365
  (Office)", que pedia para instalar/entrar mesmo com o Office instalado.

## [1.0.0] - 2026-12-09

### Adicionado
- Aplicativo gráfico `CongelaPC.exe` (Python + CustomTkinter) com as telas
  Início, Sites bloqueados e Configurações, registro de atividades ao vivo e
  pedido de administrador ao abrir.
- O `.exe` leva o motor (`CongelaPC.ps1`) e a lista de sites embutidos; instala
  o motor em `C:\CongelaPC` e oferece "Atualizar motor" quando a versão
  embutida é mais nova que a instalada.
- Motor: variável `$VersaoMotor` e as ações `StatusJson`, `AplicarConfig` e
  `AplicarSites` para integração com o aplicativo.
- `build.ps1` (venv, dependências, validação do motor, PyInstaller com ícone e
  informações de versão).
- GitHub Actions: valida o motor (parser + PSScriptAnalyzer), gera o `.exe` e
  publica na Release a cada tag `v*`.

### Alterado
- Motor: ações não interativas saem com código 0 em sucesso e 1 em erro, com a
  mensagem de erro no stderr.
- Painel WinForms: o botão "Salvar e aplicar" das Configurações passou a chamar
  `AplicarConfig` (mesmos passos de antes).

### Sem mudança
- Script de inicialização da GPO, tarefa de reserva, tarefa "AoEntrar" e
  desligamento automático continuam chamando `powershell.exe -File
  C:\CongelaPC\CongelaPC.ps1` (nunca o `.exe`).
- Painel WinForms (`CongelaPC.bat`) e menu em texto (`CongelaPC.bat menu`)
  continuam funcionando como alternativa.
