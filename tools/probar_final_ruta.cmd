@echo off
rem El final de la ruta (21/12/2026): arranca en la Cueva del Canouro. Vence al jefe (antorchas y motes de luz), sal por el porton del norte a Ruinas 01 (Gondemunde),
rem   sube por el patio hasta la salida al transito y camina hasta el borde de la cienaga: alli sale «Fin de la demo». Todos los viajes son los de la ruta de verdad.
rem   Ruinas 02 aun no existe: la ruta va de Ruinas 01 directa al transito. Para probar solo el transito: res://escenas/PruebaTransitoPantano.tscn.
setlocal EnableExtensions DisableDelayedExpansion
set "GODOT=%GODOT_EXE%"
if not defined GODOT if exist "%~dp0godot_local.txt" set /p "GODOT="<"%~dp0godot_local.txt"
set "GODOT=%GODOT:"=%"
if not exist "%GODOT%" (
    echo No se encuentra Godot. Revisa tools\godot_local.txt.
    pause
    exit /b 1
)
"%GODOT%" --path "%~dp0.." res://escenas/PruebaPtCanouroJefe.tscn
