@echo off
rem Secuencia de prueba del cofre legendario (6/12/2026): la sala real (C6 de PruebaCueva), jugadora junto al cofre, HUD y control normales.
rem   WASD mover - E abre el cofre - F6 rearma y repite - F7 pausa al final si/no - F8 anticipacion si/no - Esc salta (desde la 2.a vez)
rem   No guarda nada: la partida nace vacia y esta escena no tiene puntos de guardado.
setlocal EnableExtensions DisableDelayedExpansion
set "GODOT=%GODOT_EXE%"
if not defined GODOT if exist "%~dp0godot_local.txt" set /p "GODOT="<"%~dp0godot_local.txt"
if not defined GODOT set "GODOT=%~dp0Godot_v4.7.2-stable_win64.exe"
set "GODOT=%GODOT:"=%"
if not exist "%GODOT%" (
    echo No se encuentra Godot. Revisa tools\godot_local.txt.
    pause
    exit /b 1
)
"%GODOT%" --path "%~dp0.." res://escenas/ProbarCofreLegendario.tscn
