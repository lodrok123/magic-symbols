@echo off
rem Gondemunde con sus subniveles (22/12/2026): las ocho casas del barrio, la Prision Moura y la Torre de Hedra.
rem   tools\probar_gondemunde.cmd            Gondemunde desde la entrada, con fuego y agua (el agua se gana antes, en Monte Sumicio)
rem   tools\probar_gondemunde.cmd prision    directo a la Prision Moura (tambien: casas, bodega, lavadoiro, lagar, barca, forja, carbonera, aljibero, pilas, cebo, torre, tomas, ladera, terrazas; portillo = en el barrio, delante de la puerta de La ladera)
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
