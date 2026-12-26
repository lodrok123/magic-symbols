@echo off
rem medir_rendimiento_demo.cmd - mide el coste de los seis niveles de la ruta de la demo (plan de optimizacion, fase 2; 13/12/2026).
rem Abre cada nivel CON VENTANA (unos 4 minutos por nivel): no toques el raton ni el teclado mientras mide, y cierra lo que gaste CPU.
rem Deja un .json y fotos por nivel en output\rendimiento\ y al final escribe la tabla con herramientas\tabla_rendimiento.py.
rem Uso, desde la raiz del repo (o doble clic):   tools\medir_rendimiento_demo.cmd [carpeta de salida]
setlocal EnableDelayedExpansion
cd /d "%~dp0.."
set GODOT=
if exist tools\godot_local.txt set /p GODOT=<tools\godot_local.txt
set "GODOT=!GODOT:"=!"
if not exist "!GODOT!" set "GODOT=%~dp0Godot_v4.7.2-stable_win64.exe"
set "SALIDA=%~1"
if "%SALIDA%"=="" set "SALIDA=%CD%\output\rendimiento"
if not exist "%SALIDA%" mkdir "%SALIDA%"
for %%N in (TerraFina CuevaTerrafinaPrototipo01 Bosque01Prototipo01 BosqueProto02 MonteSumicio BosqueCabana) do (
  echo ===== %%N =====
  "!GODOT!" --fixed-fps 60 --resolution 1600x900 --path . -s res://herramientas/medir_rendimiento_demo.gd -- %%N "%SALIDA%" > "%SALIDA%\%%N.log" 2>&1
)
python herramientas\tabla_rendimiento.py "%SALIDA%"
endlocal
