@ECHO OFF
REM Kijkmodus: toont de beschikbare updates en schrijft ze naar een lijst. Er wordt niets geinstalleerd.
REM   Normaal gestart       -> apps_user.txt  en Update-Apps_user.log
REM   Als administrator     -> apps_admin.txt en Update-Apps_admin.log
REM Ga naar de map waar dit .cmd-bestand staat (ook als het als administrator start in C:\Windows\System32)
REM pushd werkt ook met netwerkpaden en wisselt zo nodig van schijf
PUSHD "%~dp0"

powershell -ExecutionPolicy Bypass -File "%~dp0Update-Apps.ps1" -ExportList "%~dp0apps.txt"

POPD
PAUSE
