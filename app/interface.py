"""Interface gráfica do CongelaPC (CustomTkinter)."""
from __future__ import annotations

import os
import queue
import re
import threading
import tkinter as tk
from datetime import datetime
from pathlib import Path
from tkinter import messagebox
from typing import Callable

import customtkinter as ctk

import motor
from versao import NOME_APP, VERSAO_APP

# ------------------------------------------------------------------ cores
AZUL = "#1e40af"
AZUL_CLARO = "#bfdbfe"
VERDE = "#16a34a"
LARANJA = "#ea580c"
CINZA = "#64748b"
VERMELHO = "#dc2626"
VERMELHO_ESCURO = "#b91c1c"
FUNDO_LOG = "#0f172a"
TEXTO_LOG = "#e2e8f0"
DESATIVADO = ("#cbd5e1", "#475569")   # (tema claro, tema escuro)

FONTE = "Segoe UI"


def escurecer(cor: str, fator: float = 0.85) -> str:
    r, g, b = (int(cor[i:i + 2], 16) for i in (1, 3, 5))
    return "#{:02x}{:02x}{:02x}".format(int(r * fator), int(g * fator), int(b * fator))


class Numero(ctk.CTkFrame):
    """Campo numérico com botões - e + (o CustomTkinter não tem spinbox)."""

    def __init__(self, master, minimo: int, maximo: int, largura: int = 52, dois_digitos: bool = False):
        super().__init__(master, fg_color="transparent")
        self.minimo, self.maximo, self.dois_digitos = minimo, maximo, dois_digitos
        self.var = tk.StringVar(value=str(minimo))
        ctk.CTkButton(self, text="−", width=28, height=28, fg_color=CINZA, hover_color=escurecer(CINZA),
                      command=lambda: self._passo(-1)).pack(side="left")
        self.entrada = ctk.CTkEntry(self, textvariable=self.var, width=largura, height=28, justify="center")
        self.entrada.pack(side="left", padx=4)
        ctk.CTkButton(self, text="+", width=28, height=28, fg_color=CINZA, hover_color=escurecer(CINZA),
                      command=lambda: self._passo(1)).pack(side="left")

    def _passo(self, d: int) -> None:
        try:
            v = int(self.var.get()) + d
        except ValueError:
            v = self.minimo
        self.set(min(self.maximo, max(self.minimo, v)))

    def set(self, v: int) -> None:
        self.var.set(f"{int(v):02d}" if self.dois_digitos else str(int(v)))

    def get(self) -> int:
        v = int(self.var.get().strip())
        if not self.minimo <= v <= self.maximo:
            raise ValueError
        return v

    def configure_estado(self, estado: str) -> None:
        for w in self.winfo_children():
            w.configure(state=estado)


class Aplicativo(ctk.CTk):
    def __init__(self) -> None:
        super().__init__()
        ctk.set_appearance_mode("system")
        ctk.set_default_color_theme("blue")

        self.title(f"{NOME_APP} - Painel de controle")
        self._posicionar_janela(980, 670)
        self.minsize(860, 600)
        icone = motor.caminho_recurso("assets", "congelapc.ico")
        if icone.exists():
            try:
                self.iconbitmap(str(icone))
            except tk.TclError:
                pass

        self.fila: queue.Queue = queue.Queue()
        self.ocupado = False
        self.status: dict | None = None
        self.config_carregada = False
        self.botoes_acao: list = []
        self.cores_botoes: dict = {}
        self.versao_embutida = motor.ler_versao(motor.motor_embutido())

        self._montar_cabecalho()
        self._montar_aviso_atualizacao()
        self._montar_abas()
        self._montar_registro()

        self.protocol("WM_DELETE_WINDOW", self._ao_fechar)
        self.after(80, self._processar_fila)
        self.log(f"{NOME_APP} {VERSAO_APP} aberto em {datetime.now():%d/%m/%Y %H:%M}.")
        self._carregar_sites()
        self.after(150, self.atualizar_status)

    # ============================================================ montagem
    def _posicionar_janela(self, largura: int, altura: int) -> None:
        """Centraliza e cabe em telas pequenas (1366x768 é comum nos laboratórios)."""
        escala = self._get_window_scaling()
        tela_l = self.winfo_screenwidth() / escala
        tela_a = self.winfo_screenheight() / escala
        largura = int(min(largura, tela_l - 20))
        altura = int(min(altura, tela_a - 110))   # barra de tarefas + barra de título
        x = int((tela_l - largura) / 2)
        y = max(0, int((tela_a - 40 - altura) / 2) - 20)
        self.geometry(f"{largura}x{altura}+{x}+{y}")

    def _fonte(self, tamanho: int = 13, negrito: bool = False) -> ctk.CTkFont:
        return ctk.CTkFont(family=FONTE, size=tamanho, weight="bold" if negrito else "normal")

    def _botao(self, pai, texto: str, cor: str, comando: Callable, altura: int = 40, acao: bool = True,
               largura: int = 250) -> ctk.CTkButton:
        b = ctk.CTkButton(pai, text=texto, fg_color=cor, hover_color=escurecer(cor), command=comando,
                          height=altura, width=largura, font=self._fonte(13, True), corner_radius=8)
        if acao:
            self.botoes_acao.append(b)
            self.cores_botoes[b] = cor
        return b

    def _montar_cabecalho(self) -> None:
        cab = self.cab = ctk.CTkFrame(self, fg_color=AZUL, corner_radius=0, height=74)
        cab.pack(fill="x")
        cab.pack_propagate(False)
        ctk.CTkLabel(cab, text=NOME_APP, text_color="white", font=self._fonte(26, True)).place(x=20, y=6)
        self.lbl_sub = ctk.CTkLabel(
            cab, text_color=AZUL_CLARO, font=self._fonte(12),
            text=f"Proteção para laboratórios escolares   •   computador: {os.environ.get('COMPUTERNAME', '?')}")
        self.lbl_sub.place(x=22, y=44)
        self.lbl_versoes = ctk.CTkLabel(cab, text="", text_color=AZUL_CLARO, font=self._fonte(11))
        self.lbl_versoes.place(relx=1.0, x=-20, y=10, anchor="ne")
        self.progresso = ctk.CTkProgressBar(cab, mode="indeterminate", width=180, height=8,
                                            progress_color="white", fg_color="#3b5bdb")
        self.lbl_trabalhando = ctk.CTkLabel(cab, text="", text_color="white", font=self._fonte(12, True))

    def _montar_aviso_atualizacao(self) -> None:
        self.aviso = ctk.CTkFrame(self, fg_color="#fef3c7", corner_radius=0)
        self.lbl_aviso = ctk.CTkLabel(self.aviso, text="", text_color="#78350f", font=self._fonte(12), anchor="w")
        self.lbl_aviso.pack(side="left", padx=16, pady=8, fill="x", expand=True)
        self.btn_atualizar_motor = self._botao(self.aviso, "Atualizar motor", "#d97706", self.atualizar_motor,
                                               altura=32, largura=160)
        self.btn_atualizar_motor.pack(side="right", padx=16, pady=6)

    def _montar_abas(self) -> None:
        self.abas = ctk.CTkTabview(self, height=380, segmented_button_selected_color=AZUL,
                                   segmented_button_selected_hover_color=escurecer(AZUL))
        self.abas.pack(fill="both", expand=True, padx=14, pady=(4, 0))
        self.abas._segmented_button.configure(font=self._fonte(13, True), height=32)
        self._aba_inicio(self.abas.add("Início"))
        self._aba_sites(self.abas.add("Sites bloqueados"))
        self._aba_config(self.abas.add("Configurações"))

    def _montar_registro(self) -> None:
        topo = ctk.CTkFrame(self, fg_color="transparent")
        topo.pack(fill="x", padx=16, pady=(6, 0))
        ctk.CTkLabel(topo, text="Registro de atividades", font=self._fonte(12, True)).pack(side="left")
        ctk.CTkButton(topo, text="Limpar", width=70, height=24, fg_color=CINZA, hover_color=escurecer(CINZA),
                      command=self._limpar_log).pack(side="right")
        self.caixa_log = ctk.CTkTextbox(self, height=110,fg_color=FUNDO_LOG, text_color=TEXTO_LOG,
                                        font=ctk.CTkFont(family="Consolas", size=12), wrap="word", corner_radius=8)
        self.caixa_log.pack(fill="x", padx=14, pady=(4, 12))
        self.caixa_log.tag_config("ok", foreground="#4ade80")
        self.caixa_log.tag_config("aviso", foreground="#facc15")
        self.caixa_log.tag_config("erro", foreground="#f87171")
        self.caixa_log.tag_config("titulo", foreground="#93c5fd")
        self.caixa_log.configure(state="disabled")

    # ---------------------------------------------------------------- Início
    def _aba_inicio(self, aba) -> None:
        aba.grid_columnconfigure(0, weight=1)
        aba.grid_rowconfigure(1, weight=1)

        self.cartao = ctk.CTkFrame(aba, fg_color=CINZA, corner_radius=12, height=96)
        self.cartao.grid(row=0, column=0, sticky="ew", padx=(6, 12), pady=(6, 8))
        self.cartao.grid_propagate(False)
        self.lbl_estado = ctk.CTkLabel(self.cartao, text="Carregando...", text_color="white",
                                       font=self._fonte(28, True), anchor="w")
        self.lbl_estado.place(x=20, y=10)
        self.lbl_estado_desc = ctk.CTkLabel(self.cartao, text="Lendo o estado do computador.", text_color="white",
                                            font=self._fonte(13), anchor="w", justify="left", wraplength=520)
        self.lbl_estado_desc.place(x=22, y=56)

        self.lista = ctk.CTkScrollableFrame(aba, corner_radius=10, label_text="Situação das proteções",
                                            label_font=self._fonte(12, True))
        self.lista.grid(row=1, column=0, sticky="nsew", padx=(6, 12), pady=(0, 6))
        self.lista.grid_columnconfigure(1, weight=1)

        lado = ctk.CTkFrame(aba, fg_color="transparent")
        lado.grid(row=0, column=1, rowspan=2, sticky="ns", padx=(0, 6), pady=6)
        self.btn_congelar = self._botao(lado, "Congelar", VERDE, self.congelar, altura=50)
        self.btn_congelar.pack(pady=(0, 8))
        self.btn_descongelar = self._botao(lado, "Descongelar (manutenção)", LARANJA, self.descongelar, altura=50)
        self.btn_descongelar.pack(pady=(0, 8))
        self.btn_restaurar = self._botao(lado, "Restaurar aluno agora", AZUL, self.restaurar)
        self.btn_restaurar.pack(pady=(0, 8))
        self._botao(lado, "Atualizar status", CINZA, self.atualizar_status, altura=36).pack(pady=(0, 8))
        self._botao(lado, "Ver registro de restauração", CINZA, self.ver_registro_restauracao, altura=34,
                    acao=False).pack(pady=(0, 12))
        self.lbl_ajuda = ctk.CTkLabel(lado, text="", font=self._fonte(12), text_color=CINZA, justify="left",
                                      wraplength=245, anchor="w")
        self.lbl_ajuda.pack(fill="x")
        self._texto_ajuda("Aluno")

    def _texto_ajuda(self, usuario: str) -> None:
        self.lbl_ajuda.configure(text=(
            f"Congelar: salva a conta {usuario} como está agora.\n\n"
            "Descongelar: para fazer mudanças na área de trabalho do aluno. Depois, congele de novo.\n\n"
            "Programas novos podem ser instalados pelo administrador a qualquer momento."))

    # ---------------------------------------------------------------- Sites
    def _aba_sites(self, aba) -> None:
        aba.grid_columnconfigure(0, weight=1)
        aba.grid_rowconfigure(2, weight=1)
        ctk.CTkLabel(aba, font=self._fonte(12), justify="left", anchor="w", wraplength=880, text=(
            "Estes sites ficam SEMPRE bloqueados (mesmo descongelado). O resto da internet fica livre para pesquisa. "
            "Conteúdo adulto já é bloqueado pelo filtro de DNS. Um site por linha; linhas com # são comentários.")
        ).grid(row=0, column=0, sticky="ew", padx=6, pady=(4, 8))

        linha = ctk.CTkFrame(aba, fg_color="transparent")
        linha.grid(row=1, column=0, sticky="ew", padx=6)
        self.ent_site = ctk.CTkEntry(linha, placeholder_text="exemplo: jogosonline.com.br", height=34, width=420)
        self.ent_site.pack(side="left")
        self.ent_site.bind("<Return>", lambda _e: self.adicionar_site())
        ctk.CTkButton(linha, text="Bloquear este site", fg_color=VERMELHO, hover_color=VERMELHO_ESCURO, height=34,
                      font=self._fonte(13, True), command=self.adicionar_site).pack(side="left", padx=10)

        self.txt_sites = ctk.CTkTextbox(aba, font=ctk.CTkFont(family="Consolas", size=13), wrap="none",
                                        undo=True, corner_radius=8)
        self.txt_sites.grid(row=2, column=0, sticky="nsew", padx=6, pady=8)

        rodape = ctk.CTkFrame(aba, fg_color="transparent")
        rodape.grid(row=3, column=0, sticky="ew", padx=6, pady=(0, 4))
        self._botao(rodape, "Salvar e aplicar", AZUL, self.salvar_sites, altura=38, largura=190).pack(side="left")
        self._botao(rodape, "Desfazer alterações", CINZA, self._carregar_sites, altura=38, largura=190,
                    acao=False).pack(side="left", padx=10)

    # ---------------------------------------------------------------- Configurações
    def _aba_config(self, aba) -> None:
        aba.grid_columnconfigure((0, 1), weight=1, uniform="c")

        g = self._grupo(aba, "Desligamento automático", 0, 0)
        self.chk_desligar = ctk.CTkCheckBox(g, text="Desligar todos os dias")
        self.chk_desligar.grid(row=1, column=0, columnspan=2, sticky="w", padx=14, pady=(2, 8))
        ctk.CTkLabel(g, text="Horário (Brasília):").grid(row=2, column=0, sticky="w", padx=14, pady=4)
        hora = ctk.CTkFrame(g, fg_color="transparent")
        hora.grid(row=2, column=1, sticky="w", pady=4)
        self.num_hora = Numero(hora, 0, 23, largura=42, dois_digitos=True)
        self.num_hora.pack(side="left")
        ctk.CTkLabel(hora, text=" : ", font=self._fonte(14, True)).pack(side="left")
        self.num_minuto = Numero(hora, 0, 59, largura=42, dois_digitos=True)
        self.num_minuto.pack(side="left")
        ctk.CTkLabel(g, text="Avisar antes (minutos):").grid(row=3, column=0, sticky="w", padx=14, pady=(4, 12))
        self.num_aviso = Numero(g, 1, 15)
        self.num_aviso.grid(row=3, column=1, sticky="w", pady=(4, 12))

        g = self._grupo(aba, "Energia", 0, 1)
        self.chk_suspensao = ctk.CTkCheckBox(g, text="Impedir suspensão e hibernação")
        self.chk_suspensao.grid(row=1, column=0, columnspan=2, sticky="w", padx=14, pady=(2, 8))
        ctk.CTkLabel(g, text="Apagar a tela após (min):").grid(row=2, column=0, sticky="w", padx=14, pady=4)
        self.num_tela = Numero(g, 0, 120)
        self.num_tela.grid(row=2, column=1, sticky="w", pady=4)
        ctk.CTkLabel(g, text=("Para economizar energia, só a tela apaga (0 = nunca). Se alguém suspender "
                              "o PC, ele acorda no horário para desligar."),
                     font=self._fonte(11), text_color=CINZA, wraplength=380, justify="left", anchor="w"
                     ).grid(row=3, column=0, columnspan=2, sticky="w", padx=14, pady=(4, 12))

        g = self._grupo(aba, "Proteção", 1, 0, colspan=2)
        self.chk_dns = ctk.CTkCheckBox(g, text="Filtro de DNS familiar (bloqueia conteúdo adulto)")
        self.chk_dns.grid(row=1, column=0, sticky="w", padx=14, pady=4)
        self.chk_terminal = ctk.CTkCheckBox(g, text="Bloquear Prompt de Comando e PowerShell para o aluno")
        self.chk_terminal.grid(row=2, column=0, sticky="w", padx=14, pady=4)
        self.chk_projetos = ctk.CTkCheckBox(g, text="Liberar a pasta C:\\Projetos para programas dos alunos")
        self.chk_projetos.grid(row=3, column=0, sticky="w", padx=14, pady=(4, 12))
        self.chk_loja = ctk.CTkCheckBox(g, text="Remover Microsoft Store, jogos e o app\n\"Microsoft 365 (Office)\" (ao instalar)")
        self.chk_loja.grid(row=1, column=1, sticky="w", padx=30, pady=4)

        rodape = ctk.CTkFrame(aba, fg_color="transparent")
        rodape.grid(row=2, column=0, columnspan=2, sticky="ew", padx=6, pady=(10, 4))
        self._botao(rodape, "Salvar e aplicar", AZUL, self.salvar_config, altura=40, largura=190).pack(side="left")
        self.btn_instalar = self._botao(rodape, "Instalar / reparar", CINZA, self.instalar, altura=40, largura=190)
        self.btn_instalar.pack(side="left", padx=10)
        self.btn_desinstalar = self._botao(rodape, "Desinstalar", VERMELHO, self.desinstalar, altura=40, largura=190)
        self.btn_desinstalar.pack(side="right")

    def _grupo(self, pai, titulo: str, linha: int, coluna: int, colspan: int = 1) -> ctk.CTkFrame:
        g = ctk.CTkFrame(pai, corner_radius=10)
        g.grid(row=linha, column=coluna, columnspan=colspan, sticky="nsew", padx=6, pady=6)
        ctk.CTkLabel(g, text=titulo, font=self._fonte(13, True)).grid(row=0, column=0, columnspan=2, sticky="w",
                                                                    padx=14, pady=(10, 4))
        return g

    # ============================================================ registro
    def log(self, texto: str, tag: str | None = None) -> None:
        """Só na thread da interface. Threads usam self._log_seguro."""
        if tag is None:
            t = texto.lstrip()
            if t.startswith("[ok]") or t.startswith("PRÓXIMOS"):
                tag = "ok"
            elif t.startswith("[aviso]") or t.startswith("[..]"):
                tag = "aviso"
            elif t.startswith("ERRO") or t.startswith("(linha"):
                tag = "erro"
        self.caixa_log.configure(state="normal")
        self.caixa_log.insert("end", texto + "\n", tag or ())
        self.caixa_log.see("end")
        self.caixa_log.configure(state="disabled")

    def _log_seguro(self, texto: str, tag: str | None = None) -> None:
        self.fila.put(("log", texto, tag))

    def _limpar_log(self) -> None:
        self.caixa_log.configure(state="normal")
        self.caixa_log.delete("1.0", "end")
        self.caixa_log.configure(state="disabled")

    def _processar_fila(self) -> None:
        try:
            while True:
                item = self.fila.get_nowait()
                if item[0] == "log":
                    self.log(item[1], item[2])
                elif item[0] == "call":
                    item[1]()
        except queue.Empty:
            pass
        self.after(80, self._processar_fila)

    # ============================================================ execução
    def _set_ocupado(self, ocupado: bool, texto: str = "") -> None:
        self.ocupado = ocupado
        if ocupado:
            self.lbl_trabalhando.configure(text=texto)
            self.lbl_trabalhando.place(relx=1.0, x=-20, y=30, anchor="ne")
            self.progresso.place(relx=1.0, x=-20, y=58, anchor="ne")
            self.progresso.start()
            self.configure(cursor="watch")
            for b in self.botoes_acao:
                self._ativar(b, False)
        else:
            self.progresso.stop()
            self.progresso.place_forget()
            self.lbl_trabalhando.place_forget()
            self.configure(cursor="")
            self._atualizar_botoes()

    def _em_segundo_plano(self, rotulo: str, trabalho: Callable[[], object],
                          ao_terminar: Callable[[object, Exception | None], None]) -> bool:
        """Roda trabalho() numa thread; ao_terminar(resultado, erro) volta na thread da interface."""
        if self.ocupado:
            messagebox.showinfo(NOME_APP, "Aguarde: outra ação ainda está em andamento.", parent=self)
            return False
        self._set_ocupado(True, rotulo)

        def corpo() -> None:
            try:
                res, err = trabalho(), None
            except Exception as e:  # noqa: BLE001 - qualquer falha vira mensagem na tela
                res, err = None, e

            def fim() -> None:
                self._set_ocupado(False)
                ao_terminar(res, err)

            self.fila.put(("call", fim))

        threading.Thread(target=corpo, daemon=True).start()
        return True

    def _motor_para_acao(self) -> tuple[Path, bool]:
        """(script, é_temporário). Instalado: sempre C:\\CongelaPC. Senão, o embutido extraído."""
        if motor.esta_instalado():
            return motor.MOTOR_INSTALADO, False
        return motor.extrair_motor(com_sites=False), True

    def acao_motor(self, titulo: str, acao: str, preparar: Callable[[], None] | None = None,
                   script: Callable[[], tuple[Path, bool]] | None = None,
                   depois: Callable[[motor.Resultado], None] | None = None) -> None:
        """Executa -Acao <acao> mostrando a saída ao vivo; ao final atualiza o status."""
        self.log("")
        self.log(f"> {titulo}", "titulo")

        def trabalho() -> motor.Resultado:
            if preparar:
                preparar()
            caminho, temporario = (script or self._motor_para_acao)()
            try:
                return motor.executar(caminho, acao, self._log_seguro)
            finally:
                if temporario:
                    motor.apagar_extracao(caminho)

        def terminou(res: motor.Resultado | None, err: Exception | None) -> None:
            if err is not None:
                msg = f"ERRO: {err}"
            elif not res.ok:
                msg = res.mensagem_erro
            else:
                msg = None
            if msg:
                for l in msg.splitlines():
                    self.log(l, "erro")
                messagebox.showerror(f"{NOME_APP} - erro", msg, parent=self)
            elif depois:
                depois(res)
            self.atualizar_status(silencioso=True)

        self._em_segundo_plano(titulo, trabalho, terminou)

    # ============================================================ status
    def atualizar_status(self, silencioso: bool = False) -> None:
        def trabalho() -> dict:
            caminho, temporario = self._motor_para_acao()
            try:
                return motor.interpretar_status(motor.executar(caminho, "StatusJson"))
            finally:
                if temporario:
                    motor.apagar_extracao(caminho)

        def terminou(st: dict | None, err: Exception | None) -> None:
            if err is not None:
                self._atualizar_versoes()
                if self._motor_desatualizado():
                    # Motor antigo não conhece a ação StatusJson: a saída é atualizar
                    self.log("O motor instalado neste PC é de uma versão antiga, que o aplicativo não consegue "
                             "ler. Clique em \"Atualizar motor\" (faixa amarela no topo).", "aviso")
                    self.lbl_estado.configure(text="MOTOR DESATUALIZADO")
                    self.lbl_estado_desc.configure(
                        text='Clique em "Atualizar motor" na faixa amarela acima. Sites e configurações são mantidos.')
                    self.cartao.configure(fg_color=LARANJA)
                    return
                self.log(f"Não foi possível ler o status: {err}", "erro")
                self.lbl_estado.configure(text="ERRO AO LER O STATUS")
                self.lbl_estado_desc.configure(text="Veja o registro de atividades abaixo.")
                self.cartao.configure(fg_color=VERMELHO)
                return
            self.status = st
            self._mostrar_status()

        if self.ocupado:
            return
        self._em_segundo_plano("Lendo o status...", trabalho, terminou)

    def _mostrar_status(self) -> None:
        st = self.status or {}
        usuario = st.get("usuario", "Aluno")
        instalado, congelado = bool(st.get("instalado")), bool(st.get("congelado"))
        if not instalado:
            self.cartao.configure(fg_color=CINZA)
            self.lbl_estado.configure(text="NÃO INSTALADO")
            self.lbl_estado_desc.configure(text='Abra a aba "Configurações" e clique em "Instalar / reparar".')
        elif congelado:
            self.cartao.configure(fg_color=VERDE)
            self.lbl_estado.configure(text="CONGELADO")
            self.lbl_estado_desc.configure(
                text=f"A conta {usuario} volta ao estado salvo toda vez que o computador liga.")
        else:
            self.cartao.configure(fg_color=LARANJA)
            self.lbl_estado.configure(text="DESCONGELADO")
            self.lbl_estado_desc.configure(text=f"Modo manutenção: as mudanças da conta {usuario} ficam salvas.")
        self._texto_ajuda(usuario)

        for w in self.lista.winfo_children():
            w.destroy()
        for i, item in enumerate(st.get("itens", [])):
            ok = item.get("ok")
            cor = VERDE if ok is True else VERMELHO if ok is False else None
            marca = "●" if ok is not None else "○"
            ctk.CTkLabel(self.lista, text=marca, text_color=cor or CINZA, font=self._fonte(14)
                         ).grid(row=i, column=0, padx=(8, 6), pady=3, sticky="w")
            ctk.CTkLabel(self.lista, text=item.get("item", ""), font=self._fonte(13), anchor="w"
                         ).grid(row=i, column=1, sticky="w", pady=3)
            kw = {"text_color": cor} if cor else {}
            ctk.CTkLabel(self.lista, text=item.get("valor", ""), font=self._fonte(13, ok is not None), anchor="e",
                         **kw).grid(row=i, column=2, sticky="e", padx=(10, 12), pady=3)

        if not self.config_carregada and st.get("config"):
            self._preencher_config(st["config"], st.get("pastaProjetos"))
        self._atualizar_versoes()
        self._atualizar_botoes()

    def _atualizar_botoes(self) -> None:
        if self.ocupado:
            return
        for b in self.botoes_acao:
            self._ativar(b, True)
        st = self.status or {}
        instalado, congelado = bool(st.get("instalado")), bool(st.get("congelado"))
        self._ativar(self.btn_congelar, instalado)
        self._ativar(self.btn_descongelar, instalado and congelado)
        self._ativar(self.btn_restaurar, instalado and congelado)
        self._ativar(self.btn_desinstalar, instalado)

    def _ativar(self, botao: ctk.CTkButton, ativo: bool) -> None:
        """Botão desativado fica cinza-claro, para não parecer clicável."""
        cor = self.cores_botoes.get(botao)
        if ativo:
            botao.configure(state="normal", fg_color=cor)
        else:
            botao.configure(state="disabled", fg_color=DESATIVADO)

    def _motor_desatualizado(self) -> bool:
        return motor.esta_instalado() and motor.versao_mais_nova(
            self.versao_embutida, motor.ler_versao(motor.MOTOR_INSTALADO))

    def _atualizar_versoes(self) -> None:
        emb = self.versao_embutida or "?"
        if motor.esta_instalado():
            inst = motor.ler_versao(motor.MOTOR_INSTALADO)
            self.lbl_versoes.configure(text=f"app {VERSAO_APP}  •  motor instalado {inst or 'antigo'}")
            if motor.versao_mais_nova(self.versao_embutida, inst):
                self.lbl_aviso.configure(text=(
                    f"Este aplicativo traz uma versão mais nova do motor ({emb}) do que a instalada neste PC "
                    f"({inst or 'anterior à 1.0.0'}). Sua lista de sites e suas configurações são mantidas."))
                self.aviso.pack(fill="x", after=self.cab)
                return
        else:
            self.lbl_versoes.configure(text=f"app {VERSAO_APP}  •  motor {emb} (não instalado)")
        self.aviso.pack_forget()

    # ============================================================ configurações
    def _preencher_config(self, c: dict, pasta_projetos: str | None) -> None:
        def marcar(chk, v) -> None:
            chk.select() if v else chk.deselect()

        marcar(self.chk_desligar, c.get("DesligamentoAtivo", True))
        h, m = (str(c.get("HoraDesligar", "14:30")).split(":") + ["0"])[:2]
        self.num_hora.set(int(h) if h.isdigit() else 14)
        self.num_minuto.set(int(m) if m.isdigit() else 30)
        self.num_aviso.set(int(c.get("AvisoMinutos", 2)))
        marcar(self.chk_suspensao, c.get("BloquearSuspensao", True))
        self.num_tela.set(int(c.get("MinutosDesligarTela", 10)))
        marcar(self.chk_dns, c.get("FiltroDNS", True))
        marcar(self.chk_terminal, c.get("BloquearTerminal", True))
        marcar(self.chk_projetos, c.get("LiberarPastaProjetos", False))
        marcar(self.chk_loja, c.get("RemoverLojaEJogos", True))
        if pasta_projetos:
            self.chk_projetos.configure(text=f"Liberar a pasta {pasta_projetos} para programas dos alunos")
        self.config_carregada = True

    def _ler_config_da_tela(self) -> dict | None:
        try:
            hora, minuto = self.num_hora.get(), self.num_minuto.get()
        except ValueError:
            messagebox.showwarning(NOME_APP, "Horário inválido. Use hora de 0 a 23 e minuto de 0 a 59.", parent=self)
            return None
        try:
            aviso = self.num_aviso.get()
        except ValueError:
            messagebox.showwarning(NOME_APP, "O aviso antes de desligar deve ser de 1 a 15 minutos.", parent=self)
            return None
        try:
            tela = self.num_tela.get()
        except ValueError:
            messagebox.showwarning(NOME_APP, "O tempo para apagar a tela deve ser de 0 a 120 minutos.", parent=self)
            return None
        return {
            "DesligamentoAtivo": bool(self.chk_desligar.get()),
            "HoraDesligar": f"{hora:02d}:{minuto:02d}",
            "AvisoMinutos": aviso,
            "BloquearTerminal": bool(self.chk_terminal.get()),
            "RemoverLojaEJogos": bool(self.chk_loja.get()),
            "LiberarPastaProjetos": bool(self.chk_projetos.get()),
            "FiltroDNS": bool(self.chk_dns.get()),
            "BloquearSuspensao": bool(self.chk_suspensao.get()),
            "MinutosDesligarTela": tela,
        }

    # ============================================================ ações
    def congelar(self) -> None:
        u = (self.status or {}).get("usuario", "Aluno")
        if messagebox.askyesno("Congelar", (f"Antes de congelar, a conta {u} precisa estar com a área de trabalho "
                                            "pronta e deslogada.\n\nCongelar agora?"), parent=self):
            self.acao_motor("Congelar", "Congelar")

    def descongelar(self) -> None:
        self.acao_motor("Descongelar", "Descongelar")

    def restaurar(self) -> None:
        def depois(_r) -> None:
            linhas = motor.ultimas_linhas_restauracao(4)
            for l in linhas:
                self.log(l)
            self.log("[ok] Restauração terminada (detalhes acima, do registro de restauração).")

        self.acao_motor("Restaurar aluno", "Restaurar", depois=depois)

    def ver_registro_restauracao(self) -> None:
        self.log("")
        self.log("> Últimas linhas do registro de restauração:", "titulo")
        try:
            linhas = motor.ultimas_linhas_restauracao(15)
        except OSError as e:
            self.log(f"ERRO: não foi possível ler o registro: {e}")
            return
        if not linhas:
            self.log("(ainda não há registro)")
        for l in linhas:
            self.log(l, "erro" if "ERRO" in l else None)

    def salvar_config(self) -> None:
        if not motor.esta_instalado():
            messagebox.showwarning(NOME_APP, 'Clique em "Instalar / reparar" primeiro.', parent=self)
            return
        valores = self._ler_config_da_tela()
        if valores is None:
            return
        self.acao_motor("Salvar configurações", "AplicarConfig", preparar=lambda: motor.gravar_config(valores))

    def instalar(self) -> None:
        valores = self._ler_config_da_tela()
        if valores is None:
            return
        if not messagebox.askyesno("Instalar / reparar", (
                "Instalar (ou reparar) o CongelaPC neste computador com as configurações desta aba?\n\n"
                "Pode levar alguns minutos. Não desligue o PC durante a instalação."), parent=self):
            return

        def script() -> tuple[Path, bool]:
            if not motor.esta_instalado():
                return motor.extrair_motor(com_sites=True), True
            if self._motor_desatualizado():
                # Reparar com o motor embutido (mais novo); sem a lista, para manter a do PC
                return motor.extrair_motor(com_sites=False), True
            return motor.MOTOR_INSTALADO, False

        def depois(_r) -> None:
            self.config_carregada = False
            self._carregar_sites()

        self.acao_motor("Instalar / reparar (pode levar alguns minutos)", "Instalar",
                        preparar=lambda: motor.gravar_config(valores), script=script, depois=depois)

    def atualizar_motor(self) -> None:
        if not messagebox.askyesno("Atualizar motor", (
                f"Atualizar o motor deste PC para a versão {self.versao_embutida}?\n\n"
                "O CongelaPC será reinstalado por cima (pode levar alguns minutos). "
                "A lista de sites, as configurações e o estado congelado são mantidos."), parent=self):
            return

        def depois(_r) -> None:
            self.config_carregada = False

        # Só o .ps1, sem a lista de sites: o motor mantém a lista que já está em C:\CongelaPC
        self.acao_motor("Atualizar motor", "Instalar", script=lambda: (motor.extrair_motor(com_sites=False), True),
                        depois=depois)

    def desinstalar(self) -> None:
        if messagebox.askyesno("Desinstalar", "Remover todas as proteções deste computador?",
                               icon="warning", parent=self) and \
           messagebox.askyesno("Desinstalar", ("Tem certeza? O aluno volta a ter acesso livre a programas, sites e "
                                               "configurações até você instalar de novo."),
                               icon="warning", default="no", parent=self):
            self.acao_motor("Desinstalar", "Desinstalar")

    # ---------------------------------------------------------------- sites
    def _carregar_sites(self) -> None:
        try:
            texto = motor.ler_sites()
        except OSError as e:
            self.log(f"ERRO: não foi possível ler a lista de sites: {e}")
            return
        self.txt_sites.delete("1.0", "end")
        self.txt_sites.insert("1.0", texto.rstrip("\n"))

    def adicionar_site(self) -> None:
        novo = motor.normalizar_site(self.ent_site.get())
        if not novo:
            return
        if not re.fullmatch(r"[A-Za-z0-9.\-]+(/\S*)?", novo) or "." not in novo.split("/")[0]:
            messagebox.showwarning(NOME_APP, f'"{novo}" não parece um endereço de site (ex.: jogos.com.br).',
                                   parent=self)
            return
        self.txt_sites.insert("end", f"\n{novo}")
        self.txt_sites.see("end")
        self.ent_site.delete(0, "end")
        self.log(f"Adicionado à lista: {novo} (clique em 'Salvar e aplicar')")

    def salvar_sites(self) -> None:
        if not motor.esta_instalado():
            messagebox.showwarning(NOME_APP, 'Instale o CongelaPC primeiro (aba "Configurações").', parent=self)
            return
        texto = self.txt_sites.get("1.0", "end")
        self.acao_motor("Salvar sites bloqueados", "AplicarSites", preparar=lambda: motor.gravar_sites(texto))

    # ============================================================ fechar
    def _ao_fechar(self) -> None:
        if self.ocupado:
            messagebox.showwarning(NOME_APP, ("Uma ação ainda está em andamento. Aguarde terminar antes de fechar, "
                                              "para não deixar a configuração pela metade."), parent=self)
            return
        self.destroy()
