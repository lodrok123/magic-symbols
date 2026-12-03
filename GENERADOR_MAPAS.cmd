@echo off
rem Abre el generador de mapas (la herramienta visual). Nada se escribe en el proyecto hasta pulsar Exportar a Godot.
rem Usa el Godot de tools\godot_local.txt (ruta en una linea) y, si no existe, tools\Godot_v4.7.2-stable_win64.exe.
setlocal
cd /d "%~dp0"
set "GODOT_GEN="
if exist "tools\godot_local.txt" set /p GODOT_GEN=<"tools\godot_local.txt"
if defined GODOT_GEN if not exist "%GODOT_GEN%" set "GODOT_GEN="
if not defined GODOT_GEN set "GODOT_GEN=%~dp0tools\Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT_GEN%" (
	echo No encuentro Godot. Pon su ruta en tools\godot_local.txt o deja tools\Godot_v4.7.2-stable_win64.exe.
	pause
	exit /b 1
)
"%GODOT_GEN%" --path "%CD%" res://herramientas/generador_mapas/GeneradorMapas.tscn %*
endlocal
