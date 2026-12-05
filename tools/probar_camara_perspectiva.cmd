@echo off
setlocal EnableExtensions DisableDelayedExpansion
set "PROYECTO=%~dp0.."
set "GODOT=%GODOT_EXE%"
if not exist "%GODOT%" set "GODOT="
if not defined GODOT if exist "%~dp0godot_local.txt" set /p "GODOT="<"%~dp0godot_local.txt"
set "GODOT=%GODOT:"=%"
if not exist "%GODOT%" set "GODOT=%~dp0Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT%" (
    echo No se encuentra Godot. Revisa tools\godot_local.txt.
    pause
    exit /b 1
)
set "ESCENA=LabCamaraPerspectiva3D"
if /I "%~1"=="cueva" set "ESCENA=LabCamaraPerspectivaCueva3D"
if /I "%~1"=="ruinas" set "ESCENA=LabCamaraPerspectivaRuinas3D"
if /I "%~1"=="combate" set "ESCENA=LabCamaraPerspectivaCombate3D"
if /I "%~1"=="alturas" set "ESCENA=LabCamaraPerspectivaAlturas3D"
if /I "%~1"=="escaleras" set "ESCENA=LabCamaraPerspectivaEscaleras3D"
if /I "%~1"=="a" set "ESCENA=LabCamaraPerspectivaPruebaA3D"
start "" /wait "%GODOT%" --path "%PROYECTO%" res://laboratorios/%ESCENA%.tscn
if errorlevel 1 (
    echo Godot se ha cerrado con un error.
    pause
    exit /b 1
)
