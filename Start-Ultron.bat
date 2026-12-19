@echo off
rem ============================================================
rem  Ultron portabel - Startdatei (Doppelklick genuegt)
rem  Nichts davon braucht Installation oder Administratorrechte.
rem ============================================================
setlocal
cd /d "%~dp0"
title Ultron

rem --- Alles bleibt in diesem Ordner (Einstellungen, Stimmprofil, Logs, Modelle) ---
set "OPENJARVIS_HOME=%~dp0daten"
set "HF_HOME=%~dp0modelle"
set "HF_HUB_OFFLINE=1"
set "PYTHONUTF8=1"
set "PATH=%~dp0python;%~dp0python\Scripts;%PATH%"
set "PORT=8000"

if not exist "python\python.exe" (
  echo FEHLER: Der Ordner "python" fehlt. Bitte das ganze Paket entpacken, nicht nur die Startdatei.
  pause
  exit /b 1
)

if not exist "daten" mkdir "daten"

rem --- Beim ersten Start: Schluesseldatei anlegen und zum Ausfuellen oeffnen ---
if not exist "daten\cloud-keys.env" (
  copy "Einstellungen-Beispiel.env" "daten\cloud-keys.env" >nul
  echo Beim ersten Start musst du deinen kostenlosen NVIDIA-Schluessel eintragen.
  echo Es oeffnet sich gleich der Editor. Zeile NVIDIA_API_KEY= ausfuellen, speichern, Editor schliessen.
  echo.
  pause
  notepad "daten\cloud-keys.env"
)

rem --- Einstellungen aus der Datei als Umgebungsvariablen laden ---
rem (nur Zeilen der Form NAME=Wert mit nicht leerem Wert, Kommentare mit # werden ignoriert)
for /f "tokens=1* delims==" %%A in ('findstr /r "^[A-Za-z_][A-Za-z0-9_]*=." "daten\cloud-keys.env"') do set "%%A=%%B"

rem --- Anbieter und Engine (Standard: NVIDIA, kostenlos) ---
if not defined ULTRON_PROVIDER set "ULTRON_PROVIDER=nvidia"
set "ENGINE=cloud"
if /i "%ULTRON_PROVIDER%"=="nvidia" set "ENGINE=nim"

if /i "%ULTRON_PROVIDER%"=="nvidia" if not defined NVIDIA_API_KEY (
  echo Es ist noch kein NVIDIA_API_KEY eingetragen. Der Editor oeffnet sich jetzt.
  echo Schluessel eintragen, speichern, Editor schliessen, dann Start-Ultron.bat neu starten.
  notepad "daten\cloud-keys.env"
  exit /b 1
)

echo Starte Ultron-Server (Anbieter: %ULTRON_PROVIDER%, Engine: %ENGINE%) ...
echo Dieses Fenster nicht schliessen, solange du Ultron benutzt.
start "Ultron-Server" cmd /k ""%~dp0python\python.exe" -m ultron.cli serve -e %ENGINE% --port %PORT%"

rem --- Warten, bis der Server antwortet, dann Browser oeffnen ---
where curl >nul 2>&1
if errorlevel 1 (
  timeout /t 25 /nobreak >nul
  goto ready
)
set /a tries=0
:wait
curl -fs "http://127.0.0.1:%PORT%/health" >nul 2>&1
if not errorlevel 1 goto ready
set /a tries+=1
if %tries% geq 60 goto fail
timeout /t 2 /nobreak >nul
goto wait

:ready
start "" "http://127.0.0.1:%PORT%/ultron"
echo.
echo Ultron laeuft: http://127.0.0.1:%PORT%/ultron
echo Zum Beenden das Fenster "Ultron-Server" schliessen.
timeout /t 5 /nobreak >nul
exit /b 0

:fail
echo.
echo Der Server ist nach 2 Minuten nicht bereit. Schau in das Fenster "Ultron-Server",
echo dort steht die Fehlermeldung. Schick sie mir gern.
pause
exit /b 1
