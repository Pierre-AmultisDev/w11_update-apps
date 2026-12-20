@ECHO OFF
REM Alleen de apps uit apps-to-update-user.txt, voor apps die in je EIGEN gebruikersaccount zijn geinstalleerd.
REM Start dit bestand NORMAAL (dubbelklik), dus NIET als administrator.
REM Log: Update-Apps_user.log
REM Ga naar de map waar dit .cmd-bestand staat
PUSHD "%~dp0"

powershell -ExecutionPolicy Bypass -File "%~dp0Update-Apps.ps1" -Update -AllowNonAdmin -ImportList "%~dp0apps-to-update_user.txt"

POPD
PAUSE
