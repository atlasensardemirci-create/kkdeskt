@echo off
rem KKdeskt kurulumu: kurulum betigini GitHub'dan indirip calistirir.
set "PS1=%TEMP%\kkdeskt-kur.ps1"
powershell -NoProfile -ExecutionPolicy Bypass -Command "[Net.ServicePointManager]::SecurityProtocol='Tls12'; Invoke-WebRequest -UseBasicParsing -Uri 'https://raw.githubusercontent.com/atlasensardemirci-create/kkdeskt/master/kkdeskt/kurulum/kkdeskt-kur.ps1' -OutFile '%PS1%'"
if errorlevel 1 (
  echo Kurulum betigi indirilemedi. Internet baglantisini kontrol edin.
  pause
  exit /b 1
)
powershell -NoProfile -ExecutionPolicy Bypass -File "%PS1%"
