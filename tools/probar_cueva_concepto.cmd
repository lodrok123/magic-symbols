@echo off
rem Juega la copia de la Cueva de Terra Fina con el concepto de GRAFOS (29/12/2026). Partida aparte: no toca las de la demo.
setlocal
cd /d "%~dp0.."
set "GODOT_GEN="
if exist "tools\godot_local.txt" set /p GODOT_GEN=<"tools\godot_local.txt"
if defined GODOT_GEN if not exist "%GODOT_GEN%" set "GODOT_GEN="
if not defined GODOT_GEN set "GODOT_GEN=%CD%\tools\Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT_GEN%" (
	echo No encuentro Godot. Pon su ruta en tools\godot_local.txt o deja tools\Godot_v4.7.2-stable_win64.exe.
	pause
	exit /b 1
)
rem Los modelos del tunel (arte\tunel_custodios) hay que importarlos una vez, y otra cada vez que cambien; sin eso no se ven.
fc /b "arte\tunel_custodios\version.txt" ".godot\tunel_custodios.txt" >nul 2>&1
if errorlevel 1 (
	echo Preparando los modelos nuevos. Puede tardar unos minutos la primera vez...
	"%GODOT_GEN%" --headless --path "%CD%" --import >nul 2>&1
	if exist ".godot\imported\tc_arco.gltf-*.scn" (
		copy /y "arte\tunel_custodios\version.txt" ".godot\tunel_custodios.txt" >nul
	) else (
		echo No se han podido importar los modelos. Abre el proyecto una vez en el editor de Godot y vuelve a lanzar esto.
		pause
	)
)
"%GODOT_GEN%" --path "%CD%" res://escenas/PruebaCuevaTerrafinaConcepto01.tscn
