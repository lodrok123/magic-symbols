@echo off
rem Abre el editor de grafos del generador de mapas con un nivel ya montado. Uso: GRAFOS.cmd [Nivel] [original]
rem Si hay un concepto guardado en Resultados\conceptos abre ese; con "original" detras, el nivel del juego.
rem Antes de abrir guarda una copia del mapa en Resultados\copias_mapas, por si al exportar se pierde algo hecho a mano.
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
set "NIVEL=%~1"
if not defined NIVEL (
	echo Niveles de la demo:
	echo    Cueva_Terrafina   tiene grafo
	echo    BosqueProto01     solo mapa, sin grafo
	echo    BosqueProto02     solo mapa, sin grafo
	echo    BosqueCabana      solo mapa, sin grafo
	echo MonteSumicio y PtCanouroJefe estan hechos a mano: el generador no los abre.
	echo.
	set /p "NIVEL=Nivel [Cueva_Terrafina]: "
)
if not defined NIVEL set "NIVEL=Cueva_Terrafina"
set "MAPA=mundo\datos_nivel\mapas\%NIVEL%.txt"
if not exist "%MAPA%" (
	echo No existe %MAPA%
	pause
	exit /b 1
)
if not exist "Resultados\copias_mapas" mkdir "Resultados\copias_mapas"
set "N=1"
for /l %%i in (1,1,99) do if exist "Resultados\copias_mapas\%NIVEL%_%%i.txt" set /a N=%%i+1
copy /y "%MAPA%" "Resultados\copias_mapas\%NIVEL%_%N%.txt" > nul
set "N="
echo Copia guardada en Resultados\copias_mapas
"%GODOT_GEN%" --path "%CD%" res://herramientas/generador_mapas/AbrirNivel.tscn -- %NIVEL% %~2
endlocal
