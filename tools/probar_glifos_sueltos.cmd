@echo off
rem 30/12/2026 - Glifos sueltos: toque con apoyo, toque con Buscar, toque con Rebote y Muro o Haz + Suelo. 1, 2 y 3: hechizos de la prueba. AvPag y RePag cambian de prueba, Insertar compara AHORA y ANTES, Fin lo hace solo, F5 reinicia, Intro pone el veredicto.
rem Prueba: godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_pt_hechizos.gd
setlocal
set "RAIZ=%~dp0.."
set "GODOT=%GODOT_EXE%"
if "%GODOT%"=="" set /p GODOT=<"%~dp0godot_local.txt"
if not exist "%GODOT%" set "GODOT=%~dp0Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT%" (echo No se encuentra Godot. Revisa tools\godot_local.txt & pause & exit /b 1)
"%GODOT%" --path "%RAIZ%" res://escenas/PruebaPtHechizos.tscn -- solo=toque,toque_buscar,toque_rebote,fila
