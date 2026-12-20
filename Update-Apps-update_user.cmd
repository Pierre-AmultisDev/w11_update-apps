@ECHO OFF
REM Alle gevonden updates in je EIGEN gebruikersaccount, per app bevestigen.
REM Start dit bestand NORMAAL (dubbelklik), dus NIET als administrator.
REM Log: Update-Apps_user.log
REM Ga naar de map waar dit .cmd-bestand staat
REM pushd werkt ook met netwerkpaden en wisselt zo nodig van schijf
PUSHD "%~dp0"

powershell -ExecutionPolicy Bypass -File "%~dp0Update-Apps.ps1" -Update -AllowNonAdmin

POPD
PAUSE
