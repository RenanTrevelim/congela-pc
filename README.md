<p align="center">
  <img src="assets/congelapc.png" width="96" alt="Ícone do CongelaPC">
</p>

<h1 align="center">CongelaPC</h1>

<p align="center">
  <b>O computador do laboratório volta "novinho" toda vez que liga.</b><br>
  Proteção para laboratórios escolares com Windows 10 e 11.
</p>

<p align="center">
  <a href="https://github.com/RenanTrevelim/congela-pc/releases/latest"><b>⬇️ Baixar o CongelaPC.exe (versão mais recente)</b></a>
</p>

<p align="center">
  <img src="docs/img/4-congelado.png" width="760" alt="Tela inicial do CongelaPC com o computador congelado">
</p>

---

## Sumário

- [Baixar](#baixar)
- [O que é](#o-que-é)
- [Como funciona, em 1 minuto](#como-funciona-em-1-minuto)
- [Antes de começar](#antes-de-começar)
- [Passo a passo: o primeiro computador](#passo-a-passo-o-primeiro-computador)
- [Entendendo a tela Início](#entendendo-a-tela-início)
- [No dia a dia](#no-dia-a-dia)
- [Bloquear sites](#bloquear-sites)
- [Configurações explicadas](#configurações-explicadas)
- [Levar para outros computadores](#levar-para-outros-computadores)
- [Atualizar o CongelaPC](#atualizar-o-congelapc)
- [Desinstalar](#desinstalar)
- [Problemas comuns](#problemas-comuns)
- [Limitações](#limitações)
- [Alternativa sem o aplicativo](#alternativa-sem-o-aplicativo)
- [Para desenvolvedores](#para-desenvolvedores)

---

## Baixar

O programa **não fica** na lista de arquivos desta página (ali está só o
código-fonte). Ele fica na área de **Releases**:

1. Abra a **[última versão](https://github.com/RenanTrevelim/congela-pc/releases/latest)**
   (ou, nesta página, procure **Releases** na coluna da direita e clique na versão
   marcada como **Latest**).
2. Desça até **Assets** e clique em **`CongelaPC.exe`**.

| Arquivo em Assets | O que é |
|---|---|
| **`CongelaPC.exe`** | ✅ **O programa.** É este que você baixa. |
| `CongelaPC.exe.sha256` | Código para conferir se o arquivo é o original ([como conferir](#o-windows-protegeu-o-computador)). |
| Source code (zip / tar.gz) | ❌ Só o código-fonte, que o GitHub coloca sozinho. **Não é o programa.** |

> 💡 O botão verde **"Code" → "Download ZIP"** também baixa só o código-fonte,
> sem o programa.

---

## O que é

O CongelaPC é um programa para quem cuida de laboratório de informática. Ele faz
cinco coisas:

| | Proteção | Na prática |
|---|---|---|
| 🧊 | **Congela a conta do aluno** | Tudo o que o aluno muda (arquivos, papel de parede, atalhos) some quando o PC reinicia. |
| 🚫 | **Só abre programas instalados** | Jogo baixado, programa de pendrive ou da pasta Downloads não abre. Word, Excel, navegador e os programas da escola abrem normalmente. |
| 🌐 | **Internet sem jogos e sem conteúdo adulto** | Sites de jogos ficam bloqueados, e conteúdo adulto é filtrado em qualquer navegador. O resto da internet fica livre para pesquisa. |
| 🕑 | **Hora certa e travada** | Fuso de Brasília, acertada pela internet. O aluno não consegue mudar a hora. |
| 🔌 | **Desliga sozinho** | Todo dia no horário que você escolher, com aviso na tela antes. |

Sua conta de administrador **não é afetada**: você continua instalando e usando
tudo normalmente.

---

## Como funciona, em 1 minuto

```mermaid
flowchart LR
    A["1. Instalar<br/>(cria a conta Aluno)"] --> B["2. Preparar<br/>a área de trabalho<br/>do Aluno"]
    B --> C["3. Congelar<br/>(tira uma 'foto'<br/>da conta Aluno)"]
    C --> D["Todo dia:<br/>o PC liga e o Aluno<br/>volta igual à foto"]
    D --> D
```

1. **Instalar**: o CongelaPC cria uma conta chamada **Aluno** e liga as proteções.
2. **Preparar**: você entra como Aluno e deixa a área de trabalho do jeito que quer.
3. **Congelar**: o CongelaPC tira uma "foto" da conta Aluno.
4. **Daí em diante**, toda vez que o computador liga, **antes da tela de login
   aparecer**, a conta Aluno volta a ser igual à foto. Ninguém precisa fazer nada.

> 💡 O programa só é necessário para **configurar**. Depois de instalado, a
> proteção funciona sozinha, mesmo que você apague o `CongelaPC.exe` do computador.

---

## Antes de começar

- ✅ **Windows 10 ou 11 Pro ou Education** (ou Enterprise).
  ❌ **Não funciona no Windows Home.**
  Para ver a edição: tecla Windows → digite `winver`.
- ✅ **Uma conta de administrador com senha.** É a sua conta, de onde você controla tudo.
- ✅ O arquivo **`CongelaPC.exe`** (um único arquivo; cabe em qualquer pendrive).
  Veja [onde baixar](#baixar).

---

## Passo a passo: o primeiro computador

### Passo 1: Abrir o CongelaPC

Entre no computador com a **sua conta de administrador** e dê dois cliques no
`CongelaPC.exe`. O Windows pergunta se o programa pode fazer alterações: clique em
**Sim**.

> ⚠️ Se aparecer **"O Windows protegeu o computador"**, clique em
> **Mais informações** → **Executar assim mesmo**. Veja
> [por que isso acontece](#o-windows-protegeu-o-computador).

Na primeira vez, a tela mostra **NÃO INSTALADO**:

<p align="center"><img src="docs/img/1-nao-instalado.png" width="720" alt="Tela com o estado NÃO INSTALADO"></p>

### Passo 2: Escolher as opções e instalar

Vá na aba **Configurações**, confira as opções (veja
[o que cada uma faz](#configurações-explicadas)) e clique em **Instalar / reparar**.
Leva alguns minutos; acompanhe pelo **Registro de atividades**, embaixo:

<p align="center"><img src="docs/img/2-configuracoes-instalar.png" width="720" alt="Aba Configurações durante a instalação"></p>

Linhas em **verde** `[ok]` = deu certo. Em **amarelo** `[aviso]` = funcionou com
ressalva. Em **vermelho** = erro (a mensagem explica o motivo).

### Passo 3: Instalar os programas da escola

Ainda na sua conta de administrador, instale o Office e os outros programas.

> ⚠️ **Sempre escolha "para todos os usuários"** na instalação. Programas
> instalados só para você não abrem na conta Aluno.

### Passo 4: Preparar a conta Aluno

1. **Reinicie** o computador.
2. Na tela de login, entre como **Aluno** (não tem senha).
3. Deixe a área de trabalho do jeito que os alunos devem encontrar: atalhos,
   papel de parede, página inicial do navegador...
   Os atalhos do **Word, Excel e PowerPoint** não precisam ser feitos à mão: o
   CongelaPC cria sozinho no passo 5.
4. **Saia da conta** (Iniciar → seu nome → **Sair**). Só bloquear a tela não basta.

Enquanto isso, a tela do CongelaPC mostra **DESCONGELADO**:

<p align="center"><img src="docs/img/3-descongelado.png" width="720" alt="Tela com o estado DESCONGELADO"></p>

### Passo 5: Congelar

Entre com a **sua conta de administrador**, abra o CongelaPC e clique em
**Congelar**. Pronto: a tela fica **verde**.

Ao congelar, o CongelaPC também:
- recria os atalhos do Office que faltam no **Menu Iniciar** (para a busca achar o Word, Excel...);
- coloca atalhos do **Word, Excel e PowerPoint** na área de trabalho do Aluno, se ainda não tiver.

<p align="center"><img src="docs/img/4-congelado.png" width="720" alt="Tela com o estado CONGELADO"></p>

### Passo 6: Conferir

Reinicie, entre como Aluno, crie um arquivo qualquer na área de trabalho e
reinicie de novo. O arquivo deve ter sumido. 🎉

---

## Entendendo a tela Início

O quadro grande mostra o estado do computador:

| Cor | Estado | O que significa |
|---|---|---|
| ⬜ Cinza | **NÃO INSTALADO** | O CongelaPC ainda não foi instalado neste PC. |
| 🟧 Laranja | **DESCONGELADO** | Modo manutenção: o que for feito na conta Aluno fica salvo. |
| 🟩 Verde | **CONGELADO** | A conta Aluno volta à "foto" toda vez que o PC liga. |
| 🟧 Laranja | **MOTOR DESATUALIZADO** | Este PC tem uma versão antiga. Veja [Atualizar](#atualizar-o-congelapc). |

A lista **Situação das proteções** mostra cada item com uma bolinha:
🟢 **verde** = funcionando, 🔴 **vermelho** = precisa de atenção, ⚪ **vazia** = só informação.

| Item | O que observar |
|---|---|
| Estado | CONGELADO ou DESCONGELADO. |
| Conta Aluno | **liberada**, ou **travada até reiniciar** (o aluno já usou a conta; ela só abre de novo depois de reiniciar). |
| Aluno logado agora | Se tem alguém usando a conta Aluno neste momento. |
| Estado salvo (foto) | Se já existe uma "foto" (você já congelou alguma vez). |
| Bloqueio de programas | Ativo na conta Aluno. É aplicado ao congelar. |
| Sites bloqueados | Quantos sites estão na lista. |
| Filtro de DNS (adulto) | Filtro de conteúdo adulto ativo. |
| Fuso horário / Hora atual | Deve ser Brasília e a hora certa. |
| Desligamento automático | Horário do desligamento diário. |
| Suspensão do PC | Bloqueada: o PC não "dorme", só apaga a tela. |
| Restauração antes do login | A peça principal: restaura o Aluno antes da tela de login. |
| Tarefa de reserva | Segunda garantia, caso a restauração principal não rode. |

Botões do lado direito:

- **Congelar**: tira uma "foto" nova da conta Aluno.
- **Descongelar (manutenção)**: para de restaurar, para você mudar a conta Aluno.
- **Restaurar aluno agora**: faz a restauração na hora, sem reiniciar (o Aluno precisa estar deslogado).
- **Atualizar status**: lê a situação de novo.
- **Ver registro de restauração**: mostra quando o PC foi restaurado e se houve erro.

---

## No dia a dia

### O que acontece sozinho

- Ao **ligar**: a conta Aluno é restaurada antes da tela de login.
- O aluno entra, usa e, ao sair, a conta fica **travada até o PC reiniciar**.
- No **horário configurado**: aparece um aviso e o computador desliga.

### Mudar alguma coisa na conta Aluno

1. Abra o CongelaPC → **Descongelar (manutenção)**.
2. Entre como Aluno, faça as mudanças e **saia da conta**.
3. Volte para a sua conta → CongelaPC → **Congelar**.

> O bloqueio de sites e de conteúdo adulto **continua ativo** mesmo descongelado.

### Instalar um programa novo

Não precisa descongelar: instale pela sua conta de administrador, **para todos os
usuários**. Só descongele se quiser colocar o atalho dele na área de trabalho do
Aluno.

Instalou o **Office** depois de congelar? Basta clicar em **Congelar** de novo
(com o Aluno deslogado): os atalhos do Word, Excel e PowerPoint são criados.

---

## Bloquear sites

Aba **Sites bloqueados**: digite o endereço, clique em **Bloquear este site** e
depois em **Salvar e aplicar**. Feche e abra o navegador para valer.

<p align="center"><img src="docs/img/5-sites.png" width="720" alt="Aba Sites bloqueados"></p>

- `poki.com` bloqueia o site **e** tudo o que termina com ele (`www.poki.com`, `jogos.poki.com`...).
- `xbox.com/play` bloqueia **só** aquele caminho; o resto do site funciona.
- Linhas que começam com `#` são comentários (não bloqueiam nada).
- Vale para **Chrome, Edge, Brave e Firefox**. Conteúdo adulto já é bloqueado
  pelo filtro de DNS em qualquer navegador; a lista é para jogos e afins.

---

## Configurações explicadas

| Opção | O que faz | Quando mudar |
|---|---|---|
| **Desligar todos os dias** + horário | Desliga o PC no horário escolhido (horário de Brasília). | Ajuste para o fim do último turno. |
| **Avisar antes (minutos)** | Mostra o aviso de desligamento com esta antecedência. | Aumente se os alunos precisam salvar trabalhos. |
| **Impedir suspensão e hibernação** | O PC nunca "dorme", só apaga a tela. Garante que a restauração e o desligamento funcionem. | Deixe marcado. |
| **Apagar a tela após (min)** | Economia de energia. `0` = nunca apaga. | À vontade. |
| **Filtro de DNS familiar** | Bloqueia conteúdo adulto, proxies e VPNs em qualquer programa. | Desmarque se a rede da escola exige um DNS próprio (login de rede, servidor interno). |
| **Bloquear Prompt de Comando e PowerShell** | O aluno não abre o terminal. | Desmarque se há aula de programação que usa terminal. |
| **Liberar a pasta C:\Projetos** | Pasta onde o aluno **pode** rodar programas que ele mesmo criou. É apagada a cada inicialização. | Marque para aulas de programação (C, Pascal...). |
| **Remover Microsoft Store, jogos e o app "Microsoft 365 (Office)"** | Remove a Loja, os jogos do Windows e o app que pede para "instalar o Office" mesmo com ele instalado. | **Só vale ao clicar em Instalar / reparar.** |

Mudou algo depois de instalado? Clique em **Salvar e aplicar**. Não precisa
reinstalar (exceto a última opção da tabela).

---

## Levar para outros computadores

Você só precisa do **`CongelaPC.exe`**. A lista de sites e tudo o mais já vão
dentro dele.

1. Copie o `CongelaPC.exe` para um pendrive.
2. Em cada PC, siga o [passo a passo](#passo-a-passo-o-primeiro-computador).

> 💡 **Dica:** se você personalizou a lista de sites, edite
> `engine\sites-bloqueados.txt` **antes** de gerar o `.exe`
> (veja [Para desenvolvedores](#para-desenvolvedores)). Assim todos os PCs já
> recebem a sua lista ao instalar.

Depois de instalado, o computador também ganha um atalho **"CongelaPC"** na área
de trabalho do administrador, que abre um painel equivalente sem precisar do pendrive.

---

## Atualizar o CongelaPC

Baixe o `CongelaPC.exe` mais novo na [última versão](https://github.com/RenanTrevelim/congela-pc/releases/latest)
e abra num PC que já tem o CongelaPC. Se a versão dele
for mais nova, aparece uma **faixa amarela**:

<p align="center"><img src="docs/img/6-atualizar-motor.png" width="720" alt="Faixa amarela oferecendo Atualizar motor"></p>

Clique em **Atualizar motor**. A lista de sites, as configurações e o estado
(congelado ou não) são mantidos.

---

## Desinstalar

Aba **Configurações** → **Desinstalar** (pede confirmação duas vezes) → reinicie.

Todas as proteções são removidas. Ficam no PC, para você apagar se quiser, a conta
**Aluno** (Configurações do Windows → Contas) e a pasta **C:\CongelaPC**. A
Microsoft Store pode ser reinstalada com o comando `wsreset -i`.

---

## Problemas comuns

<details>
<summary><b><a name="o-windows-protegeu-o-computador"></a>"O Windows protegeu o computador" ao abrir o CongelaPC.exe</b></summary>

O programa ainda não tem assinatura digital, então o Windows não o "conhece".
Clique em **Mais informações** → **Executar assim mesmo**. Se o antivírus
reclamar, confira se o arquivo é o original comparando o código SHA-256 com o
arquivo `CongelaPC.exe.sha256` que acompanha a versão:

```powershell
Get-FileHash .\CongelaPC.exe -Algorithm SHA256
```
</details>

<details>
<summary><b>O aluno não consegue entrar: "a conta está desativada"</b></summary>

É a trava funcionando: depois que alguém usa a conta Aluno, ela só abre de novo
depois de **reiniciar** (a reinicialização é que restaura a conta). Reinicie o PC.
</details>

<details>
<summary><b>A conta Aluno pede para criar uma senha</b></summary>

Abra o CongelaPC e clique em **Instalar / reparar** (ou em **Atualizar motor**, se
a faixa amarela aparecer). A conta volta a ficar sem senha, com "a senha nunca
expira" e "o usuário não pode alterar a senha".
</details>

<details>
<summary><b>O aluno não acha o Word ou o Excel</b></summary>

- O Office precisa ter sido instalado **para todos os usuários**.
- Clique em **Congelar** (ou **Instalar / reparar**): o CongelaPC recria os
  atalhos do Office que estiverem faltando no Menu Iniciar.
- A busca do Iniciar mostra só o **"WordPad"** ao digitar "word"? Era um erro
  das versões até a 1.0.1. Clique em **Atualizar motor** e depois em
  **Congelar**. Se ainda não aparecer, saia e entre de novo na conta.
- Ao **Congelar**, também cria atalhos do **Word, Excel e PowerPoint** na
  área de trabalho do aluno (se ainda não tiver). Se você apagar algum de
  propósito, ele volta no próximo Congelar.
- O app **"Microsoft 365 (Office)"** não é o Office: é um atalho para a versão
  online, que pede para entrar numa conta. Para removê-lo, marque a última opção
  das Configurações e clique em **Instalar / reparar**.
</details>

<details>
<summary><b>Um programa não abre na conta Aluno</b></summary>

Ele provavelmente foi instalado só para o administrador (fica dentro de
`C:\Users\...`). Desinstale e instale de novo escolhendo **para todos os
usuários** (pasta `C:\Program Files`).
</details>

<details>
<summary><b>Ao congelar: "O Aluno ainda está logado"</b></summary>

A conta Aluno ainda está aberta em segundo plano. Reinicie o PC, entre direto com
o administrador e clique em **Congelar**.
</details>

<details>
<summary><b>A internet parou de funcionar depois de instalar</b></summary>

A rede da escola provavelmente exige um DNS próprio. Em **Configurações**,
desmarque **Filtro de DNS familiar** e clique em **Salvar e aplicar**.
</details>

<details>
<summary><b>A tela mostra "MOTOR DESATUALIZADO" ou "ERRO AO LER O STATUS"</b></summary>

"Motor desatualizado": clique em **Atualizar motor** na faixa amarela. Para outro
erro, a mensagem completa aparece no **Registro de atividades**. Tire um print
dela para quem dá suporte.
</details>

---

## Limitações

- O congelamento protege **só a conta Aluno** (`C:\Users\Aluno`). Não é uma
  cópia do disco inteiro: arquivos em outras pastas graváveis
  (`C:\Users\Public`, outros discos, pendrive) não são apagados.
- A restauração acontece **ao ligar ou reiniciar**. Se o PC não reiniciar entre
  uma turma e outra, a próxima turma vê o que a anterior deixou (o desligamento
  automático ajuda nisso).
- A lista de sites vale para Chrome, Edge, Brave e Firefox. Outro navegador
  instalado pelo administrador não recebe a lista (o filtro de DNS continua valendo).
- O bloqueio de programas é uma barreira forte para alunos, mas não é à prova de
  um ataque técnico dedicado.
- Cada PC é configurado individualmente (não há controle central).
- Atualizações do Windows continuam sendo instaladas normalmente.

---

## Alternativa sem o aplicativo

O motor tem tela própria, mais simples. Com a pasta `engine/` no PC:

- Clique com o botão direito em `CongelaPC.bat` → **Executar como administrador** (painel), ou
- rode `CongelaPC.bat menu` para o menu em texto.

---

## Para desenvolvedores

<details>
<summary>Estrutura, build e regras do motor</summary>

### Estrutura

```
engine/    motor PowerShell: CongelaPC.ps1, sites-bloqueados.txt, CongelaPC.bat
app/       aplicativo Python (CustomTkinter): main.py, interface.py, motor.py, versao.py
assets/    ícone (congelapc.ico / .png) e o script que o gera
docs/img/  prints usados neste README
build.ps1  gera dist\CongelaPC.exe
```

### Como as peças se encaixam

- O **motor** (`CongelaPC.ps1`) faz todo o trabalho e fica em `C:\CongelaPC`.
  O que roda no boot (script de inicialização da GPO, tarefa de reserva, tarefa
  "AoEntrar", desligamento) chama sempre
  `powershell.exe -File C:\CongelaPC\CongelaPC.ps1`, **nunca o `.exe`**.
- O **aplicativo** leva o motor embutido. Ao instalar, extrai o motor para uma
  pasta temporária e roda `-Acao Instalar`; o motor se copia para `C:\CongelaPC`.
  Depois disso, o app sempre usa o motor de `C:\CongelaPC`.
- Ações usadas pelo app: `StatusJson`, `AplicarConfig`, `AplicarSites`,
  `Instalar`, `Congelar`, `Descongelar`, `Restaurar`, `Desinstalar`. Ações não
  interativas saem com código 0 (sucesso) ou 1 (erro, mensagem no stderr).

### Gerar o .exe

```powershell
powershell -ExecutionPolicy Bypass -File .\build.ps1
```

Cria o `.venv` na primeira vez, instala o `requirements.txt`, valida o motor e
gera `dist\CongelaPC.exe` (+ `.sha256`).

Rodar sem gerar o `.exe`:

```powershell
.\.venv\Scripts\python.exe app\main.py
```

### Regras do motor

- `engine\CongelaPC.ps1` deve ficar em **UTF-8 com BOM** (o PowerShell 5.1 lê
  os acentos errado sem ele). O `build.ps1` recusa o arquivo sem BOM ou com BOM duplicado.
- Ao mudar o motor, aumente `$VersaoMotor`: o app usa essa versão para oferecer
  "Atualizar motor" nos PCs já instalados.

### Publicar uma versão

Atualize `VERSAO_APP` em `app/versao.py` e o `CHANGELOG.md`, faça commit e crie a
tag (`git tag v1.0.3; git push origin v1.0.3`). O GitHub Actions valida o motor
(parser + PSScriptAnalyzer), gera o `.exe` e publica na Release.

</details>

---

## Licença

Todos os direitos reservados. Veja [LICENSE](LICENSE).
