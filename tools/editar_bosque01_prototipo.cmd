@echo off
rem Bosque 01 de la demo (Bosque01Prototipo01) en el EDITOR de Godot, para el ajuste fino. Doble clic y ya.
rem La primera vez hornea el nivel (un minuto o asi): escribe mundo\datos_nivel\Nivel_Bosque01Prototipo01.tscn con el suelo (GridMap), los arboles
rem del borde, el decorado y los marcadores (braseros, goblins, salida). Desde entonces el juego abre ESE archivo: lo que se toque ahi y se guarde
rem (Ctrl+S) es lo que se juega, tambien dentro de la ruta de la demo. Las veces siguientes solo abre el editor: no pisa nada.
rem Los puzles, las zonas, la camara y los focos de hierba siguen en mundo\datos_nivel\mapas\Bosque01Prototipo01.txt.
rem Para volver al nivel sin retocar: borrar (o apartar) Nivel_Bosque01Prototipo01.tscn. Para jugarlo: tools\probar_bosque01_prototipo.cmd.
rem Hornear en este PC, con los packs de arte puestos (arte\pure_nature, stylescape, lostcave, fantasy_env): si faltan, faltaran sus piezas.
setlocal
set "RAIZ=%~dp0.."
set "GODOT=%GODOT_EXE%"
if "%GODOT%"=="" if exist "%~dp0godot_local.txt" set /p GODOT=<"%~dp0godot_local.txt"
if not exist "%GODOT%" set "GODOT=%~dp0Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT%" goto sin_godot
set "NIVEL=%RAIZ%\mundo\datos_nivel\Nivel_Bosque01Prototipo01.tscn"
if exist "%NIVEL%" goto abrir
if not exist "%RAIZ%\arte\pure_nature\piezas" goto sin_arte
if not exist "%RAIZ%\arte\stylescape\piezas" goto sin_arte
echo Horneando el Bosque 01 para poder editarlo (solo la primera vez)...
"%GODOT%" --headless --path "%RAIZ%" --script res://herramientas/generador_mapas/hornear_generado.gd -- Bosque01Prototipo01
if not exist "%NIVEL%" goto sin_nivel
:abrir
start "" "%GODOT%" --path "%RAIZ%" -e res://mundo/datos_nivel/Nivel_Bosque01Prototipo01.tscn
exit /b 0
:sin_godot
echo No se encuentra Godot. Revisa tools\godot_local.txt
pause
exit /b 1
:sin_arte
echo Falta arte\pure_nature\piezas o arte\stylescape\piezas: el nivel se hornearia sin sus arboles o sus muros. No se ha horneado nada.
pause
exit /b 1
:sin_nivel
echo No se ha podido hornear el nivel: mira el error de arriba.
pause
exit /b 1
