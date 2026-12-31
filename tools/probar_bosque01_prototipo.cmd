@echo off
rem 17/12/2026, rehecho el 31/12/2026 - PROTOTIPO del Bosque 01: se entra con fuego, flecha, haz y muro (los dos ultimos, de la cueva; 3 huecos) y la laxe da el rebote a mitad.
rem En la RUTA de la demo desde el 31/12/2026. Si existe mundo\datos_nivel\Nivel_Bosque01Prototipo01.tscn (lo crea tools\editar_bosque01_prototipo.cmd), abre ese; si no, las letras.
rem Se regenera con crear_bosque01_prototipo.gd, salvo que alguien lo hornee: entonces el exportador se niega (no pisa el ajuste a mano).
rem Prueba: godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_bosque01_prototipo.gd
setlocal
set "RAIZ=%~dp0.."
set "GODOT=%GODOT_EXE%"
if "%GODOT%"=="" set /p GODOT=<"%~dp0godot_local.txt"
if not exist "%GODOT%" set "GODOT=%~dp0Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT%" (echo No se encuentra Godot. Revisa tools\godot_local.txt & pause & exit /b 1)
if not exist "%RAIZ%\escenas\PruebaBosque01Prototipo01.tscn" (echo Falta el nivel: ejecuta herramientas\crear_bosque01_prototipo.gd & pause & exit /b 1)
"%GODOT%" --path "%RAIZ%" res://escenas/PruebaBosque01Prototipo01.tscn
