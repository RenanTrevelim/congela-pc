@echo off
net session >nul 2>&1
if %errorlevel% neq 0 (
    echo.
    echo  Clique com o botao direito neste arquivo e escolha
    echo  "Executar como administrador".
    echo.
    pause
    exit /b
)
if not exist "%~dp0CongelaPC.ps1" (
    echo.
    echo  ERRO: o arquivo CongelaPC.ps1 nao esta nesta pasta:
    echo  %~dp0
    echo  Confira se ele nao virou "CongelaPC.ps1.txt".
    echo.
    pause
    exit /b
)
set ACAO=Painel
if /i "%~1"=="menu" set ACAO=Menu
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0CongelaPC.ps1" -Acao %ACAO%
if %errorlevel% neq 0 (
    echo.
    echo  ------------------------------------------------------------
    echo  Aconteceu um erro. Tire uma foto desta tela antes de fechar.
    echo  ------------------------------------------------------------
    pause
)
