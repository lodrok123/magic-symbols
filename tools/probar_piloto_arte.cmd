@echo off
rem Piloto de arte del entorno. Sin argumentos abre la V7 (luz, valor y paleta; arboles propios).
rem   probar_piloto_arte.cmd v8   abre la V8 (mapa de exploracion 40 x 40 con los puzles)
rem   probar_piloto_arte.cmd v9   abre la prueba V9 (hojas, hierba curva y ribera; mismo mapa V8)
rem   probar_piloto_arte.cmd v6   abre la V6 para comparar (cubierta baja y orilla suave)
rem   probar_piloto_arte.cmd v5   abre la V5 para comparar la orilla
rem   probar_piloto_arte.cmd v4   abre la V4 para comparar el relieve
rem   probar_piloto_arte.cmd v3   abre la V3 para comparar
rem   probar_piloto_arte.cmd v2   abre la V2 (bosque antiguo sobre LabCamaraA)
rem   probar_piloto_arte.cmd v1   abre la V1
setlocal EnableExtensions DisableDelayedExpansion
set "GODOT=%GODOT_EXE%"
if not defined GODOT if exist "%~dp0godot_local.txt" set /p "GODOT="<"%~dp0godot_local.txt"
set "GODOT=%GODOT:"=%"
if not exist "%GODOT%" (
    echo No se encuentra Godot. Revisa tools\godot_local.txt.
    pause
    exit /b 1
)
set "ESCENA=res://laboratorios/piloto_v7/PilotoArteV7.tscn"
if /i "%~1"=="v8" set "ESCENA=res://laboratorios/piloto_v8/PilotoArteV8.tscn"
if /i "%~1"=="v9" set "ESCENA=res://laboratorios/piloto_v9/PilotoArteV9.tscn"
if /i "%~1"=="v6" set "ESCENA=res://laboratorios/piloto_v6/PilotoArteV6.tscn"
if /i "%~1"=="v5" set "ESCENA=res://laboratorios/piloto_v5/PilotoArteV5.tscn"
if /i "%~1"=="v4" set "ESCENA=res://laboratorios/piloto_v4/PilotoArteV4.tscn"
if /i "%~1"=="v3" set "ESCENA=res://laboratorios/piloto_v3/PilotoArteV3.tscn"
if /i "%~1"=="v2" set "ESCENA=res://laboratorios/PilotoArteEntorno.tscn"
if /i "%~1"=="v1" set "ESCENA=res://laboratorios/PilotoArteEntornoV1.tscn"
"%GODOT%" --path "%~dp0.." %ESCENA%
