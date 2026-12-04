@echo off
setlocal
title Manutenzione Windows
cd /d "%~dp0"

rem --- 1) Se non siamo amministratori, rilancia questo stesso file con i permessi ---
net session >nul 2>&1
if errorlevel 1 (
    echo Richiesta dei permessi di amministratore...
    powershell.exe -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)

rem --- 2) Controllo che lo script sia nella stessa cartella ---
if not exist "%~dp0Manutenzione_GUI.ps1" (
    echo.
    echo [ERRORE] Non trovo il file Manutenzione_GUI.ps1 in questa cartella:
    echo          %~dp0
    echo.
    echo  - Controlla che il .bat e il .ps1 siano nella stessa cartella.
    echo  - Se la cartella e' su un disco di rete, copiala sul Desktop e riprova.
    echo.
    pause
    exit /b 1
)

rem --- 3) Avvio dell'interfaccia grafica ---
echo Avvio dell'interfaccia grafica in corso...
echo Questa finestra si riduce a icona: NON chiuderla finche' lavori.
powershell.exe -NoProfile -ExecutionPolicy Bypass -STA -File "%~dp0Manutenzione_GUI.ps1"

if errorlevel 1 (
    echo.
    echo [ERRORE] L'interfaccia si e' chiusa per un errore.
    echo Il dettaglio e' scritto qui sopra e nel file Errore_Avvio.txt
    echo nella stessa cartella dello script.
    echo.
    pause
)
endlocal
