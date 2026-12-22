@echo off
rem pruebas_ruta.cmd - la ruta de la demo de un vistazo (21/12/2026): pasa herramientas\prueba_nivel_ruta.gd por cada nivel de Niveles.RUTA_DEMO, de uno en uno,
rem y deja una tabla (nivel, OK o fallos, segundos, primer fallo) por pantalla y en output\pruebas_ruta\<fecha>.md.
rem Uso, desde la raiz del repo (o doble clic):   tools\pruebas_ruta.cmd [Nivel ...] [--tope S] [--sin-camino] [--lista]
rem Godot: la variable GODOT_EXE, o tools\godot_local.txt, o tools\Godot_v4.7.2-stable_win64.exe (lo resuelve herramientas\pruebas_ruta.py).
rem Sale con 0 si todos van OK y con 1 si algun nivel falla, se cuelga o no da resultado.
setlocal EnableExtensions
cd /d "%~dp0.."
set "PY=python"
where python >nul 2>nul || set "PY=py"
%PY% herramientas\pruebas_ruta.py %*
set "CODIGO=%ERRORLEVEL%"
if "%~1"=="" pause
endlocal & exit /b %CODIGO%
