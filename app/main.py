"""CongelaPC - aplicativo gráfico. Ponto de entrada.

Uso em desenvolvimento:  python app/main.py
(pede elevação de administrador; no .exe, quem pede é o manifesto uac-admin)
Opção para desenvolvimento: --sem-admin abre a tela sem elevar (as ações vão falhar).
"""
from __future__ import annotations

import ctypes
import os
import sys
from pathlib import Path

# Permite "python app/main.py" a partir da raiz do repositório
sys.path.insert(0, str(Path(__file__).resolve().parent))

from versao import NOME_APP  # noqa: E402


def eh_admin() -> bool:
    try:
        return bool(ctypes.windll.shell32.IsUserAnAdmin())
    except (AttributeError, OSError):
        return False


def mensagem(texto: str) -> None:
    ctypes.windll.user32.MessageBoxW(None, texto, NOME_APP, 0x10)


def reabrir_como_admin() -> bool:
    """Abre de novo este programa pedindo elevação (UAC). True se o Windows aceitou."""
    if getattr(sys, "frozen", False):
        exe, args = sys.executable, sys.argv[1:]
    else:
        exe, args = sys.executable, [os.path.abspath(sys.argv[0])] + sys.argv[1:]
    params = " ".join(f'"{a}"' for a in args)
    r = ctypes.windll.shell32.ShellExecuteW(None, "runas", exe, params, None, 1)
    return r > 32


def main() -> int:
    if sys.platform != "win32":
        print("O CongelaPC só funciona no Windows.")
        return 1
    sem_admin = "--sem-admin" in sys.argv
    if not eh_admin() and not sem_admin:
        if reabrir_como_admin():
            return 0
        mensagem("O CongelaPC precisa ser aberto como administrador.\n\n"
                 "Clique com o botão direito em CongelaPC.exe -> Executar como administrador.")
        return 1

    # Nitidez em telas com escala (125%, 150%...)
    try:
        ctypes.windll.shcore.SetProcessDpiAwareness(2)
    except (AttributeError, OSError):
        pass
    # Ícone próprio na barra de tarefas (em vez do ícone do Python)
    try:
        ctypes.windll.shell32.SetCurrentProcessExplicitAppUserModelID("CongelaPC.Painel")
    except (AttributeError, OSError):
        pass

    from interface import Aplicativo

    app = Aplicativo()
    app.mainloop()
    return 0


if __name__ == "__main__":
    sys.exit(main())
