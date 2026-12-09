<#
  build.ps1 - gera dist\CongelaPC.exe

  Uso (PowerShell, na pasta do repositório):
      powershell -ExecutionPolicy Bypass -File .\build.ps1
      powershell -ExecutionPolicy Bypass -File .\build.ps1 -SemVenv   # usa o Python atual (GitHub Actions)

  Passos: cria/usa o .venv, instala requirements.txt, valida o motor (parser do
  PowerShell + BOM UTF-8), gera as informações de versão e roda o PyInstaller.
#>
param(
    [switch]$SemVenv
)

$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
$raiz = $PSScriptRoot

function Passo($t) { Write-Host "`n== $t ==" -ForegroundColor Cyan }
function Checar($o) { if ($LASTEXITCODE -ne 0) { throw "Falhou: $o (código $LASTEXITCODE)" } }

# ---------------------------------------------------------------- Python / venv
Passo 'Python'
if ($SemVenv) {
    $py = (Get-Command python).Source
} else {
    $py = Join-Path $raiz '.venv\Scripts\python.exe'
    if (-not (Test-Path $py)) {
        $base = if (Get-Command py -ErrorAction SilentlyContinue) { 'py' } else { 'python' }
        Write-Host "Criando .venv com '$base'..."
        if ($base -eq 'py') { & py -3 -m venv .venv } else { & python -m venv .venv }
        Checar 'criar o venv'
    }
}
& $py --version; Checar 'python --version'
& $py -m pip install --disable-pip-version-check -q --upgrade pip; Checar 'atualizar pip'
& $py -m pip install --disable-pip-version-check -q -r requirements.txt; Checar 'instalar requirements.txt'

# ---------------------------------------------------------------- motor
Passo 'Validando engine\CongelaPC.ps1'
$motor = Join-Path $raiz 'engine\CongelaPC.ps1'
$bytes = [IO.File]::ReadAllBytes($motor)
$temBom = $bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF
$bomDuplo = $temBom -and $bytes.Length -ge 6 -and $bytes[3] -eq 0xEF -and $bytes[4] -eq 0xBB -and $bytes[5] -eq 0xBF
if (-not $temBom) { throw 'engine\CongelaPC.ps1 precisa estar em UTF-8 COM BOM (o PowerShell 5.1 lê os acentos errado sem ele).' }
if ($bomDuplo)    { throw 'engine\CongelaPC.ps1 está com BOM duplicado.' }
$tokens = $null; $erros = $null
[System.Management.Automation.Language.Parser]::ParseFile($motor, [ref]$tokens, [ref]$erros) | Out-Null
if ($erros.Count -gt 0) {
    $erros | ForEach-Object { Write-Host "  linha $($_.Extent.StartLineNumber): $($_.Message)" -ForegroundColor Red }
    throw 'O motor tem erros de sintaxe.'
}
$versaoMotor = [regex]::Match([IO.File]::ReadAllText($motor), "(?m)^\s*\`$VersaoMotor\s*=\s*'([^']+)'").Groups[1].Value
if (-not $versaoMotor) { throw 'Não achei $VersaoMotor no motor.' }
Write-Host "Motor OK (versão $versaoMotor, UTF-8 com BOM, sem erros de sintaxe)"

# ---------------------------------------------------------------- versão do .exe
Passo 'Informações de versão'
$versaoApp = (& $py -c "import sys; sys.path.insert(0, 'app'); from versao import VERSAO_APP; print(VERSAO_APP)").Trim()
Checar 'ler a versão do app'
$n = @($versaoApp.Split('.') | ForEach-Object { [int]$_ }) + @(0, 0, 0, 0) | Select-Object -First 4
$tupla = $n -join ', '
$ano = (Get-Date).Year
New-Item build -ItemType Directory -Force | Out-Null
$arqVersao = Join-Path $raiz 'build\version_info.txt'
@"
VSVersionInfo(
  ffi=FixedFileInfo(filevers=($tupla), prodvers=($tupla), mask=0x3f, flags=0x0, OS=0x40004,
                    fileType=0x1, subtype=0x0, date=(0, 0)),
  kids=[
    StringFileInfo([StringTable('041604B0', [
      StringStruct('CompanyName', 'CongelaPC'),
      StringStruct('FileDescription', 'CongelaPC - proteção para laboratórios escolares'),
      StringStruct('FileVersion', '$versaoApp'),
      StringStruct('InternalName', 'CongelaPC'),
      StringStruct('LegalCopyright', '© $ano CongelaPC'),
      StringStruct('OriginalFilename', 'CongelaPC.exe'),
      StringStruct('ProductName', 'CongelaPC'),
      StringStruct('ProductVersion', '$versaoApp (motor $versaoMotor)')])]),
    VarFileInfo([VarStruct('Translation', [0x0416, 1200])])
  ]
)
"@ | Set-Content $arqVersao -Encoding UTF8
Write-Host "App $versaoApp, motor $versaoMotor"

# ---------------------------------------------------------------- PyInstaller
Passo 'PyInstaller'
$argumentos = @(
    '-m', 'PyInstaller', '--noconfirm', '--clean',
    '--onefile', '--windowed', '--uac-admin',
    '--name', 'CongelaPC',
    '--icon', (Join-Path $raiz 'assets\congelapc.ico'),
    '--version-file', $arqVersao,
    '--add-data', "$(Join-Path $raiz 'engine\CongelaPC.ps1');engine",
    '--add-data', "$(Join-Path $raiz 'engine\sites-bloqueados.txt');engine",
    '--add-data', "$(Join-Path $raiz 'assets\congelapc.ico');assets",
    '--collect-data', 'customtkinter',
    '--exclude-module', 'PIL',
    '--paths', (Join-Path $raiz 'app'),
    '--distpath', (Join-Path $raiz 'dist'),
    '--workpath', (Join-Path $raiz 'build\pyinstaller'),
    '--specpath', (Join-Path $raiz 'build'),
    (Join-Path $raiz 'app\main.py')
)
& $py @argumentos; Checar 'PyInstaller'

$exe = Join-Path $raiz 'dist\CongelaPC.exe'
if (-not (Test-Path $exe)) { throw 'dist\CongelaPC.exe não foi gerado.' }
$hash = (Get-FileHash $exe -Algorithm SHA256).Hash
Set-Content (Join-Path $raiz 'dist\CongelaPC.exe.sha256') "$hash  CongelaPC.exe" -Encoding Ascii
Passo 'Pronto'
Write-Host ("{0}  ({1:N1} MB)" -f $exe, ((Get-Item $exe).Length / 1MB)) -ForegroundColor Green
Write-Host "SHA-256: $hash"
