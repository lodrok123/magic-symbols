@echo off
rem matriz_dominio_puzles.cmd - ¿se resuelve el puzle con UN solo hechizo repetido? (22/12/2026)
rem Uso:  tools\matriz_dominio_puzles.cmd <plantilla>... [+etapa=cueva|b1|b2|b3|ruinas1] [+tope=240] [+max_glifos=3] [+recetas=a;b] [+archivo=lista.txt]
rem       tools\matriz_dominio_puzles.cmd todas +etapa=b1
rem Salida en output\matriz_dominio\ (resumen_<etapa>.md, matriz_<etapa>.csv, matriz_ancha_<etapa>.csv, resultados_<etapa>.json). Opciones completas: cabecera de herramientas\matriz_dominio_puzles.gd
setlocal EnableExtensions DisableDelayedExpansion
set "GODOT=%GODOT_EXE%"
if not exist "%GODOT%" set "GODOT="
if not defined GODOT if exist "%~dp0godot_local.txt" set /p "GODOT="<"%~dp0godot_local.txt"
set "GODOT=%GODOT:"=%"
if not exist "%GODOT%" set "GODOT=%~dp0Godot_v4.7.2-stable_win64.exe"
"%GODOT%" --headless --fixed-fps 30 --path "%~dp0.." --script res://herramientas/matriz_dominio_puzles.gd -- %*
