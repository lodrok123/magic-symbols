@echo off
rem hacer_laminas.cmd [tanda] - dibuja las laminas de una tanda desde su plano (docs\conceptos\TANDA\tanda.json). Sin nombre: salas_hondero.
rem Abre el plano en el Bloc de notas; al guardarlo y pulsar una tecla, lo dibuja y abre la carpeta. Con --ya dibuja sin preguntar. 29/12/2026.
chcp 65001 >nul
cd /d "%~dp0.."
set "TANDA=%~1"
if "%TANDA%"=="" set "TANDA=salas_hondero"
if "%TANDA%"=="--ya" set "TANDA=salas_hondero"
set "PLANO=docs\conceptos\%TANDA%\tanda.json"
if not exist "%PLANO%" python tools\tanda_puzles.py nueva "%TANDA%" "%TANDA%"
if not exist "%PLANO%" goto fin
if "%~1"=="--ya" goto dibujar
if "%~2"=="--ya" goto dibujar
start "" notepad "%PLANO%"
:dibujar_tras_guardar
echo.
echo Cambia el plano en el Bloc de notas, guarda con Ctrl+S y vuelve aqui. Para acabar, cierra esta ventana o Ctrl+C.
pause
python tools\tanda_puzles.py generar "%TANDA%"
if errorlevel 1 (
  echo.
  echo No se ha dibujado: corrige lo que dice arriba y guarda otra vez.
  goto dibujar_tras_guardar
)
start "" explorer "docs\conceptos\%TANDA%"
goto dibujar_tras_guardar
:dibujar
python tools\tanda_puzles.py generar "%TANDA%"
:fin