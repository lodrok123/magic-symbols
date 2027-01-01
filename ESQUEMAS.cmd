@echo off
rem Esquema principal de cada nivel: se edita el texto, se comprueba, se dibuja y, si quieres, se abre el generador.
rem Uso: ESQUEMAS.cmd [NombreDelNivel]. Usa el Godot de tools\godot_local.txt o tools\Godot_v4.7.2-stable_win64.exe.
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
set "DIR_ESQ=herramientas\generador_mapas\esqueletos"
set "NIVEL=%~1"
if not defined NIVEL (
	echo Esquemas que hay:
	for %%f in ("%DIR_ESQ%\*.txt") do echo    %%~nf
	echo.
	echo Ruta de la demo: Cueva_Terrafina, Bosque01Prototipo01, BosqueProto02, PuestoLeonardo, CuevaCanouro, MonteSumicio
	set /p "NIVEL=Nivel (uno de la lista o un nombre nuevo, sin espacios) [Cueva_Terrafina]: "
)
if not defined NIVEL set "NIVEL=Cueva_Terrafina"
set "ARCHIVO=%DIR_ESQ%\%NIVEL%.txt"
if not exist "%ARCHIVO%" (
	echo ; esqueleto %NIVEL%
	echo ; estilo bosque
	echo ; trae fuego+flecha
	echo ; ruta 75
	echo inicio  "Entrada"
	echo tramo   75
	echo salida  "Salida"
	echo ramales 2
) > "%ARCHIVO%"
echo.
echo Edita el esquema, guarda y cierra el Bloc de notas para dibujarlo.
start /wait notepad "%ARCHIVO%"
if exist "docs\esqueletos\%NIVEL%.png" del "docs\esqueletos\%NIVEL%.png"
"%GODOT_GEN%" --path "%CD%" --script res://herramientas/diagrama_esqueleto.gd -- %NIVEL% > "%TEMP%\esquema.log" 2>&1
findstr /b "OK AVISO ERROR FALLO" "%TEMP%\esquema.log"
if exist "docs\esqueletos\%NIVEL%.png" (
	start "" "docs\esqueletos\%NIVEL%.png"
) else (
	echo No se ha podido dibujar. El registro completo esta en %TEMP%\esquema.log
)
echo.
set "ABRIR=n"
set /p "ABRIR=Abrir el generador de mapas? En el, pulsa 'Abrir esqueleto...' (s/n) [n]: "
if /i "%ABRIR%"=="s" "%GODOT_GEN%" --path "%CD%" res://herramientas/generador_mapas/GeneradorMapas.tscn
endlocal
