@echo off
rem 22/12/2026 - La cornisa (Bosque 02) y El calzo (Bosque 03), en su nivel de la ruta. Al cerrar la primera ventana se abre la segunda.
rem Prueba: godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_cuestas_bosques.gd
setlocal
set "RAIZ=%~dp0.."
set "GODOT=%GODOT_EXE%"
if "%GODOT%"=="" set /p GODOT=<"%~dp0godot_local.txt"
if not exist "%GODOT%" set "GODOT=%~dp0Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT%" (echo No se encuentra Godot. Revisa tools\godot_local.txt & pause & exit /b 1)
echo 1 de 2: La cornisa. Alt+4 lleva al sitio. Cierra la ventana para pasar al calzo.
"%GODOT%" --path "%RAIZ%" res://escenas/PruebaPuzlesFisica.tscn
echo 2 de 2: El calzo. Alt+1 lleva al sitio.
"%GODOT%" --path "%RAIZ%" res://escenas/PruebaCuestasBosque03.tscn
