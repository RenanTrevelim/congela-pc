"""Ponte entre o aplicativo e o motor em PowerShell (CongelaPC.ps1).

O motor continua sendo o PowerShell. Este módulo só:
  - localiza o motor embutido (recurso do PyInstaller) e o instalado em C:\\CongelaPC;
  - roda "powershell.exe ... -Acao X" em segundo plano, entregando a saída linha a linha;
  - lê/grava config.json e sites-bloqueados.txt no mesmo formato que o motor usa.
"""
from __future__ import annotations

import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import threading
from pathlib import Path
from typing import Callable

BASE = Path(r"C:\CongelaPC")
MOTOR_INSTALADO = BASE / "CongelaPC.ps1"
ARQ_CONFIG = BASE / "config.json"
ARQ_SITES = BASE / "sites-bloqueados.txt"
LOG_RESTAURACAO = BASE / "restauracao.log"

NOME_MOTOR = "CongelaPC.ps1"
NOME_SITES = "sites-bloqueados.txt"

CREATE_NO_WINDOW = 0x08000000

# Mesmas chaves que o motor grava em config.json (Save-Config)
CHAVES_CONFIG = (
    "DesligamentoAtivo", "HoraDesligar", "AvisoMinutos", "BloquearTerminal", "RemoverLojaEJogos",
    "LiberarPastaProjetos", "FiltroDNS", "BloquearSuspensao", "MinutosDesligarTela",
)


class ErroMotor(Exception):
    """Falha ao executar uma ação do motor."""


# ------------------------------------------------------------------ caminhos
def pasta_recursos() -> Path:
    """Pasta com o motor embutido: dentro do .exe (PyInstaller) ou engine/ do repositório."""
    if getattr(sys, "frozen", False):
        return Path(getattr(sys, "_MEIPASS")) / "engine"
    return Path(__file__).resolve().parent.parent / "engine"


def caminho_recurso(*partes: str) -> Path:
    if getattr(sys, "frozen", False):
        return Path(getattr(sys, "_MEIPASS")).joinpath(*partes)
    return Path(__file__).resolve().parent.parent.joinpath(*partes)


def motor_embutido() -> Path:
    return pasta_recursos() / NOME_MOTOR


def sites_embutidos() -> Path:
    return pasta_recursos() / NOME_SITES


def powershell_exe() -> str:
    """powershell.exe de 64 bits. Um Python de 32 bits seria redirecionado para o
    SysWOW64, e o PowerShell de 32 bits grava o registro no lugar errado."""
    raiz = os.environ.get("SystemRoot", r"C:\Windows")
    for sub in ("Sysnative", "System32"):
        p = Path(raiz) / sub / "WindowsPowerShell" / "v1.0" / "powershell.exe"
        if p.exists():
            return str(p)
    return "powershell.exe"


# ------------------------------------------------------------------ versões
_RE_VERSAO = re.compile(r"^\s*\$VersaoMotor\s*=\s*['\"]([^'\"]+)['\"]", re.MULTILINE)


def ler_versao(script: Path) -> str | None:
    """Versão declarada em $VersaoMotor; None se o arquivo não tem a variável (motor antigo)."""
    try:
        texto = script.read_text(encoding="utf-8-sig", errors="replace")
    except OSError:
        return None
    m = _RE_VERSAO.search(texto)
    return m.group(1) if m else None


def _tupla(v: str | None) -> tuple[int, ...]:
    if not v:
        return (0,)
    return tuple(int(x) for x in re.findall(r"\d+", v)) or (0,)


def versao_mais_nova(a: str | None, b: str | None) -> bool:
    """True se a versão a é mais nova que b."""
    return _tupla(a) > _tupla(b)


def existe(caminho: Path) -> bool:
    """Como Path.exists(), mas sem erro quando falta permissão (devolve False)."""
    return os.path.exists(caminho)


def esta_instalado() -> bool:
    return existe(MOTOR_INSTALADO)


# ------------------------------------------------------------------ extração
def extrair_motor(com_sites: bool) -> Path:
    """Copia o motor embutido (e, se pedido, a lista de sites) para uma pasta temporária.
    Retorna o caminho do .ps1 extraído."""
    destino = Path(tempfile.mkdtemp(prefix="CongelaPC_"))
    shutil.copy2(motor_embutido(), destino / NOME_MOTOR)
    if com_sites:
        shutil.copy2(sites_embutidos(), destino / NOME_SITES)
    return destino / NOME_MOTOR


def apagar_extracao(script: Path) -> None:
    pasta = script.parent
    if pasta.name.startswith("CongelaPC_") and Path(tempfile.gettempdir()) in pasta.parents:
        shutil.rmtree(pasta, ignore_errors=True)


# ------------------------------------------------------------------ execução
def montar_comando(script: Path, acao: str) -> list[str]:
    caminho = str(script).replace("'", "''")
    comando = (
        "[Console]::OutputEncoding = New-Object System.Text.UTF8Encoding $false; "
        "$OutputEncoding = [Console]::OutputEncoding; "
        "$ProgressPreference = 'SilentlyContinue'; "
        # try/catch: se o motor não aceitar a ação (motor antigo), o erro de parâmetro
        # vira código 1 em vez de passar como sucesso.
        f"try {{ & '{caminho}' -Acao {acao} }} "
        "catch { [Console]::Error.WriteLine('ERRO: ' + $_.Exception.Message); exit 1 }; "
        "if ($LASTEXITCODE -is [int]) { exit $LASTEXITCODE } else { exit 0 }"
    )
    return [powershell_exe(), "-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass",
            "-Command", comando]


def _decodificar(linha: bytes) -> str:
    return linha.decode("utf-8", errors="replace").lstrip("\ufeff").rstrip("\r\n")


class Resultado:
    def __init__(self, codigo: int, saida: list[str], erros: list[str]):
        self.codigo = codigo
        self.saida = saida
        self.erros = erros

    @property
    def ok(self) -> bool:
        return self.codigo == 0

    @property
    def mensagem_erro(self) -> str:
        texto = "\n".join(l for l in self.erros if l.strip())
        return texto or f"O motor terminou com código {self.codigo}."


def executar(script: Path, acao: str, ao_ler_linha: Callable[[str], None] | None = None) -> Resultado:
    """Roda uma ação do motor e espera terminar (chame fora da thread da interface).
    Cada linha do stdout é entregue a ao_ler_linha assim que chega."""
    try:
        proc = subprocess.Popen(
            montar_comando(script, acao),
            stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.PIPE,
            creationflags=CREATE_NO_WINDOW,
        )
    except OSError as e:
        return Resultado(-1, [], [f"Não foi possível iniciar o PowerShell: {e}"])

    erros: list[str] = []

    def ler_erros() -> None:
        assert proc.stderr is not None
        for linha in iter(proc.stderr.readline, b""):
            erros.append(_decodificar(linha))

    t = threading.Thread(target=ler_erros, daemon=True)
    t.start()

    saida: list[str] = []
    assert proc.stdout is not None
    for linha in iter(proc.stdout.readline, b""):
        texto = _decodificar(linha)
        saida.append(texto)
        if ao_ler_linha:
            ao_ler_linha(texto)
    codigo = proc.wait()
    t.join(timeout=5)
    return Resultado(codigo, saida, erros)


def interpretar_status(r: Resultado) -> dict:
    if not r.ok:
        raise ErroMotor(r.mensagem_erro)
    for linha in reversed(r.saida):
        linha = linha.strip()
        if linha.startswith("{"):
            try:
                return json.loads(linha)
            except json.JSONDecodeError as e:
                raise ErroMotor(f"Resposta de status inválida: {e}") from e
    raise ErroMotor("O motor não devolveu o status.")


# ------------------------------------------------------------------ arquivos
def ler_texto(caminho: Path) -> str:
    """Lê arquivos gravados pelo PowerShell 5.1 (UTF-8 com BOM ou ANSI)."""
    dados = caminho.read_bytes()
    try:
        return dados.decode("utf-8-sig")
    except UnicodeDecodeError:
        return dados.decode("mbcs", errors="replace")


def ler_sites() -> str:
    origem = ARQ_SITES if existe(ARQ_SITES) else sites_embutidos()
    return ler_texto(origem).replace("\r\n", "\n")


def gravar_sites(texto: str) -> None:
    linhas = texto.replace("\r\n", "\n").rstrip("\n").split("\n")
    # UTF-8 com BOM e CRLF, igual ao Set-Content -Encoding UTF8 do motor
    ARQ_SITES.write_text("\r\n".join(linhas) + "\r\n", encoding="utf-8-sig", newline="")


def normalizar_site(texto: str) -> str:
    s = re.sub(r"^[a-zA-Z]+://", "", texto.strip())
    return re.sub(r"/+$", "", s)


def gravar_config(valores: dict) -> None:
    """Grava config.json mantendo chaves desconhecidas que já existam."""
    atual: dict = {}
    if existe(ARQ_CONFIG):
        try:
            atual = json.loads(ler_texto(ARQ_CONFIG))
        except (ValueError, OSError):
            atual = {}
    for k in CHAVES_CONFIG:
        if k in valores:
            atual[k] = valores[k]
    BASE.mkdir(parents=True, exist_ok=True)
    ARQ_CONFIG.write_text(json.dumps(atual, indent=4, ensure_ascii=False), encoding="utf-8-sig")


def ultimas_linhas_restauracao(n: int = 15) -> list[str]:
    if not existe(LOG_RESTAURACAO):
        return []
    linhas = [l for l in ler_texto(LOG_RESTAURACAO).splitlines() if l.strip()]
    return linhas[-n:]
