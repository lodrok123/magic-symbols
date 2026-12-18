@echo off
rem pruebas_rapidas.cmd - la bateria RAPIDA (plan de optimizacion, fase 1; 13/12/2026): menos de 10 minutos, para pasarla antes de cada commit.
rem Corre, en este orden, las pruebas de tools\pruebas_rapidas.txt: primero prueba_compila (todos los scripts compilan) y despues
rem las de nucleo, hechizos, agua y generador que en la bateria completa salieron BIEN y tardan poco.
rem Uso, desde la raiz del repo (o doble clic):   tools\pruebas_rapidas.cmd
rem Sale con 0 si todo va BIEN y con 1 si alguna prueba sale MAL o SIN RESULTADO. Las de tools\pruebas_cuarentena.txt no cuentan.
rem La bateria completa sigue siendo tools\pruebas.cmd (horas).
setlocal EnableDelayedExpansion
cd /d "%~dp0.."
set GODOT=
if exist tools\godot_local.txt set /p GODOT=<tools\godot_local.txt
set "GODOT=!GODOT:"=!"
if not exist "!GODOT!" if exist "%~dp0Godot_v4.7.2-stable_win64.exe" set "GODOT=%~dp0Godot_v4.7.2-stable_win64.exe"
if not exist "!GODOT!" (
  echo No encuentro Godot. Escribe su ruta en tools\godot_local.txt o ejecuta antes tools\pruebas.cmd.
  pause
  exit /b 2
)
for %%G in ("!GODOT!") do set "GODOT=%%~sG"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0resumen_prueba.ps1" -Godot "!GODOT!" -Lista "%~dp0pruebas_rapidas.txt" -TimeoutS 300
set "CODIGO=!ERRORLEVEL!"
if "%~1"=="" pause
endlocal & exit /b %CODIGO%
