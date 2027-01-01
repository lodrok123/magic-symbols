@echo off
rem medir_combinaciones.cmd - que hace cada combinacion de hechizos: la mide sin ventana y la resume (MS-1024, 31/12/2026).
rem Uso:  tools\medir_combinaciones.cmd [elemento=fuego] [glifos=3] [muestra=6] [salida=C:\ruta\medicion.json] [modo=resumen]
rem       tools\medir_combinaciones.cmd muestra=6          prueba rapida (menos de un minuto)
rem       tools\medir_combinaciones.cmd                    todo (unos 12 a 15 minutos, estimado)
rem La salida va fuera del repo (user://medir_combinaciones). Para volver a resumir sin medir: python herramientas\analizar_combinaciones.py inertes
rem Modos del resumen y opciones: cabeceras de herramientas\analizar_combinaciones.py y herramientas\medir_combinaciones.gd
setlocal EnableExtensions DisableDelayedExpansion
set "GODOT=%GODOT_EXE%"
if not exist "%GODOT%" set "GODOT="
if not defined GODOT if exist "%~dp0godot_local.txt" set /p "GODOT="<"%~dp0godot_local.txt"
set "GODOT=%GODOT:"=%"
if not exist "%GODOT%" set "GODOT=%~dp0Godot_v4.7.2-stable_win64.exe"
rem La marca viaja dentro del json: el resumen no lee una medicion anterior si esta no llego a escribirse.
set "MS_MEDICION_MARCA=%RANDOM%-%RANDOM%-%RANDOM%"
"%GODOT%" --headless --fixed-fps 30 --path "%~dp0.." --script res://herramientas/medir_combinaciones.gd -- %*
if errorlevel 1 exit /b 1
python "%~dp0..\herramientas\analizar_combinaciones.py" %*
