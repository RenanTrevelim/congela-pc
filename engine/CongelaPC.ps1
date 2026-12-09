<#
===============================================================================
 CongelaPC.ps1 - "Deep Freeze caseiro" para laboratório escolar (Windows 10/11)
===============================================================================
 O que ele faz:
   1. CONGELAMENTO: cria a conta "Aluno" (usuário padrão) e, toda vez que o PC
      liga, volta a conta do Aluno para o estado que você salvou (área de
      trabalho, atalhos, papel de parede...). Tudo o que o aluno fez some.
   2. SÓ PROGRAMAS LIBERADOS: o aluno só consegue abrir programas instalados em
      C:\Windows e C:\Program Files (Office, programas de computação etc.).
      Jogo baixado, programa de pendrive, coisa em Downloads/AppData: não abre.
      Também remove a Microsoft Store e os jogos que vêm com o Windows.
   3. INTERNET LIVRE PARA PESQUISA, MAS SEMPRE SEM JOGOS E SEM CONTEÚDO ADULTO:
      - filtro de DNS familiar (CleanBrowsing) bloqueia pornografia, proxies e
        VPNs em qualquer navegador ou programa;
      - Google, Bing e YouTube com Pesquisa Segura forçada;
      - sites de jogos e de downloads de jogos da lista "sites-bloqueados.txt"
        ficam bloqueados no Chrome, Edge, Brave e Firefox.
      Esse bloqueio fica ativo SEMPRE, mesmo com o PC descongelado.
   4. HORA TRAVADA: fuso de Brasília, sincronização automática com o relógio
      oficial (ntp.br), e aluno não consegue mudar hora nem fuso.
   5. DESLIGAMENTO AUTOMÁTICO todo dia no horário configurado (padrão 14:30).

 DESCONGELAR (manutenção): para de restaurar o Aluno, para você ajustar a
 área de trabalho dele. Depois, rode CONGELAR de novo.

 Sua conta de administrador nunca é bloqueada para instalar programas (use
 "Executar como administrador"). Instale os programas SEMPRE "para todos os
 usuários" (em C:\Program Files), senão o aluno não consegue abrir.

 Como usar: clique com o botão direito em "CongelaPC.bat" ->
            "Executar como administrador". Abre o PAINEL (tela).
            Depois de instalado, use o atalho "CongelaPC" na área de trabalho
            do administrador. Menu em texto: CongelaPC.bat menu
===============================================================================
#>
param(
    [ValidateSet('Painel', 'Menu', 'Instalar', 'Congelar', 'Descongelar', 'Restaurar', 'AoEntrar', 'Sites', 'Status', 'Desinstalar',
                 'StatusJson', 'AplicarConfig', 'AplicarSites')]
    [string]$Acao = 'Painel',
    [string]$Usuario = 'Aluno'
)

# Versão do motor. O aplicativo CongelaPC.exe compara esta versão com a do
# motor instalado em C:\CongelaPC para oferecer "Atualizar motor".
$VersaoMotor = '1.0.3'

# =========================== CONFIGURAÇÃO (pode mudar) ========================
$DesligamentoAtivo    = $true          # $true = desliga todo dia no horário abaixo
$HoraDesligar         = '14:30'        # horário do desligamento automático (horário de Brasília)
$AvisoMinutos         = 2              # minutos de aviso antes de desligar
$BloquearTerminal     = $true          # $true = aluno não abre Prompt de Comando/PowerShell
                                       # (mude para $false se as aulas de programação usarem terminal)
$RemoverLojaEJogos    = $true          # remove Microsoft Store, Xbox, Paciência, Candy Crush...
$LiberarPastaProjetos = $false         # $true = cria C:\Projetos onde o aluno PODE rodar .exe
                                       # (útil se compilam programas em C/Pascal). É apagada a cada boot.
$PastaProjetos        = 'C:\Projetos'
$FiltroDNS            = $true          # $true = usa o DNS familiar (bloqueia conteúdo adulto)
                                       # ATENÇÃO: se a rede do colégio usa um DNS próprio
                                       # (servidor interno, login de rede), teste antes.
$ServidoresDNS        = @('185.228.168.168', '185.228.169.168', '2a0d:2a00:1::', '2a0d:2a00:2::')  # CleanBrowsing Family
$BloquearSuspensao    = $true          # $true = o PC nunca suspende/hiberna (só apaga a tela)
$MinutosDesligarTela  = 10             # minutos sem uso para apagar a tela (0 = nunca)
# Obs.: depois de instalado, as opções acima ficam salvas em C:\CongelaPC\config.json
#       e podem ser mudadas pela aba "Configurações" do painel.
# ==============================================================================

$ErrorActionPreference = 'Stop'

$Base        = 'C:\CongelaPC'
$Modelo      = Join-Path $Base 'Modelo'
$Flag        = Join-Path $Base 'CONGELADO'
$ArqSites    = Join-Path $Base 'sites-bloqueados.txt'
$LogRest     = Join-Path $Base 'restauracao.log'
$BackupSRP   = Join-Path $Base 'srp-backup.reg'
$TarefaRest  = 'CongelaPC - Restaurar aluno'
$TarefaDesl  = 'CongelaPC - Desligamento automatico'
$TarefaEntrar = 'CongelaPC - Travar aluno ao entrar'
$GPDir       = "$env:SystemRoot\System32\GroupPolicy"
$GPScripts   = "$env:SystemRoot\System32\GroupPolicy\Machine\Scripts\scripts.ini"
$GPBackup    = 'C:\CongelaPC\scripts.ini.backup'
$SaferKey    = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Safer\CodeIdentifiers'   # versões antigas (PC todo)
$SaferRel    = 'Software\Policies\Microsoft\Windows\Safer\CodeIdentifiers'           # versão atual (só o Aluno)
$MarcaSRP    = 'C:\CongelaPC\bloqueio-aluno.ok'
$HiveTemp    = 'HKU\CongelaPC_Aluno'
$ChavesNavegador = @(
    'HKLM:\SOFTWARE\Policies\Google\Chrome',
    'HKLM:\SOFTWARE\Policies\Microsoft\Edge',
    'HKLM:\SOFTWARE\Policies\BraveSoftware\Brave'
)
$ChaveFirefox = 'HKLM:\SOFTWARE\Policies\Mozilla\Firefox'
$SID_ADMINS = 'S-1-5-32-544'
$SID_USERS  = 'S-1-5-32-545'
$SID_SYSTEM = 'S-1-5-18'
$SID_LOCALSERVICE = 'S-1-5-19'
$SID_AUTH   = 'S-1-5-11'
$ArqConfig  = Join-Path $Base 'config.json'
$ChaveEnergia = 'HKLM:\SOFTWARE\Policies\Microsoft\Power\PowerSettings'
$ChavesConfig = 'DesligamentoAtivo', 'HoraDesligar', 'AvisoMinutos', 'BloquearTerminal', 'RemoverLojaEJogos',
                'LiberarPastaProjetos', 'FiltroDNS', 'BloquearSuspensao', 'MinutosDesligarTela'

function Import-Config {
    if (-not (Test-Path $ArqConfig)) { return }
    try {
        $c = Get-Content $ArqConfig -Raw -Encoding UTF8 | ConvertFrom-Json
        foreach ($n in $ChavesConfig) {
            if ($null -ne $c.$n) { Set-Variable -Name $n -Value $c.$n -Scope Script }
        }
    } catch { }
}

function Save-Config {
    $o = [ordered]@{}
    foreach ($n in $ChavesConfig) { $o[$n] = (Get-Variable -Name $n -Scope Script).Value }
    New-Object psobject -Property $o | ConvertTo-Json | Set-Content $ArqConfig -Encoding UTF8
}

Import-Config

$SitesPadrao = @'
# =====================================================================
#  SITES BLOQUEADOS (um por linha; linhas com # são ignoradas)
# =====================================================================
#  Todo o resto da internet fica liberado para pesquisa.
#  "poki.com" bloqueia o site E todos os subdomínios (www.poki.com...).
#  Dá para bloquear só um caminho: "xbox.com/play"
#  Conteúdo adulto já é bloqueado pelo filtro de DNS; os sites adultos
#  abaixo são só uma segunda camada de proteção.
#  Depois de editar, use a opção "Editar sites bloqueados" do menu.
# =====================================================================

# ---------- Jogos online ----------
poki.com
poki.com.br
crazygames.com
crazygames.com.br
friv.com
jogos360.com.br
clickjogos.com.br
ojogos.com.br
jogos.uol.com.br
miniclip.com
y8.com
kizi.com
agame.com
armorgames.com
kongregate.com
addictinggames.com
coolmathgames.com
silvergames.com
gamepix.com
gamedistribution.com
1001jogos.com.br
slither.io
agar.io
krunker.io
shellshock.io
diep.io
paper-io.com
roblox.com
minecraft.net
# Se os alunos acharem "unblocked games" no Google Sites, descomente:
# sites.google.com

# ---------- Jogos na nuvem ----------
now.gg
geforcenow.com
boosteroid.com
xbox.com/play

# ---------- Lojas e launchers de jogos ----------
steampowered.com
steamcommunity.com
epicgames.com
gog.com
itch.io
gamejolt.com
riotgames.com
leagueoflegends.com
battle.net
ea.com
ubisoft.com

# ---------- Downloads de jogos / pirataria ----------
softonic.com
softonic.com.br
uptodown.com
baixaki.com.br
malavida.com
apkpure.com
fitgirl-repacks.site
steamunlocked.net
oceanofgames.com
igg-games.com
dodi-repacks.site
skidrowreloaded.com
thepiratebay.org
1337x.to

# ---------- Conteúdo adulto (2ª camada; o DNS já bloqueia) ----------
pornhub.com
xvideos.com
xnxx.com
xhamster.com
redtube.com
youporn.com
onlyfans.com
chaturbate.com
stripchat.com
'@

# ---------------------------- Precisa ser admin ------------------------------
$ehAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
    [Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $ehAdmin) {
    if ($Acao -eq 'Painel') {
        Add-Type -AssemblyName System.Windows.Forms
        [System.Windows.Forms.MessageBox]::Show('Abra o CongelaPC como administrador (botão direito -> Executar como administrador).', 'CongelaPC') | Out-Null
    }
    Write-Host 'Execute como administrador (botão direito -> Executar como administrador).' -ForegroundColor Red
    if ($Acao -eq 'Menu') { Read-Host 'Enter para sair' | Out-Null }
    exit 1
}

# ---------------------------- Funções auxiliares -----------------------------
$script:CaixaLog = $null
function Escrever($texto, $cor = 'Gray') {
    if ($script:CaixaLog) {
        $t = ([string]$texto).Replace("`r`n", "`n").Replace("`n", "`r`n")
        $script:CaixaLog.AppendText("$t`r`n")
        [System.Windows.Forms.Application]::DoEvents()
    } else {
        Write-Host $texto -ForegroundColor $cor
    }
}

function Get-AlunoSid {
    $u = Get-LocalUser -Name $Usuario -ErrorAction SilentlyContinue
    if ($u) { $u.SID.Value } else { $null }
}

function Get-AlunoPerfil {
    $sid = Get-AlunoSid
    if (-not $sid) { return $null }
    $k = "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\ProfileList\$sid"
    if (Test-Path $k) { (Get-ItemProperty $k).ProfileImagePath } else { $null }
}

function Test-AlunoLogado {
    $sid = Get-AlunoSid
    if (-not $sid) { return $false }
    Test-Path "Registry::HKEY_USERS\$sid"
}

function Test-Congelado { Test-Path $Flag }

function Get-DetalheErro($erro) {
    $inv = $erro.InvocationInfo
    $txt = "ERRO: $($erro.Exception.Message)"
    if ($inv -and $inv.ScriptLineNumber) {
        $txt += "`n   (linha $($inv.ScriptLineNumber): $(([string]$inv.Line).Trim()))"
    }
    return $txt
}

# Espelha uma pasta na outra. /COPY:DAT = sem copiar permissões (os arquivos
# herdam as permissões do destino). /XJ = ignora "junctions" do perfil.
# Retorna a lista de arquivos que não puderam ser copiados (se houver).
function Invoke-Espelho([string]$origem, [string]$destino, [string]$arquivoLog, [string[]]$excluirPastas = @()) {
    $logUsado = if ($arquivoLog) { $arquivoLog } else { Join-Path $Base 'ultima-copia.log' }
    $parametros = @($origem, $destino, '/MIR', '/COPY:DAT', '/DCOPY:DAT', '/B', '/XJ',
                    '/R:2', '/W:2', '/NP', '/NDL', "/LOG:$logUsado")
    # WindowsApps guarda "atalhos de execução" do Windows que não podem ser copiados: nunca mexe nela
    $parametros += '/XD'; $parametros += 'WindowsApps'
    if ($excluirPastas.Count -gt 0) { $parametros += $excluirPastas }
    & robocopy.exe @parametros | Out-Null
    $codigo = $LASTEXITCODE
    if ($codigo -ge 16) { throw "robocopy falhou (código $codigo). Detalhes em $logUsado" }
    if ($codigo -ge 8) {
        return @(Select-String -Path $logUsado -Pattern '0x0000' -ErrorAction SilentlyContinue |
                 ForEach-Object { $_.Line.Trim() })
    }
    return @()
}

# Pastas de cache/temporárias que não entram na "foto" (e são limpas a cada boot)
function Get-PastasCache([string]$perfil) {
    @("$perfil\AppData\Local\Temp",
      "$perfil\AppData\Local\Microsoft\Windows\INetCache",
      "$perfil\AppData\Local\Microsoft\Windows\WebCache",
      "$perfil\AppData\Local\Microsoft\Windows\Explorer",
      "$perfil\AppData\Local\CrashDumps",
      "$perfil\AppData\Local\Google\Chrome\User Data\Default\Cache",
      "$perfil\AppData\Local\Google\Chrome\User Data\Default\Code Cache",
      "$perfil\AppData\Local\Microsoft\Edge\User Data\Default\Cache",
      "$perfil\AppData\Local\Microsoft\Edge\User Data\Default\Code Cache")
}

# ======================= 1. BLOQUEIO DE PROGRAMAS =============================
# O bloqueio é gravado SÓ no registro da conta Aluno (HKCU dele). Administradores
# e qualquer outra conta do PC não são afetados.

# Executa $acao com $script:RaizAluno apontando para o registro do Aluno.
# Se o Aluno não estiver logado, abre o arquivo NTUSER.DAT dele temporariamente.
function Invoke-NoRegistroAluno([scriptblock]$acao) {
    $sid = Get-AlunoSid
    $perfil = Get-AlunoPerfil
    if (-not $sid -or -not $perfil) { return $false }
    $carregado = $false
    if (Test-Path "Registry::HKEY_USERS\$sid") {
        $script:RaizAluno = "Registry::HKEY_USERS\$sid"
    } else {
        $hive = Join-Path $perfil 'NTUSER.DAT'
        if (-not (Test-Path $hive)) { return $false }
        & reg.exe load $HiveTemp $hive | Out-Null
        if ($LASTEXITCODE -ne 0) { throw "Não foi possível abrir o registro da conta $Usuario." }
        $carregado = $true
        $script:RaizAluno = "Registry::HKEY_USERS\CongelaPC_Aluno"
    }
    $script:SidAluno = $sid
    try {
        & $acao | Out-Null
    } finally {
        $script:RaizAluno = $null
        if ($carregado) {
            for ($i = 0; $i -lt 10; $i++) {
                [gc]::Collect(); [gc]::WaitForPendingFinalizers()
                & reg.exe unload $HiveTemp | Out-Null
                if ($LASTEXITCODE -eq 0) { break }
                Start-Sleep -Seconds 1
            }
        }
    }
    return $true
}

function Add-RegraSRP([string]$chave, [int]$nivel, [string]$caminho) {
    # nivel 262144 = permitido | 0 = bloqueado. Regra mais específica vence.
    $k = "$chave\$nivel\Paths\{$([guid]::NewGuid())}"
    New-Item $k -Force | Out-Null
    New-ItemProperty $k -Name ItemData    -PropertyType ExpandString -Value $caminho    | Out-Null
    New-ItemProperty $k -Name SaferFlags  -PropertyType DWord        -Value 0           | Out-Null
    New-ItemProperty $k -Name Description -PropertyType String       -Value 'CongelaPC' | Out-Null
}

function Write-RegrasSRP([string]$raiz) {
    $chave = "$raiz\$SaferRel"
    Remove-Item $chave -Recurse -Force -ErrorAction SilentlyContinue
    New-Item $chave -Force | Out-Null

    # Sem LNK e URL na lista, senão os atalhos da área de trabalho param de funcionar
    $tipos = 'ADE','ADP','BAS','BAT','CHM','CMD','COM','CPL','CRT','EXE','HLP','HTA','INF','INS',
             'ISP','JS','JSE','MDB','MDE','MSC','MSI','MSP','MST','PCD','PIF','REG','SCR','SHS',
             'VB','VBE','VBS','WSC','WSF','WSH'
    New-ItemProperty $chave -Name DefaultLevel        -PropertyType DWord       -Value 0 | Out-Null  # tudo bloqueado por padrão
    New-ItemProperty $chave -Name TransparentEnabled  -PropertyType DWord       -Value 1 | Out-Null  # não checa DLLs
    New-ItemProperty $chave -Name AuthenticodeEnabled -PropertyType DWord       -Value 0 | Out-Null
    New-ItemProperty $chave -Name ExecutableTypes     -PropertyType MultiString -Value $tipos | Out-Null

    # Pastas permitidas, gravadas por extenso (se usasse %ProgramFiles%, o aluno
    # poderia criar uma variável com esse nome e burlar o bloqueio).
    $permitidos = @($env:SystemRoot, $env:ProgramW6432, $env:ProgramFiles, ${env:ProgramFiles(x86)}) |
                  Where-Object { $_ } | Select-Object -Unique
    foreach ($p in $permitidos) { Add-RegraSRP $chave 262144 $p }
    if ($LiberarPastaProjetos) { Add-RegraSRP $chave 262144 $PastaProjetos }

    $w = $env:SystemRoot
    # Subpastas do Windows onde usuário comum consegue gravar
    $bloqueados = @("$w\Temp", "$w\Tasks", "$w\tracing", "$w\System32\Tasks", "$w\SysWOW64\Tasks",
                    "$w\System32\spool\drivers\color", "$w\System32\spool\PRINTERS",
                    "$w\Registration\CRMLog", "$w\System32\Microsoft\Crypto\RSA\MachineKeys",
                    "$w\SysWOW64\Microsoft\Crypto\RSA\MachineKeys")
    # Ferramentas que o aluno não precisa (editor de registro, scripts, cancelar desligamento...)
    $bloqueados += @("$w\regedit.exe", "$w\System32\reg.exe", "$w\SysWOW64\reg.exe",
                     "$w\System32\mshta.exe", "$w\SysWOW64\mshta.exe",
                     "$w\System32\wscript.exe", "$w\SysWOW64\wscript.exe",
                     "$w\System32\cscript.exe", "$w\SysWOW64\cscript.exe",
                     "$w\System32\shutdown.exe", "$w\SysWOW64\shutdown.exe",
                     "$w\System32\mmc.exe", "$w\SysWOW64\mmc.exe")
    if ($BloquearTerminal) {
        $bloqueados += @("$w\System32\cmd.exe", "$w\SysWOW64\cmd.exe",
                         "$w\System32\WindowsPowerShell", "$w\SysWOW64\WindowsPowerShell",
                         "$env:ProgramW6432\PowerShell")
    }
    foreach ($p in $bloqueados) { if (Test-Path $p) { Add-RegraSRP $chave 0 $p } }

    # O aluno só pode LER essas regras, não apagar
    try {
        $kSafer = "$raiz\Software\Policies\Microsoft\Windows\Safer"
        $acl = New-Object System.Security.AccessControl.RegistrySecurity
        $acl.SetAccessRuleProtection($true, $false)
        $heranca = [System.Security.AccessControl.InheritanceFlags]::ContainerInherit
        $prop = [System.Security.AccessControl.PropagationFlags]::None
        foreach ($par in @(@($SID_SYSTEM, 'FullControl'), @($SID_ADMINS, 'FullControl'), @($script:SidAluno, 'ReadKey'))) {
            $id = New-Object System.Security.Principal.SecurityIdentifier($par[0])
            $regra = New-Object System.Security.AccessControl.RegistryAccessRule($id, $par[1], $heranca, $prop, 'Allow')
            $acl.AddAccessRule($regra)
        }
        Set-Acl -Path $kSafer -AclObject $acl
    } catch { }
}

# Versões antigas do CongelaPC gravavam o bloqueio para o PC inteiro: remove
function Remove-BloqueioProgramasMaquina {
    if (Test-Path $SaferKey) {
        $nossa = Get-ChildItem $SaferKey -Recurse -ErrorAction SilentlyContinue |
                 Where-Object { (Get-ItemProperty $_.PSPath -ErrorAction SilentlyContinue).Description -eq 'CongelaPC' }
        if ($nossa) { Remove-Item $SaferKey -Recurse -Force -ErrorAction SilentlyContinue }
    }
    if (Test-Path $BackupSRP) {
        & reg.exe import $BackupSRP | Out-Null
        Remove-Item $BackupSRP -Force
    }
}

# Aplica o bloqueio na conta Aluno. Retorna $true se aplicou.
function Set-BloqueioProgramas {
    Remove-BloqueioProgramasMaquina
    $ok = Invoke-NoRegistroAluno { Write-RegrasSRP $script:RaizAluno }
    if ($ok) { Set-Content $MarcaSRP (Get-Date -Format 'dd/MM/yyyy HH:mm') }
    return $ok
}

function Remove-BloqueioProgramas {
    Remove-BloqueioProgramasMaquina
    try { Invoke-NoRegistroAluno { Remove-Item "$script:RaizAluno\$SaferRel" -Recurse -Force -ErrorAction SilentlyContinue } | Out-Null } catch { }
    Remove-Item $MarcaSRP -Force -ErrorAction SilentlyContinue
}

function Remove-LojaEJogos {
    $alvos = 'Microsoft.WindowsStore', 'Microsoft.DesktopAppInstaller', 'Microsoft.StorePurchaseApp',
             'Microsoft.MicrosoftSolitaireCollection', 'Microsoft.XboxApp', 'Microsoft.GamingApp',
             'Microsoft.XboxGamingOverlay', 'Microsoft.XboxGameOverlay', 'Microsoft.Xbox.TCUI',
             'Microsoft.XboxSpeechToTextOverlay', 'Microsoft.MicrosoftOfficeHub', '*CandyCrush*', '*BubbleWitch*', '*MarchofEmpires*',
             '*Disney*', '*HiddenCity*', '*Roblox*', '*Minecraft*'
    $provisionados = @()
    try { $provisionados = @(Get-AppxProvisionedPackage -Online -ErrorAction Stop) } catch { }
    foreach ($a in $alvos) {
        Get-AppxPackage -AllUsers -Name $a -ErrorAction SilentlyContinue | ForEach-Object {
            $pacote = $_
            try { Remove-AppxPackage -Package $pacote.PackageFullName -AllUsers -ErrorAction Stop; Escrever "     removido: $($pacote.Name)" }
            catch { Escrever "     não foi possível remover: $($pacote.Name)" DarkYellow }
        }
        $provisionados | Where-Object { $_.DisplayName -like $a } | ForEach-Object {
            $prov = $_
            # Alguns pacotes são protegidos pelo Windows e não podem ser removidos: ignora
            try { Remove-AppxProvisionedPackage -Online -PackageName $prov.PackageName -ErrorAction Stop | Out-Null } catch { }
        }
    }
}

# ======================= 2. BLOQUEIO DE SITES =================================
function Get-SitesBloqueados {
    if (-not (Test-Path $ArqSites)) { Set-Content $ArqSites $SitesPadrao -Encoding UTF8 }
    Get-Content $ArqSites -Encoding UTF8 | ForEach-Object {
        $s = $_.Trim()
        if ($s -and -not $s.StartsWith('#')) {
            $s = $s -replace '^[a-zA-Z]+://', '' -replace '/+$', ''
            $s.ToLower()
        }
    } | Where-Object { $_ } | Select-Object -Unique
}

function Set-ListaPolitica([string]$chave, [string[]]$itens) {
    Remove-Item $chave -Recurse -Force -ErrorAction SilentlyContinue
    New-Item $chave -Force | Out-Null
    $i = 1
    foreach ($x in $itens) {
        New-ItemProperty $chave -Name "$i" -PropertyType String -Value $x | Out-Null
        $i++
    }
}

function Set-BloqueioSites {
    $sites = @(Get-SitesBloqueados)

    # Chrome / Edge / Brave
    foreach ($k in $ChavesNavegador) {
        New-Item $k -Force | Out-Null
        Remove-Item "$k\URLAllowlist" -Recurse -Force -ErrorAction SilentlyContinue
        Set-ListaPolitica "$k\URLBlocklist" $sites
        New-ItemProperty $k -Name DnsOverHttpsMode      -PropertyType String -Value 'off' -Force | Out-Null  # obriga a usar o DNS filtrado
        New-ItemProperty $k -Name ForceGoogleSafeSearch -PropertyType DWord  -Value 1     -Force | Out-Null  # Pesquisa Segura no Google
        New-ItemProperty $k -Name ForceYouTubeRestrict  -PropertyType DWord  -Value 1     -Force | Out-Null  # YouTube modo restrito (moderado)
        New-ItemProperty $k -Name DeveloperToolsAvailability -PropertyType DWord -Value 2 -Force | Out-Null
    }
    New-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Edge' -Name ForceBingSafeSearch -PropertyType DWord -Value 2 -Force | Out-Null

    # Firefox
    $padroes = @()
    foreach ($s in $sites) {
        $host_ = ($s -split '/', 2)[0]
        $resto = if ($s.Contains('/')) { '/' + ($s -split '/', 2)[1] + '*' } else { '/*' }
        $padroes += "*://$host_$resto"
        $padroes += "*://*.$host_$resto"
    }
    New-Item $ChaveFirefox -Force | Out-Null
    Remove-Item "$ChaveFirefox\WebsiteFilter" -Recurse -Force -ErrorAction SilentlyContinue
    Set-ListaPolitica "$ChaveFirefox\WebsiteFilter\Block" $padroes
    New-Item "$ChaveFirefox\DNSOverHTTPS" -Force | Out-Null
    New-ItemProperty "$ChaveFirefox\DNSOverHTTPS" -Name Enabled -PropertyType DWord -Value 0 -Force | Out-Null
    New-ItemProperty "$ChaveFirefox\DNSOverHTTPS" -Name Locked  -PropertyType DWord -Value 1 -Force | Out-Null
    New-ItemProperty $ChaveFirefox -Name DisableDeveloperTools -PropertyType DWord -Value 1 -Force | Out-Null

    return $sites.Count
}

function Remove-BloqueioSites {
    foreach ($k in $ChavesNavegador) {
        Remove-Item "$k\URLBlocklist", "$k\URLAllowlist" -Recurse -Force -ErrorAction SilentlyContinue
        foreach ($v in 'DnsOverHttpsMode', 'ForceGoogleSafeSearch', 'ForceYouTubeRestrict', 'DeveloperToolsAvailability', 'ForceBingSafeSearch') {
            Remove-ItemProperty $k -Name $v -ErrorAction SilentlyContinue
        }
    }
    Remove-Item "$ChaveFirefox\WebsiteFilter", "$ChaveFirefox\DNSOverHTTPS" -Recurse -Force -ErrorAction SilentlyContinue
    Remove-ItemProperty $ChaveFirefox -Name DisableDeveloperTools -ErrorAction SilentlyContinue
}

# Filtro de DNS familiar em todas as placas de rede (cabo e Wi-Fi)
function Set-FiltroDNS {
    if (-not $FiltroDNS) { return }
    Get-NetAdapter -Physical -ErrorAction SilentlyContinue | ForEach-Object {
        Set-DnsClientServerAddress -InterfaceIndex $_.ifIndex -ServerAddresses $ServidoresDNS -ErrorAction SilentlyContinue
    }
    Clear-DnsClientCache -ErrorAction SilentlyContinue
}

function Remove-FiltroDNS {
    Get-NetAdapter -Physical -ErrorAction SilentlyContinue | ForEach-Object {
        Set-DnsClientServerAddress -InterfaceIndex $_.ifIndex -ResetServerAddresses -ErrorAction SilentlyContinue
    }
    Clear-DnsClientCache -ErrorAction SilentlyContinue
}

function Set-ProtecaoInternet {
    $n = Set-BloqueioSites
    Set-FiltroDNS
    return $n
}

# ======================= 3. HORA DE BRASÍLIA ==================================
function Set-PrivilegioHora([bool]$soAdmin) {
    # Quem pode mudar a hora do sistema e o fuso horário
    $quem = "*$SID_ADMINS,*$SID_LOCALSERVICE"
    $fuso = if ($soAdmin) { $quem } else { "$quem,*$SID_USERS" }
    $inf = Join-Path $env:TEMP 'congelapc-sec.inf'
    $sdb = Join-Path $env:TEMP 'congelapc-sec.sdb'
    Remove-Item $sdb -Force -ErrorAction SilentlyContinue
    $conteudo = "[Unicode]`r`nUnicode=yes`r`n[Version]`r`nsignature=`"`$CHICAGO`$`"`r`nRevision=1`r`n" +
                "[Privilege Rights]`r`nSeSystemtimePrivilege = $quem`r`nSeTimeZonePrivilege = $fuso`r`n"
    Set-Content $inf $conteudo -Encoding Unicode
    & secedit.exe /configure /db $sdb /cfg $inf /areas USER_RIGHTS /quiet | Out-Null
    Remove-Item $inf, $sdb -Force -ErrorAction SilentlyContinue
}

function Sync-Hora {
    Start-Service w32time -ErrorAction SilentlyContinue
    & w32tm.exe /resync /force | Out-Null
}

function Set-HoraBrasilia {
    Set-TimeZone -Id 'E. South America Standard Time'   # Brasília (UTC-3)
    # Desliga o "ajustar fuso automaticamente"
    Set-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Services\tzautoupdate' -Name Start -Value 4 -ErrorAction SilentlyContinue
    # Sincroniza com o relógio oficial do Brasil (NTP.br)
    Set-Service w32time -StartupType Automatic
    Start-Service w32time -ErrorAction SilentlyContinue
    & w32tm.exe /config '/manualpeerlist:a.st1.ntp.br,0x8 b.st1.ntp.br,0x8 c.st1.ntp.br,0x8 time.windows.com,0x8' `
        /syncfromflags:manual /update | Out-Null
    Sync-Hora
    Set-PrivilegioHora $true
}

# ======================= 4. DESLIGAMENTO AUTOMÁTICO ===========================
function Set-DesligamentoAutomatico {
    if (-not $DesligamentoAtivo) {
        Unregister-ScheduledTask -TaskName $TarefaDesl -Confirm:$false -ErrorAction SilentlyContinue
        return
    }
    $seg = [int]$AvisoMinutos * 60
    $msg = "Horario de encerramento: o computador sera desligado em $AvisoMinutos minuto(s). Salve seus arquivos."
    $acaoT   = New-ScheduledTaskAction -Execute "$env:SystemRoot\System32\shutdown.exe" -Argument "/s /f /t $seg /c `"$msg`""
    $gatilho = New-ScheduledTaskTrigger -Daily -At $HoraDesligar
    $quem    = New-ScheduledTaskPrincipal -UserId 'SYSTEM' -LogonType ServiceAccount -RunLevel Highest
    # -WakeToRun: se o PC estiver suspenso no horário, ele acorda para desligar
    $config  = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -WakeToRun
    Register-ScheduledTask -TaskName $TarefaDesl -Action $acaoT -Trigger $gatilho -Principal $quem `
        -Settings $config -Force | Out-Null
}

# ======================= 4b. ENERGIA ==========================================
function Set-PoliticaEnergia([string]$guid, [int]$valor) {
    $k = "$ChaveEnergia\$guid"
    New-Item $k -Force | Out-Null
    New-ItemProperty $k -Name ACSettingIndex -PropertyType DWord -Value $valor -Force | Out-Null
    New-ItemProperty $k -Name DCSettingIndex -PropertyType DWord -Value $valor -Force | Out-Null
}

function Set-Energia {
    # Permite "temporizadores de ativação" (o PC acorda para o desligamento agendado)
    & powercfg.exe /setacvalueindex SCHEME_CURRENT SUB_SLEEP RTCWAKE 1 | Out-Null
    & powercfg.exe /setdcvalueindex SCHEME_CURRENT SUB_SLEEP RTCWAKE 1 | Out-Null
    Set-PoliticaEnergia 'bd3b718a-0680-4d9d-8ab2-e1d2b4ac806d' 1

    $kExplorer = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Explorer'
    if ($BloquearSuspensao) {
        $segTela = [int]$MinutosDesligarTela * 60
        & powercfg.exe /hibernate off | Out-Null
        & powercfg.exe /change standby-timeout-ac 0 | Out-Null
        & powercfg.exe /change standby-timeout-dc 0 | Out-Null
        & powercfg.exe /change hibernate-timeout-ac 0 | Out-Null
        & powercfg.exe /change hibernate-timeout-dc 0 | Out-Null
        & powercfg.exe /change monitor-timeout-ac ([int]$MinutosDesligarTela) | Out-Null
        & powercfg.exe /change monitor-timeout-dc ([int]$MinutosDesligarTela) | Out-Null
        & powercfg.exe /setacvalueindex SCHEME_CURRENT SUB_BUTTONS PBUTTONACTION 3 | Out-Null
        & powercfg.exe /setdcvalueindex SCHEME_CURRENT SUB_BUTTONS PBUTTONACTION 3 | Out-Null
        # Políticas: o aluno não consegue mudar
        Set-PoliticaEnergia '29f6c1db-86da-48c5-9fdb-f2b67b1f44da' 0          # suspender após: nunca
        Set-PoliticaEnergia '9d7815a6-7ee4-497e-8888-515a05f02364' 0          # hibernar após: nunca
        Set-PoliticaEnergia '3c0bc021-c8a8-4e07-a973-6b14cbcb2b7e' $segTela   # apagar a tela após
        Set-PoliticaEnergia '7648efa3-dd9c-4e3e-b566-50f929386280' 3          # botão liga/desliga = desligar
        New-Item $kExplorer -Force | Out-Null
        New-ItemProperty $kExplorer -Name ShowSleepOption     -PropertyType DWord -Value 0 -Force | Out-Null  # tira "Suspender" do menu
        New-ItemProperty $kExplorer -Name ShowHibernateOption -PropertyType DWord -Value 0 -Force | Out-Null
    } else {
        foreach ($g in '29f6c1db-86da-48c5-9fdb-f2b67b1f44da', '9d7815a6-7ee4-497e-8888-515a05f02364',
                       '3c0bc021-c8a8-4e07-a973-6b14cbcb2b7e', '7648efa3-dd9c-4e3e-b566-50f929386280') {
            Remove-Item "$ChaveEnergia\$g" -Recurse -Force -ErrorAction SilentlyContinue
        }
        Remove-ItemProperty $kExplorer -Name ShowSleepOption, ShowHibernateOption -ErrorAction SilentlyContinue
    }
    & powercfg.exe /setactive SCHEME_CURRENT | Out-Null
}

function Remove-Energia {
    Remove-Item $ChaveEnergia -Recurse -Force -ErrorAction SilentlyContinue
    Remove-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Explorer' -Name ShowSleepOption, ShowHibernateOption -ErrorAction SilentlyContinue
}

function Test-SuspensaoBloqueada { Test-Path "$ChaveEnergia\29f6c1db-86da-48c5-9fdb-f2b67b1f44da" }

function New-AtalhoPainel([string]$scriptPath) {
    try {
        $lnkPath = Join-Path ([Environment]::GetFolderPath('Desktop')) 'CongelaPC.lnk'
        $ws = New-Object -ComObject WScript.Shell
        $lnk = $ws.CreateShortcut($lnkPath)
        $lnk.TargetPath = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
        $lnk.Arguments = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$scriptPath`" -Acao Painel"
        $lnk.IconLocation = "$env:SystemRoot\System32\imageres.dll,73"
        $lnk.Description = 'Painel do CongelaPC'
        $lnk.Save()
        $b = [IO.File]::ReadAllBytes($lnkPath)
        $b[0x15] = $b[0x15] -bor 0x20      # marca "Executar como administrador"
        [IO.File]::WriteAllBytes($lnkPath, $b)
        return $true
    } catch { return $false }
}

# ======================= 5. PASTA DE PROJETOS (opcional) ======================
function Reset-PastaProjetos {
    if (-not $LiberarPastaProjetos) { return }
    if (Test-Path $PastaProjetos) { & cmd.exe /c rd /s /q "`"$PastaProjetos`"" | Out-Null }  # rd não segue junctions
    New-Item $PastaProjetos -ItemType Directory -Force | Out-Null
    & icacls.exe $PastaProjetos /grant "*${SID_USERS}:(OI)(CI)M" | Out-Null
}

# ======================= 6. RESTAURAÇÃO ANTES DO LOGIN ========================
# Script de inicialização da Política de Grupo local: o Windows só mostra a
# tela de login depois que ele termina (igual ao Deep Freeze).
$ExtScripts = '[{42B5FAAE-6536-11D2-AE5A-0000F87571E3}{40B6664F-4972-11D1-A7CA-0000F87571E3}]'

function Update-GptIni([bool]$adicionar) {
    $gpt = Join-Path $GPDir 'gpt.ini'
    $linhas = @()
    if (Test-Path $gpt) { $linhas = @(Get-Content $gpt) }
    if (-not ($linhas | Where-Object { $_ -match '^\[General\]' })) { $linhas = @('[General]') + $linhas }
    $ext = ''
    $versao = 0
    foreach ($l in $linhas) {
        if ($l -match '^gPCMachineExtensionNames=(.*)$') { $ext = $Matches[1] }
        if ($l -match '^Version=(\d+)') { $versao = [int64]$Matches[1] }
    }
    $pares = @([regex]::Matches($ext, '\[[^\]]+\]') | ForEach-Object { $_.Value })
    if ($adicionar) { if ($pares -notcontains $ExtScripts) { $pares += $ExtScripts } }
    else { $pares = @($pares | Where-Object { $_ -ne $ExtScripts }) }
    $novoExt = ($pares | Sort-Object) -join ''
    $novasLinhas = @()
    foreach ($l in $linhas) {
        if ($l -match '^gPCMachineExtensionNames=' -or $l -match '^Version=') { continue }
        $novasLinhas += $l
        if ($l -match '^\[General\]') {
            if ($novoExt) { $novasLinhas += "gPCMachineExtensionNames=$novoExt" }
            $novasLinhas += "Version=$($versao + 1)"
        }
    }
    New-Item $GPDir -ItemType Directory -Force | Out-Null
    Set-Content $gpt $novasLinhas -Encoding Ascii
}

function Set-ScriptInicializacao {
    New-Item (Join-Path $GPDir 'Machine\Scripts\Startup') -ItemType Directory -Force | Out-Null
    if ((Test-Path $GPScripts) -and -not (Select-String -Path $GPScripts -Pattern 'CongelaPC' -Quiet -Encoding Unicode)) {
        Copy-Item $GPScripts $GPBackup -Force
    }
    $ps = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
    $conteudo = "`r`n[Startup]`r`n0CmdLine=$ps`r`n0Parameters=-NoProfile -ExecutionPolicy Bypass -File `"$Base\CongelaPC.ps1`" -Acao Restaurar -Usuario $Usuario`r`n"
    Set-Content $GPScripts $conteudo -Encoding Unicode
    Update-GptIni $true
    # Espera os scripts de inicialização terminarem antes do login (até 10 min)
    $kSys = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System'
    New-ItemProperty $kSys -Name RunStartupScriptSync -PropertyType DWord -Value 1 -Force | Out-Null
    & gpupdate.exe /target:computer /force | Out-Null
}

function Remove-ScriptInicializacao {
    if ((Test-Path $GPScripts) -and (Select-String -Path $GPScripts -Pattern 'CongelaPC' -Quiet -Encoding Unicode)) {
        if (Test-Path $GPBackup) { Copy-Item $GPBackup $GPScripts -Force; Remove-Item $GPBackup -Force }
        else { Remove-Item $GPScripts -Force; Update-GptIni $false }
        & gpupdate.exe /target:computer /force | Out-Null
    }
}

function Test-ScriptInicializacao {
    (Test-Path $GPScripts) -and (Select-String -Path $GPScripts -Pattern 'CongelaPC' -Quiet -Encoding Unicode)
}

# Trava da conta: quando o aluno entra (com o PC congelado), a conta fica
# desativada para o próximo login. Só a restauração reativa a conta.
function AoEntrar {
    if (Test-Congelado) {
        Disable-LocalUser -Name $Usuario -ErrorAction SilentlyContinue
        Add-Content $LogRest "$(Get-Date) - $Usuario entrou; conta travada até a próxima restauração."
    }
}

function Unlock-Aluno { Enable-LocalUser -Name $Usuario -ErrorAction SilentlyContinue }

# Conta do aluno: sem senha, a senha nunca expira e o aluno não pode criar/alterar
# senha. Também tira o "deve alterar a senha no próximo logon" (o New-LocalUser
# -NoPassword deixa a conta assim, e o Windows pede uma senha nova no 1º login).
function Set-ContaAluno {
    try {
        Set-LocalUser -Name $Usuario -Password (New-Object System.Security.SecureString)
    } catch {
        Escrever "[aviso] Não foi possível deixar a conta '$Usuario' sem senha: $($_.Exception.Message)" Yellow
    }
    Set-LocalUser -Name $Usuario -PasswordNeverExpires $true -UserMayChangePassword $false -AccountNeverExpires
    $conta = [ADSI]"WinNT://$env:COMPUTERNAME/$Usuario,user"
    $flags = [int]$conta.Get('UserFlags')
    $conta.Put('UserFlags', ($flags -bor 0x10000 -bor 0x40))   # senha nunca expira + usuário não pode alterar a senha
    $conta.Put('PasswordExpired', 0)                           # sem "alterar a senha no próximo logon"
    $conta.SetInfo()
}

# Office instalado "para todos" às vezes fica sem atalho no Menu Iniciar (ex.:
# Excel). Cria os que faltam em ProgramData, que vale para todas as contas.
function Repair-AtalhosOffice {
    $pastas = @()
    $c2r = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Office\ClickToRun\Configuration' -ErrorAction SilentlyContinue
    if ($c2r -and $c2r.InstallationPath) { $pastas += Join-Path $c2r.InstallationPath 'root\Office16' }
    foreach ($pf in @($env:ProgramW6432, ${env:ProgramFiles(x86)}) | Where-Object { $_ }) {
        $pastas += "$pf\Microsoft Office\root\Office16", "$pf\Microsoft Office\Office16"
    }
    $menu = Join-Path $env:ProgramData 'Microsoft\Windows\Start Menu\Programs'
    $apps = [ordered]@{ Word = 'WINWORD.EXE'; Excel = 'EXCEL.EXE'; PowerPoint = 'POWERPNT.EXE'; Outlook = 'OUTLOOK.EXE'
                        Access = 'MSACCESS.EXE'; Publisher = 'MSPUB.EXE'; OneNote = 'ONENOTE.EXE' }
    $criados = @()
    $ws = New-Object -ComObject WScript.Shell
    $existentes = @(Get-ChildItem $menu -Recurse -Filter '*.lnk' -ErrorAction SilentlyContinue)
    foreach ($nome in $apps.Keys) {
        $exe = $pastas | ForEach-Object { Join-Path $_ $apps[$nome] } | Where-Object { Test-Path $_ } | Select-Object -First 1
        if (-not $exe) { continue }
        # Nome exato ("Word", "Microsoft Word 2016"...) ou atalho que aponta para o .exe.
        # Não usar "Word*": casava com o "Wordpad" dos Acessórios e o Word ficava sem atalho.
        $ja = $existentes | Where-Object {
            $_.BaseName -match "^(Microsoft )?$nome( \d{4})?$" -or
            ($(try { $ws.CreateShortcut($_.FullName).TargetPath } catch { '' }) -eq $exe)
        } | Select-Object -First 1
        if ($ja) { continue }
        $lnk = $ws.CreateShortcut((Join-Path $menu "$nome.lnk"))
        $lnk.TargetPath = $exe
        $lnk.WorkingDirectory = Split-Path $exe
        $lnk.Save()
        $criados += $nome
    }
    return $criados
}

# Atalhos de Word, Excel e PowerPoint na área de trabalho do Aluno. Roda ao
# congelar, antes de salvar o modelo: assim os atalhos voltam a cada restauração.
function Add-AtalhosOfficeAluno([string]$perfil) {
    $pastas = @()
    $c2r = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Office\ClickToRun\Configuration' -ErrorAction SilentlyContinue
    if ($c2r -and $c2r.InstallationPath) { $pastas += Join-Path $c2r.InstallationPath 'root\Office16' }
    foreach ($pf in @($env:ProgramW6432, ${env:ProgramFiles(x86)}) | Where-Object { $_ }) {
        $pastas += "$pf\Microsoft Office\root\Office16", "$pf\Microsoft Office\Office16"
    }
    $area = Join-Path $perfil 'Desktop'
    if (-not (Test-Path $area)) { return @() }
    $ws = New-Object -ComObject WScript.Shell
    $existentes = @(Get-ChildItem $area -Filter '*.lnk' -ErrorAction SilentlyContinue |
                    ForEach-Object { try { $ws.CreateShortcut($_.FullName).TargetPath } catch { } })
    $criados = @()
    $apps = [ordered]@{ Word = 'WINWORD.EXE'; Excel = 'EXCEL.EXE'; PowerPoint = 'POWERPNT.EXE' }
    foreach ($nome in $apps.Keys) {
        $exe = $pastas | ForEach-Object { Join-Path $_ $apps[$nome] } | Where-Object { Test-Path $_ } | Select-Object -First 1
        if (-not $exe) { continue }
        $destino = Join-Path $area "$nome.lnk"
        if ((Test-Path $destino) -or ($existentes -contains $exe)) { continue }
        $lnk = $ws.CreateShortcut($destino)
        $lnk.TargetPath = $exe
        $lnk.WorkingDirectory = Split-Path $exe
        $lnk.Save()
        $criados += $nome
    }
    return $criados
}

function Test-AlunoTravado {
    $u = Get-LocalUser -Name $Usuario -ErrorAction SilentlyContinue
    [bool]($u -and -not $u.Enabled)
}

# ================================ AÇÕES =======================================
function Instalar {
    Escrever "`n== Instalando CongelaPC ==" Cyan

    New-Item $Base -ItemType Directory -Force | Out-Null
    & icacls.exe $Base /inheritance:r /grant:r "*${SID_ADMINS}:(OI)(CI)F" "*${SID_SYSTEM}:(OI)(CI)F" | Out-Null
    $destinoScript = Join-Path $Base 'CongelaPC.ps1'
    if ($PSCommandPath -ne $destinoScript) { Copy-Item $PSCommandPath $destinoScript -Force }
    $sitesAoLado = Join-Path $PSScriptRoot 'sites-bloqueados.txt'
    if ((Test-Path $sitesAoLado) -and ($sitesAoLado -ne $ArqSites)) { Copy-Item $sitesAoLado $ArqSites -Force }
    elseif (-not (Test-Path $ArqSites)) { Set-Content $ArqSites $SitesPadrao -Encoding UTF8 }
    Save-Config
    Escrever "[ok] Pasta $Base criada e protegida"

    if (-not (Get-LocalUser -Name $Usuario -ErrorAction SilentlyContinue)) {
        New-LocalUser -Name $Usuario -NoPassword -AccountNeverExpires -UserMayNotChangePassword `
            -Description 'Conta de aluno (CongelaPC)' | Out-Null
        Add-LocalGroupMember -SID $SID_USERS -Member $Usuario -ErrorAction SilentlyContinue
        Escrever "[ok] Conta '$Usuario' criada (sem senha)"
    } else { Escrever "[ok] Conta '$Usuario' já existe" }
    Remove-LocalGroupMember -SID $SID_ADMINS -Member $Usuario -ErrorAction SilentlyContinue
    Escrever "[ok] '$Usuario' não é administrador"
    try {
        Set-ContaAluno
        Escrever "[ok] '$Usuario' sem senha; a senha nunca expira e o aluno não pode criar senha"
    } catch { Escrever "[aviso] Não deu para ajustar a senha da conta '$Usuario': $($_.Exception.Message)" Yellow }
    try {
        $atalhos = @(Repair-AtalhosOffice)
        if ($atalhos.Count -gt 0) { Escrever "[ok] Atalhos do Office recriados no Menu Iniciar: $($atalhos -join ', ')" }
    } catch { Escrever "[aviso] Não deu para conferir os atalhos do Office: $($_.Exception.Message)" Yellow }

    Set-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power' `
        -Name HiberbootEnabled -Value 0 -Type DWord
    Escrever '[ok] Inicialização Rápida desligada (PC reinicia de verdade)'

    Reset-PastaProjetos
    if (Set-BloqueioProgramas) {
        Escrever "[ok] '$Usuario' só abre programas de C:\Windows e C:\Program Files (outras contas livres)"
    } else {
        Escrever "[ok] Bloqueio de programas será aplicado na conta '$Usuario' quando você CONGELAR"
    }

    & icacls.exe 'C:\' /remove:g "*$SID_AUTH" | Out-Null
    Escrever '[ok] Raiz do C:\ protegida'

    if ($RemoverLojaEJogos) {
        Escrever '[..] Removendo Microsoft Store e jogos (pode demorar)...'
        try {
            Remove-LojaEJogos
            Escrever '[ok] Loja e jogos removidos (os protegidos pelo Windows ficaram)'
        } catch {
            Escrever "[aviso] Não deu para remover tudo da Loja/jogos: $($_.Exception.Message)" Yellow
        }
    }

    $n = Set-ProtecaoInternet
    Escrever "[ok] Internet protegida: $n sites de jogos/adultos bloqueados, Pesquisa Segura forçada"
    if ($FiltroDNS) { Escrever '[ok] Filtro de DNS familiar ativado (bloqueia conteúdo adulto em tudo)' }

    Set-HoraBrasilia
    Escrever '[ok] Fuso de Brasília, hora sincronizada com ntp.br, aluno não altera hora/fuso'

    Set-DesligamentoAutomatico
    if ($DesligamentoAtivo) { Escrever "[ok] Desligamento automático todo dia às $HoraDesligar (acorda o PC se estiver suspenso)" }

    Set-Energia
    if ($BloquearSuspensao) { Escrever "[ok] Suspensão/hibernação bloqueadas (a tela apaga após $MinutosDesligarTela min)" }

    $acaoT   = New-ScheduledTaskAction -Execute 'powershell.exe' `
                   -Argument "-NoProfile -ExecutionPolicy Bypass -File `"$destinoScript`" -Acao Restaurar -Usuario $Usuario"
    $gatilho = New-ScheduledTaskTrigger -AtStartup
    $quem    = New-ScheduledTaskPrincipal -UserId 'SYSTEM' -LogonType ServiceAccount -RunLevel Highest
    $config  = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries `
                   -ExecutionTimeLimit (New-TimeSpan -Minutes 30)
    Register-ScheduledTask -TaskName $TarefaRest -Action $acaoT -Trigger $gatilho -Principal $quem `
        -Settings $config -Force | Out-Null
    Escrever '[ok] Restauração automática a cada inicialização (tarefa de reserva)'

    $acaoE    = New-ScheduledTaskAction -Execute 'powershell.exe' `
                    -Argument "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$destinoScript`" -Acao AoEntrar -Usuario $Usuario"
    $gatilhoE = New-ScheduledTaskTrigger -AtLogOn -User "$env:COMPUTERNAME\$Usuario"
    Register-ScheduledTask -TaskName $TarefaEntrar -Action $acaoE -Trigger $gatilhoE -Principal $quem `
        -Settings (New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries) -Force | Out-Null
    Escrever "[ok] Trava: depois que o '$Usuario' entra, só entra de novo após reiniciar"

    Escrever '[..] Configurando restauração antes da tela de login...'
    Set-ScriptInicializacao
    Escrever '[ok] Restauração roda ANTES da tela de login aparecer'

    if (New-AtalhoPainel $destinoScript) { Escrever '[ok] Atalho "CongelaPC" criado na sua área de trabalho' }

    Escrever "`nPRÓXIMOS PASSOS:" Yellow
    Escrever "  1. Instale o Office e os programas (sempre 'para todos os usuários')."
    Escrever "  2. Reinicie, entre como '$Usuario' e deixe a área de trabalho do jeito que quer."
    Escrever "  3. Saia do '$Usuario' (logoff), entre com o admin e escolha CONGELAR."
}

function Congelar {
    $perfil = Get-AlunoPerfil
    if (-not $perfil) { throw "O '$Usuario' ainda não entrou nenhuma vez neste PC. Entre com ele uma vez antes." }
    if (Test-AlunoLogado) { throw "O '$Usuario' ainda está logado. Faça logoff dele (ou reinicie) e tente de novo." }
    try {   # Office instalado depois do CongelaPC
        $atalhos = @(Repair-AtalhosOffice)
        if ($atalhos.Count -gt 0) { Escrever "[ok] Atalhos do Office recriados no Menu Iniciar: $($atalhos -join ', ')" }
    } catch { Escrever "[aviso] Não deu para conferir os atalhos do Office: $($_.Exception.Message)" Yellow }
    try {
        $naArea = @(Add-AtalhosOfficeAluno $perfil)
        if ($naArea.Count -gt 0) { Escrever "[ok] Atalhos criados na área de trabalho do '$Usuario': $($naArea -join ', ')" }
    } catch { Escrever "[aviso] Não deu para criar os atalhos do Office na área de trabalho: $($_.Exception.Message)" Yellow }
    Set-BloqueioProgramas | Out-Null
    Escrever "[ok] Bloqueio de programas aplicado na conta '$Usuario'"
    Escrever "Salvando o estado atual de $perfil ..." Cyan
    New-Item $Modelo -ItemType Directory -Force | Out-Null
    $falhas = @(Invoke-Espelho $perfil $Modelo $null (Get-PastasCache $perfil))
    if ($falhas.Count -gt 0) {
        Escrever "[aviso] $($falhas.Count) arquivo(s) não puderam ser copiados (provavelmente em uso):" Yellow
        $falhas | Select-Object -First 8 | ForEach-Object { Escrever "   $_" DarkYellow }
        Escrever '   Se isso se repetir depois de reiniciar o PC, mande uma foto desta tela.' Yellow
    }
    New-Item $Flag -ItemType File -Force | Out-Null
    Unlock-Aluno
    Escrever "[ok] CONGELADO. A cada vez que o PC ligar, o '$Usuario' volta a este estado." Green
}

function Descongelar {
    Remove-Item $Flag -Force -ErrorAction SilentlyContinue
    Unlock-Aluno
    Escrever '[ok] DESCONGELADO (modo manutenção):' Yellow
    Escrever "     - as mudanças do '$Usuario' agora ficam salvas"
    Escrever '     - o bloqueio de jogos e conteúdo adulto CONTINUA ativo'
    Escrever "     Quando terminar: logoff do '$Usuario' e rode CONGELAR de novo."
}

function Restaurar {
    # Evita duas restaurações ao mesmo tempo (script de inicialização + tarefa de reserva)
    $trava = New-Object System.Threading.Mutex($false, 'Global\CongelaPCRestaurar')
    try { [void]$trava.WaitOne([TimeSpan]::FromMinutes(15)) } catch [System.Threading.AbandonedMutexException] { }
    try {
        Add-Content $LogRest "$(Get-Date) - Início da restauração."
        try { Set-ProtecaoInternet | Out-Null } catch { Add-Content $LogRest "$(Get-Date) - ERRO na proteção de internet: $($_.Exception.Message)" }
        try { Set-Energia } catch { Add-Content $LogRest "$(Get-Date) - ERRO na energia: $($_.Exception.Message)" }
        if (-not (Test-Congelado) -or -not (Test-Path $Modelo)) { return 'Descongelado: nada a restaurar.' }
        $perfil = Get-AlunoPerfil
        if (-not $perfil) { return 'Aluno sem perfil: nada a restaurar.' }

        for ($i = 0; $i -lt 10 -and (Test-AlunoLogado); $i++) { Start-Sleep -Seconds 3 }
        if (Test-AlunoLogado) { throw "O '$Usuario' está logado. Faça logoff dele antes de restaurar." }

        $falhas = @(Invoke-Espelho $Modelo $perfil $LogRest)
        if ($falhas.Count -gt 0) { Add-Content $LogRest "$(Get-Date) - aviso: $($falhas.Count) arquivo(s) não restaurados." }
        Get-ChildItem $perfil -Filter 'ntuser*' -Force -ErrorAction SilentlyContinue |
            ForEach-Object { & icacls.exe $_.FullName /setowner $Usuario /C /Q | Out-Null }
        try { Set-BloqueioProgramas | Out-Null } catch { Add-Content $LogRest "$(Get-Date) - ERRO no bloqueio de programas: $($_.Exception.Message)" }
        Reset-PastaProjetos
        Add-Content $LogRest "$(Get-Date) - Restauração concluída."
        return 'Restaurado.'
    } finally {
        Unlock-Aluno
        try { $trava.ReleaseMutex() } catch { }
        Sync-Hora
    }
}

function EditarSites {
    Get-SitesBloqueados | Out-Null   # cria o arquivo se não existir
    Escrever "Abrindo a lista no Bloco de Notas. Salve e FECHE o Bloco de Notas para aplicar." Cyan
    Start-Process notepad.exe -ArgumentList "`"$ArqSites`"" -Wait
    $n = Set-BloqueioSites
    Escrever "[ok] Lista aplicada: $n sites bloqueados. Feche e abra o navegador." Green
}

function Get-StatusItens {
    $l = New-Object System.Collections.ArrayList
    function Add-Item($i, $v, $ok) { [void]$l.Add([pscustomobject]@{ Item = $i; Valor = $v; Ok = $ok }) }
    $cong = Test-Congelado
    Add-Item 'Estado' $(if ($cong) { 'CONGELADO' } else { 'DESCONGELADO (manutenção)' }) $cong
    $contaTxt = if (-not (Get-AlunoSid)) { 'NÃO existe' } elseif (Test-AlunoTravado) { 'travada até reiniciar' } else { 'liberada' }
    Add-Item "Conta $Usuario" $contaTxt ([bool](Get-AlunoSid))
    Add-Item 'Aluno logado agora' $(if (Test-AlunoLogado) { 'sim' } else { 'não' }) $null
    Add-Item 'Estado salvo (foto)' $(if (Test-Path $Modelo) { 'sim' } else { 'não' }) (Test-Path $Modelo)
    $prog = Test-Path $MarcaSRP
    Add-Item 'Bloqueio de programas' $(if ($prog) { "ativo (só na conta $Usuario)" } else { 'aplicado ao congelar' }) $(if ($prog) { $true } else { $null })
    $sites = Test-Path "$($ChavesNavegador[0])\URLBlocklist"
    Add-Item 'Sites bloqueados' $(if ($sites) { "ativo ($(@(Get-SitesBloqueados).Count) sites)" } else { 'desligado' }) $sites
    $dns = [bool](Get-DnsClientServerAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue |
                  Where-Object { $_.ServerAddresses -contains $ServidoresDNS[0] })
    Add-Item 'Filtro de DNS (adulto)' $(if ($dns) { 'ativo' } else { 'desligado' }) $(if ($FiltroDNS) { $dns } else { $null })
    $tz = Get-TimeZone
    Add-Item 'Fuso horário' $tz.DisplayName ($tz.Id -eq 'E. South America Standard Time')
    Add-Item 'Hora atual' (Get-Date -Format 'dd/MM/yyyy HH:mm') $null
    $t = [bool](Get-ScheduledTask -TaskName $TarefaDesl -ErrorAction SilentlyContinue)
    Add-Item 'Desligamento automático' $(if ($t) { "todo dia às $HoraDesligar" } else { 'desligado' }) $(if ($DesligamentoAtivo) { $t } else { $null })
    $susp = Test-SuspensaoBloqueada
    Add-Item 'Suspensão do PC' $(if ($susp) { 'bloqueada' } else { 'permitida' }) $(if ($BloquearSuspensao) { $susp } else { $null })
    $r = [bool](Get-ScheduledTask -TaskName $TarefaRest -ErrorAction SilentlyContinue)
    $gs = [bool](Test-ScriptInicializacao)
    Add-Item 'Restauração antes do login' $(if ($gs) { 'ativa' } else { 'não configurada' }) $gs
    Add-Item 'Tarefa de reserva' $(if ($r) { 'ativa' } else { 'não existe' }) $r
    return $l
}

function Status {
    Escrever "`n== Status do CongelaPC ==" Cyan
    foreach ($i in (Get-StatusItens)) {
        $cor = if ($i.Ok -eq $true) { 'Green' } elseif ($i.Ok -eq $false) { 'Red' } else { 'Gray' }
        Escrever (($i.Item + ' ').PadRight(28, '.') + ' ' + $i.Valor) $cor
    }
}

function Desinstalar {
    Escrever "`n== Desinstalando CongelaPC ==" Cyan
    Unregister-ScheduledTask -TaskName $TarefaRest -Confirm:$false -ErrorAction SilentlyContinue
    Unregister-ScheduledTask -TaskName $TarefaDesl -Confirm:$false -ErrorAction SilentlyContinue
    Unregister-ScheduledTask -TaskName $TarefaEntrar -Confirm:$false -ErrorAction SilentlyContinue
    Remove-ScriptInicializacao
    Unlock-Aluno
    Escrever '[ok] Tarefas e script de inicialização removidos'
    Remove-BloqueioProgramas
    Escrever '[ok] Bloqueio de programas removido'
    Remove-BloqueioSites
    Remove-FiltroDNS
    Escrever '[ok] Bloqueio de sites e filtro de DNS removidos'
    Remove-Energia
    Escrever '[ok] Configurações de energia liberadas'
    Set-PrivilegioHora $false
    Escrever '[ok] Usuários voltam a poder mudar o fuso (o fuso de Brasília foi mantido)'
    & icacls.exe 'C:\' /grant "*${SID_AUTH}:(OI)(CI)(IO)(M)" "*${SID_AUTH}:(AD)" | Out-Null
    Escrever '[ok] Permissões da raiz do C:\ restauradas'
    Remove-Item $Flag -Force -ErrorAction SilentlyContinue
    Escrever "`nMantidos: conta '$Usuario' e pasta $Base (apague manualmente se quiser)." Yellow
    Escrever "A Microsoft Store pode ser reinstalada com o comando:  wsreset -i"
    Escrever 'Reinicie o PC para concluir.'
}

# ================= AÇÕES PARA O APLICATIVO (CongelaPC.exe) ===================
# Não interativas: sucesso = código 0; erro = código 1 com a mensagem no stderr.
function Test-Instalado { Test-Path (Join-Path $Base 'CongelaPC.ps1') }

function StatusJson {
    $cfg = [ordered]@{}
    foreach ($n in $ChavesConfig) { $cfg[$n] = (Get-Variable -Name $n -Scope Script).Value }
    $itens = @(Get-StatusItens | ForEach-Object { [ordered]@{ item = $_.Item; valor = [string]$_.Valor; ok = $_.Ok } })
    $o = [ordered]@{
        versao        = $VersaoMotor
        instalado     = [bool](Test-Instalado)
        congelado     = [bool](Test-Congelado)
        usuario       = $Usuario
        computador    = $env:COMPUTERNAME
        pastaProjetos = $PastaProjetos
        config        = $cfg
        itens         = $itens
    }
    [Console]::Out.WriteLine(($o | ConvertTo-Json -Depth 5 -Compress))
}

# Aplica o que está em config.json (o mesmo que "Salvar e aplicar" do painel)
function AplicarConfig {
    if (-not (Test-Instalado)) { throw 'O CongelaPC não está instalado. Use "Instalar / reparar" primeiro.' }
    if (Test-Path $ArqConfig) {
        try { Get-Content $ArqConfig -Raw -Encoding UTF8 | ConvertFrom-Json | Out-Null }
        catch { throw "O arquivo $ArqConfig está com erro de formatação: $($_.Exception.Message)" }
    }
    Set-DesligamentoAutomatico
    Set-Energia
    Set-BloqueioProgramas | Out-Null
    Reset-PastaProjetos
    if ($FiltroDNS) { Set-FiltroDNS } else { Remove-FiltroDNS }
    Escrever '[ok] Configurações salvas e aplicadas.'
}

# Aplica o sites-bloqueados.txt (o mesmo que "Salvar e aplicar" da aba Sites)
function AplicarSites {
    if (-not (Test-Instalado)) { throw 'O CongelaPC não está instalado. Use "Instalar / reparar" primeiro.' }
    $n = Set-BloqueioSites
    Escrever "[ok] $n sites bloqueados. Feche e abra o navegador para valer."
}

function Menu {
    while ($true) {
        $estado = if (Test-Congelado) { 'CONGELADO' } else { 'DESCONGELADO' }
        Escrever "`n==========================================" Cyan
        Escrever "   CongelaPC  -  usuário: $Usuario  -  $estado" Cyan
        Escrever "==========================================" Cyan
        Escrever ' 1) Instalar / atualizar configurações'
        Escrever ' 2) CONGELAR (salvar o estado atual do aluno)'
        Escrever ' 3) DESCONGELAR (manutenção: as mudanças do aluno ficam salvas)'
        Escrever ' 4) Editar sites bloqueados'
        Escrever ' 5) Status'
        Escrever ' 6) Restaurar o aluno agora'
        Escrever ' 7) Desinstalar'
        Escrever ' 0) Sair'
        $op = Read-Host 'Escolha'
        try {
            switch ($op) {
                '1' { Instalar }
                '2' { Congelar }
                '3' { Descongelar }
                '4' { EditarSites }
                '5' { Status }
                '6' { Escrever "[ok] $(Restaurar)" Green }
                '7' { if ((Read-Host 'Tem certeza? (s/n)') -eq 's') { Desinstalar } }
                '0' { return }
                default { Escrever 'Opção inválida.' Red }
            }
        } catch {
            Escrever (Get-DetalheErro $_) Red
        }
    }
}

# ================================ PAINEL (TELA) ===============================
function New-Botao($texto, $x, $y, $w, $h, $cor) {
    $b = New-Object System.Windows.Forms.Button
    $b.Text = $texto
    $b.Location = New-Object System.Drawing.Point($x, $y)
    $b.Size = New-Object System.Drawing.Size($w, $h)
    $b.FlatStyle = 'Flat'
    $b.FlatAppearance.BorderSize = 0
    $b.BackColor = $cor
    $b.ForeColor = [System.Drawing.Color]::White
    $b.Font = New-Object System.Drawing.Font('Segoe UI', 10, [System.Drawing.FontStyle]::Bold)
    $b.Cursor = [System.Windows.Forms.Cursors]::Hand
    return $b
}

function New-Rotulo($texto, $x, $y, $w = 0, $h = 0, $tamanho = 10, $negrito = $false) {
    $l = New-Object System.Windows.Forms.Label
    $l.Text = $texto
    $l.Location = New-Object System.Drawing.Point($x, $y)
    if ($w -gt 0) { $l.Size = New-Object System.Drawing.Size($w, $h) } else { $l.AutoSize = $true }
    $estilo = if ($negrito) { [System.Drawing.FontStyle]::Bold } else { [System.Drawing.FontStyle]::Regular }
    $l.Font = New-Object System.Drawing.Font('Segoe UI', $tamanho, $estilo)
    return $l
}

function New-Caixa($texto, $x, $y) {
    $c = New-Object System.Windows.Forms.CheckBox
    $c.Text = $texto
    $c.Location = New-Object System.Drawing.Point($x, $y)
    $c.AutoSize = $true
    return $c
}

function New-Numero($x, $y, $min, $max) {
    $n = New-Object System.Windows.Forms.NumericUpDown
    $n.Location = New-Object System.Drawing.Point($x, $y)
    $n.Size = New-Object System.Drawing.Size(70, 26)
    $n.Minimum = $min
    $n.Maximum = $max
    return $n
}

function Invoke-AcaoPainel([scriptblock]$acao, [string]$titulo) {
    $script:Form.UseWaitCursor = $true
    $script:Form.Enabled = $false
    Escrever ''
    Escrever "> $titulo"
    try {
        & $acao
    } catch {
        $detalhe = Get-DetalheErro $_
        Escrever $detalhe
        [System.Windows.Forms.MessageBox]::Show($detalhe, 'CongelaPC - erro',
            [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Error) | Out-Null
    } finally {
        $script:Form.Enabled = $true
        $script:Form.UseWaitCursor = $false
        Update-Painel
    }
}

function Update-Painel {
    $instalado = Test-Path (Join-Path $Base 'CongelaPC.ps1')
    $cong = Test-Congelado
    if (-not $instalado) {
        $script:PainelEstado.BackColor = [System.Drawing.Color]::FromArgb(100, 116, 139)
        $script:LblEstado.Text = 'NÃO INSTALADO'
        $script:LblEstadoDesc.Text = 'Abra a aba "Configurações" e clique em "Instalar / reparar".'
    } elseif ($cong) {
        $script:PainelEstado.BackColor = [System.Drawing.Color]::FromArgb(22, 163, 74)
        $script:LblEstado.Text = 'CONGELADO'
        $script:LblEstadoDesc.Text = "A conta $Usuario volta ao estado salvo toda vez que o computador liga."
    } else {
        $script:PainelEstado.BackColor = [System.Drawing.Color]::FromArgb(234, 88, 12)
        $script:LblEstado.Text = 'DESCONGELADO'
        $script:LblEstadoDesc.Text = "Modo manutenção: as mudanças da conta $Usuario ficam salvas."
    }
    $script:BtnCongelar.Enabled   = $instalado
    $script:BtnDescongelar.Enabled = $instalado -and $cong
    $script:BtnRestaurar.Enabled  = $instalado -and $cong

    $verde    = [System.Drawing.Color]::FromArgb(22, 163, 74)
    $vermelho = [System.Drawing.Color]::FromArgb(220, 38, 38)
    $script:Lista.BeginUpdate()
    $script:Lista.Items.Clear()
    foreach ($i in (Get-StatusItens)) {
        $it = New-Object System.Windows.Forms.ListViewItem($i.Item)
        [void]$it.SubItems.Add([string]$i.Valor)
        $it.UseItemStyleForSubItems = $false
        if ($i.Ok -eq $true) { $it.SubItems[1].ForeColor = $verde }
        elseif ($i.Ok -eq $false) { $it.SubItems[1].ForeColor = $vermelho }
        [void]$script:Lista.Items.Add($it)
    }
    $script:Lista.EndUpdate()
}

function Set-ControlesConfig {
    $script:ChkDesligar.Checked  = [bool]$DesligamentoAtivo
    $script:DtHora.Value         = [datetime]::ParseExact($HoraDesligar, 'HH:mm', $null)
    $script:NumAviso.Value       = [int]$AvisoMinutos
    $script:ChkSuspensao.Checked = [bool]$BloquearSuspensao
    $script:NumTela.Value        = [int]$MinutosDesligarTela
    $script:ChkDNS.Checked       = [bool]$FiltroDNS
    $script:ChkTerminal.Checked  = [bool]$BloquearTerminal
    $script:ChkProjetos.Checked  = [bool]$LiberarPastaProjetos
    $script:ChkLoja.Checked      = [bool]$RemoverLojaEJogos
}

function Show-Painel {
    Add-Type -AssemblyName System.Windows.Forms
    Add-Type -AssemblyName System.Drawing
    [System.Windows.Forms.Application]::EnableVisualStyles()

    # Esconde a janela preta enquanto a tela estiver aberta
    try {
        Add-Type -Name Janela -Namespace CongelaPC -MemberDefinition @'
[DllImport("kernel32.dll")] public static extern System.IntPtr GetConsoleWindow();
[DllImport("user32.dll")] public static extern bool ShowWindow(System.IntPtr h, int c);
'@
        [CongelaPC.Janela]::ShowWindow([CongelaPC.Janela]::GetConsoleWindow(), 0) | Out-Null
    } catch { }

    $azul   = [System.Drawing.Color]::FromArgb(30, 64, 175)
    $verde  = [System.Drawing.Color]::FromArgb(22, 163, 74)
    $laranja = [System.Drawing.Color]::FromArgb(234, 88, 12)
    $cinza  = [System.Drawing.Color]::FromArgb(100, 116, 139)
    $vermelho = [System.Drawing.Color]::FromArgb(220, 38, 38)

    $script:Form = New-Object System.Windows.Forms.Form
    $form = $script:Form
    $form.Text = 'CongelaPC - Painel de controle'
    $form.ClientSize = New-Object System.Drawing.Size(804, 600)
    $form.StartPosition = 'CenterScreen'
    $form.FormBorderStyle = 'FixedSingle'
    $form.MaximizeBox = $false
    $form.Font = New-Object System.Drawing.Font('Segoe UI', 10)
    $form.BackColor = [System.Drawing.Color]::FromArgb(245, 247, 250)
    try { $form.Icon = [System.Drawing.Icon]::ExtractAssociatedIcon("$env:SystemRoot\System32\shell32.dll") } catch { }

    # ---------- Cabeçalho ----------
    $cab = New-Object System.Windows.Forms.Panel
    $cab.Location = New-Object System.Drawing.Point(0, 0)
    $cab.Size = New-Object System.Drawing.Size(804, 70)
    $cab.BackColor = $azul
    $t = New-Rotulo 'CongelaPC' 18 8 0 0 20 $true
    $t.ForeColor = [System.Drawing.Color]::White
    $s = New-Rotulo "Proteção para laboratórios escolares   •   computador: $env:COMPUTERNAME" 22 46 0 0 9
    $s.ForeColor = [System.Drawing.Color]::FromArgb(191, 219, 254)
    $cab.Controls.AddRange(@($t, $s))
    $form.Controls.Add($cab)

    # ---------- Abas ----------
    $abas = New-Object System.Windows.Forms.TabControl
    $abas.Location = New-Object System.Drawing.Point(12, 82)
    $abas.Size = New-Object System.Drawing.Size(780, 404)
    $abaInicio = New-Object System.Windows.Forms.TabPage; $abaInicio.Text = '  Início  '
    $abaSites  = New-Object System.Windows.Forms.TabPage; $abaSites.Text  = '  Sites bloqueados  '
    $abaConfig = New-Object System.Windows.Forms.TabPage; $abaConfig.Text = '  Configurações  '
    foreach ($a in @($abaInicio, $abaSites, $abaConfig)) { $a.BackColor = [System.Drawing.Color]::White }
    $abas.TabPages.AddRange(@($abaInicio, $abaSites, $abaConfig))
    $form.Controls.Add($abas)

    # ---------- Registro (log) ----------
    $form.Controls.Add((New-Rotulo 'Registro de atividades' 12 492 0 0 9 $true))
    $script:CaixaLog = New-Object System.Windows.Forms.TextBox
    $script:CaixaLog.Multiline = $true
    $script:CaixaLog.ReadOnly = $true
    $script:CaixaLog.ScrollBars = 'Vertical'
    $script:CaixaLog.Location = New-Object System.Drawing.Point(12, 512)
    $script:CaixaLog.Size = New-Object System.Drawing.Size(780, 76)
    $script:CaixaLog.Font = New-Object System.Drawing.Font('Consolas', 9)
    $script:CaixaLog.BackColor = [System.Drawing.Color]::FromArgb(15, 23, 42)
    $script:CaixaLog.ForeColor = [System.Drawing.Color]::FromArgb(226, 232, 240)
    $form.Controls.Add($script:CaixaLog)

    # ================= ABA INÍCIO =================
    $script:PainelEstado = New-Object System.Windows.Forms.Panel
    $script:PainelEstado.Location = New-Object System.Drawing.Point(16, 16)
    $script:PainelEstado.Size = New-Object System.Drawing.Size(480, 88)
    $script:LblEstado = New-Rotulo '' 16 10 440 36 18 $true
    $script:LblEstado.ForeColor = [System.Drawing.Color]::White
    $script:LblEstadoDesc = New-Rotulo '' 18 50 450 34 9.5
    $script:LblEstadoDesc.ForeColor = [System.Drawing.Color]::White
    $script:PainelEstado.Controls.AddRange(@($script:LblEstado, $script:LblEstadoDesc))
    $abaInicio.Controls.Add($script:PainelEstado)

    $script:Lista = New-Object System.Windows.Forms.ListView
    $script:Lista.Location = New-Object System.Drawing.Point(16, 116)
    $script:Lista.Size = New-Object System.Drawing.Size(480, 240)
    $script:Lista.View = 'Details'
    $script:Lista.FullRowSelect = $true
    $script:Lista.HeaderStyle = 'Nonclickable'
    [void]$script:Lista.Columns.Add('Item', 190)
    [void]$script:Lista.Columns.Add('Situação', 266)
    $abaInicio.Controls.Add($script:Lista)

    $script:BtnCongelar = New-Botao 'Congelar' 516 16 240 46 $verde
    $script:BtnCongelar.Add_Click({
        $msg = "Antes de congelar, a conta $Usuario precisa estar com a área de trabalho pronta e deslogada.`n`nCongelar agora?"
        if ([System.Windows.Forms.MessageBox]::Show($msg, 'Congelar', 'YesNo', 'Question') -eq 'Yes') {
            Invoke-AcaoPainel { Congelar } 'Congelar'
        }
    })
    $script:BtnDescongelar = New-Botao 'Descongelar (manutenção)' 516 70 240 46 $laranja
    $script:BtnDescongelar.Add_Click({ Invoke-AcaoPainel { Descongelar } 'Descongelar' })
    $script:BtnRestaurar = New-Botao 'Restaurar aluno agora' 516 124 240 40 $azul
    $script:BtnRestaurar.Add_Click({ Invoke-AcaoPainel { Escrever "[ok] $(Restaurar)" } 'Restaurar aluno' })
    $btnAtualizar = New-Botao 'Atualizar status' 516 172 240 36 $cinza
    $btnAtualizar.Add_Click({ Update-Painel })
    $btnLog = New-Botao 'Ver registro de restauração' 516 214 240 32 $cinza
    $btnLog.Add_Click({
        Escrever ''
        Escrever '> Últimas linhas do registro de restauração:'
        if (Test-Path $LogRest) {
            Get-Content $LogRest -Tail 15 | Where-Object { $_.Trim() } | ForEach-Object { Escrever $_ }
        } else { Escrever '(ainda não há registro)' }
    })
    $ajuda = New-Rotulo ("Congelar: salva a conta $Usuario como está agora.`n`n" +
                         "Descongelar: para fazer mudanças na área de trabalho do aluno. Depois, congele de novo.`n`n" +
                         "Programas novos podem ser instalados pelo administrador a qualquer momento.") 516 256 240 110 8.5
    $ajuda.ForeColor = $cinza
    $abaInicio.Controls.AddRange(@($script:BtnCongelar, $script:BtnDescongelar, $script:BtnRestaurar, $btnAtualizar, $btnLog, $ajuda))

    # ================= ABA SITES =================
    $abaSites.Controls.Add((New-Rotulo ('Estes sites ficam SEMPRE bloqueados (mesmo descongelado). O resto da internet fica livre para pesquisa. ' +
        'Conteúdo adulto já é bloqueado pelo filtro de DNS. Um site por linha; linhas com # são comentários.') 16 10 740 40 9))
    $script:TxtNovoSite = New-Object System.Windows.Forms.TextBox
    $script:TxtNovoSite.Location = New-Object System.Drawing.Point(16, 58)
    $script:TxtNovoSite.Size = New-Object System.Drawing.Size(420, 28)
    $btnAdd = New-Botao 'Bloquear este site' 446 55 180 32 $vermelho
    $btnAdd.Add_Click({
        $novo = $script:TxtNovoSite.Text.Trim() -replace '^[a-zA-Z]+://', '' -replace '/+$', ''
        if ($novo) {
            $script:TxtSites.AppendText("`r`n$novo")
            $script:TxtNovoSite.Text = ''
            Escrever "Adicionado à lista: $novo (clique em 'Salvar e aplicar')"
        }
    })
    $script:TxtSites = New-Object System.Windows.Forms.TextBox
    $script:TxtSites.Multiline = $true
    $script:TxtSites.ScrollBars = 'Vertical'
    $script:TxtSites.AcceptsReturn = $true
    $script:TxtSites.Location = New-Object System.Drawing.Point(16, 98)
    $script:TxtSites.Size = New-Object System.Drawing.Size(740, 220)
    $script:TxtSites.Font = New-Object System.Drawing.Font('Consolas', 10)
    $script:CarregarSites = {
        Get-SitesBloqueados | Out-Null
        $script:TxtSites.Text = (Get-Content $ArqSites -Encoding UTF8) -join "`r`n"
    }
    $btnSalvarSites = New-Botao 'Salvar e aplicar' 16 328 180 36 $azul
    $btnSalvarSites.Add_Click({
        Invoke-AcaoPainel {
            if (-not (Test-Path $Base)) { throw 'Instale o CongelaPC primeiro (aba Configurações).' }
            Set-Content $ArqSites $script:TxtSites.Text -Encoding UTF8
            $n = Set-BloqueioSites
            Escrever "[ok] $n sites bloqueados. Feche e abra o navegador para valer."
        } 'Salvar sites bloqueados'
    })
    $btnRecarregar = New-Botao 'Desfazer alterações' 206 328 180 36 $cinza
    $btnRecarregar.Add_Click({ if (Test-Path $Base) { & $script:CarregarSites } })
    $abaSites.Controls.AddRange(@($script:TxtNovoSite, $btnAdd, $script:TxtSites, $btnSalvarSites, $btnRecarregar))

    # ================= ABA CONFIGURAÇÕES =================
    $gDesl = New-Object System.Windows.Forms.GroupBox
    $gDesl.Text = 'Desligamento automático'
    $gDesl.Location = New-Object System.Drawing.Point(16, 10)
    $gDesl.Size = New-Object System.Drawing.Size(360, 140)
    $script:ChkDesligar = New-Caixa 'Desligar todos os dias' 16 26
    $script:DtHora = New-Object System.Windows.Forms.DateTimePicker
    $script:DtHora.Format = 'Custom'
    $script:DtHora.CustomFormat = 'HH:mm'
    $script:DtHora.ShowUpDown = $true
    $script:DtHora.Location = New-Object System.Drawing.Point(200, 58)
    $script:DtHora.Size = New-Object System.Drawing.Size(80, 26)
    $script:NumAviso = New-Numero 200 94 1 15
    $gDesl.Controls.AddRange(@($script:ChkDesligar, (New-Rotulo 'Horário (Brasília):' 16 61), $script:DtHora,
                               (New-Rotulo 'Avisar antes (minutos):' 16 97), $script:NumAviso))

    $gEnergia = New-Object System.Windows.Forms.GroupBox
    $gEnergia.Text = 'Energia'
    $gEnergia.Location = New-Object System.Drawing.Point(392, 10)
    $gEnergia.Size = New-Object System.Drawing.Size(364, 140)
    $script:ChkSuspensao = New-Caixa 'Impedir suspensão e hibernação' 16 26
    $script:NumTela = New-Numero 230 58 0 120
    $infoEnergia = New-Rotulo 'Para economizar energia, só a tela apaga. Se alguém suspender o PC, ele acorda no horário para desligar.' 16 92 340 40 8.5
    $infoEnergia.ForeColor = $cinza
    $gEnergia.Controls.AddRange(@($script:ChkSuspensao, (New-Rotulo 'Apagar a tela após (min):' 16 61), $script:NumTela, $infoEnergia))

    $gProt = New-Object System.Windows.Forms.GroupBox
    $gProt.Text = 'Proteção'
    $gProt.Location = New-Object System.Drawing.Point(16, 158)
    $gProt.Size = New-Object System.Drawing.Size(740, 124)
    $script:ChkDNS      = New-Caixa 'Filtro de DNS familiar (bloqueia conteúdo adulto)' 16 26
    $script:ChkTerminal = New-Caixa 'Bloquear Prompt de Comando e PowerShell para o aluno' 16 56
    $script:ChkProjetos = New-Caixa "Liberar a pasta $PastaProjetos para programas dos alunos" 16 86
    $script:ChkLoja     = New-Caixa 'Remover Microsoft Store, jogos e app Microsoft 365 (ao instalar)' 420 26
    $gProt.Controls.AddRange(@($script:ChkDNS, $script:ChkTerminal, $script:ChkProjetos, $script:ChkLoja))

    $btnSalvarCfg = New-Botao 'Salvar e aplicar' 16 296 180 38 $azul
    $btnSalvarCfg.Add_Click({
        Invoke-AcaoPainel {
            if (-not (Test-Path (Join-Path $Base 'CongelaPC.ps1'))) { throw 'Clique em "Instalar / reparar" primeiro.' }
            $script:DesligamentoAtivo    = $script:ChkDesligar.Checked
            $script:HoraDesligar         = $script:DtHora.Value.ToString('HH:mm')
            $script:AvisoMinutos         = [int]$script:NumAviso.Value
            $script:BloquearSuspensao    = $script:ChkSuspensao.Checked
            $script:MinutosDesligarTela  = [int]$script:NumTela.Value
            $script:FiltroDNS            = $script:ChkDNS.Checked
            $script:BloquearTerminal     = $script:ChkTerminal.Checked
            $script:LiberarPastaProjetos = $script:ChkProjetos.Checked
            $script:RemoverLojaEJogos    = $script:ChkLoja.Checked
            Save-Config
            AplicarConfig
        } 'Salvar configurações'
    })
    $btnInstalar = New-Botao 'Instalar / reparar' 206 296 180 38 $cinza
    $btnInstalar.Add_Click({
        $script:DesligamentoAtivo    = $script:ChkDesligar.Checked
        $script:HoraDesligar         = $script:DtHora.Value.ToString('HH:mm')
        $script:AvisoMinutos         = [int]$script:NumAviso.Value
        $script:BloquearSuspensao    = $script:ChkSuspensao.Checked
        $script:MinutosDesligarTela  = [int]$script:NumTela.Value
        $script:FiltroDNS            = $script:ChkDNS.Checked
        $script:BloquearTerminal     = $script:ChkTerminal.Checked
        $script:LiberarPastaProjetos = $script:ChkProjetos.Checked
        $script:RemoverLojaEJogos    = $script:ChkLoja.Checked
        Invoke-AcaoPainel { Instalar; & $script:CarregarSites } 'Instalar / reparar (pode levar alguns minutos)'
    })
    $btnDesinstalar = New-Botao 'Desinstalar' 576 296 180 38 $vermelho
    $btnDesinstalar.Add_Click({
        if ([System.Windows.Forms.MessageBox]::Show('Remover todas as proteções deste computador?', 'Desinstalar',
                'YesNo', 'Warning') -eq 'Yes') {
            Invoke-AcaoPainel { Desinstalar } 'Desinstalar'
        }
    })
    $abaConfig.Controls.AddRange(@($gDesl, $gEnergia, $gProt, $btnSalvarCfg, $btnInstalar, $btnDesinstalar))

    # ---------- Início ----------
    Set-ControlesConfig
    if (Test-Path $Base) { & $script:CarregarSites }
    $form.Add_Shown({
        Update-Painel
        Escrever "CongelaPC aberto em $(Get-Date -Format 'dd/MM/yyyy HH:mm')."
    })
    [void]$form.ShowDialog()
    $script:CaixaLog = $null
}

# ================================ EXECUÇÃO ====================================
try {
    switch ($Acao) {
        'Painel'      { Show-Painel }
        'Menu'        { Menu }
        'Instalar'    { Instalar }
        'Congelar'    { Congelar }
        'Descongelar' { Descongelar }
        'Restaurar'   { Restaurar | Out-Null }
        'AoEntrar'    { AoEntrar }
        'Sites'       { EditarSites }
        'Status'      { Status }
        'Desinstalar' { Desinstalar }
        'StatusJson'    { StatusJson }
        'AplicarConfig' { AplicarConfig }
        'AplicarSites'  { AplicarSites }
    }
} catch {
    if ($Acao -eq 'Painel') {
        $script:CaixaLog = $null
        try { [CongelaPC.Janela]::ShowWindow([CongelaPC.Janela]::GetConsoleWindow(), 5) | Out-Null } catch { }
    }
    $detalhe = Get-DetalheErro $_
    if ($Acao -in 'Painel', 'Menu') { Escrever $detalhe Red }
    else { [Console]::Error.WriteLine($detalhe) }   # o aplicativo lê o erro no stderr
    if ($Acao -eq 'Restaurar') { Add-Content $LogRest "$(Get-Date) - ERRO: $($_.Exception.Message)" }
    exit 1
}
# Código 0 explícito: sem isso, o código de saída poderia ser o do último
# programa externo (o robocopy, por exemplo, devolve 1 quando copia com sucesso).
exit 0
