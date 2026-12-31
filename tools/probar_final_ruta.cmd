@echo off
rem La segunda mitad de la ruta (31/12/2026): arranca en la Cueva del Canouro (escenas\CuevaCanouro.tscn, fila 5 de docs\RUTA_DEMO.md). Vence al jefe y deja la carta:
rem   se vuelve al puesto y al Bosque 02, y de alli a Monte Sumicio; con el agua, al tomar el camino de Gondemunde sale el final de esta build. Todos los viajes son los de la ruta de verdad.
rem   Para probar solo el transito al pantano (aparcado): res://escenas/PruebaTransitoPantano.tscn.
setlocal EnableExtensions DisableDelayedExpansion
set "GODOT=%GODOT_EXE%"
if not defined GODOT if exist "%~dp0godot_local.txt" set /p "GODOT="<"%~dp0godot_local.txt"
set "GODOT=%GODOT:"=%"
if not exist "%GODOT%" (
    echo No se encuentra Godot. Revisa tools\godot_local.txt.
    pause
    exit /b 1
)
"%GODOT%" --path "%~dp0.." res://escenas/CuevaCanouro.tscn
