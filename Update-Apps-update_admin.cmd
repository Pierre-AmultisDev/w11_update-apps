@ECHO OFF
REM Alle gevonden updates, per app bevestigen. Start dit bestand ALS ADMINISTRATOR.
REM Log: Update-Apps_admin.log
REM Ga naar de map waar dit .cmd-bestand staat (ook als het als administrator start in C:\Windows\System32)
REM pushd werkt ook met netwerkpaden en wisselt zo nodig van schijf
PUSHD "%~dp0"

powershell -ExecutionPolicy Bypass -File "%~dp0Update-Apps.ps1" -Update

POPD
PAUSE
