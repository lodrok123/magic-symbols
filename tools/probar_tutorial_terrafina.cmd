@echo off
rem EL TUTORIAL DE TERRA FINA (01/01/2027, provisional): la casa de Mid, la persecucion del gatipedro y la entrada a la cueva.
rem Uso: tools\probar_tutorial_terrafina.cmd          empieza en la casa
rem      tools\probar_tutorial_terrafina.cmd plaza    empieza en la plaza
rem Al llegar a la cueva se guarda en user://partidas_tutorial_terrafina/: no toca las partidas de verdad.
setlocal EnableExtensions DisableDelayedExpansion
set "GODOT=%GODOT_EXE%"
if not defined GODOT if exist "%~dp0godot_local.txt" set /p "GODOT="<"%~dp0godot_local.txt"
set "GODOT=%GODOT:"=%"
if not exist "%GODOT%" set "GODOT=%~dp0Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT%" (
    echo No se encuentra Godot. Revisa tools\godot_local.txt.
    pause
    exit /b 1
)
set "ESCENA=res://escenas/TutorialTerraFinaCasa.tscn"
if /i "%~1"=="plaza" set "ESCENA=res://escenas/TutorialTerraFinaPlaza.tscn"
"%GODOT%" --path "%~dp0.." %ESCENA% -- partidas=aparte
