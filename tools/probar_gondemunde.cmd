@echo off
rem Gondemunde con sus subniveles (22/12/2026): las cuatro casas del barrio, la Prision Moura y la Torre de Hedra.
rem   tools\probar_gondemunde.cmd            Gondemunde desde la entrada, solo con fuego (el agua esta en la quinta celda)
rem   tools\probar_gondemunde.cmd prision    directo a la Prision Moura, ya con agua (tambien: casas, bodega, lavadoiro, lagar, torre)
rem   Las partidas de esta prueba van a una carpeta aparte.
setlocal EnableExtensions DisableDelayedExpansion
set "GODOT=%GODOT_EXE%"
if not defined GODOT if exist "%~dp0godot_local.txt" set /p "GODOT="<"%~dp0godot_local.txt"
set "GODOT=%GODOT:"=%"
if not exist "%GODOT%" (
    echo No se encuentra Godot. Revisa tools\godot_local.txt.
    pause
    exit /b 1
)
"%GODOT%" --path "%~dp0.." --script res://herramientas/jugar_gondemunde.gd -- %1
