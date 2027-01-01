@echo off
setlocal EnableExtensions DisableDelayedExpansion
set "ROOT=%~dp0"
if not exist "%ROOT%escenas\CanouroCircularVFX.tscn" set "ROOT=%USERPROFILE%\Documents\magic-symbols\"
if not exist "%ROOT%escenas\CanouroCircularVFX.tscn" (
 echo No encuentro la prueba. Copia este CMD junto a project.godot en el proyecto con Canouro VFX integrado.
 pause
 exit /b 1
)
pushd "%ROOT%" || exit /b 1
set "BIN="
if exist "tools\godot_local.txt" set /p BIN=<"tools\godot_local.txt"
if defined BIN set "BIN=%BIN:"=%"
if not exist "%BIN%" set "BIN="
if not defined BIN for /f "delims=" %%G in ('dir /b /o:-n "tools\Godot_v4*.exe" 2^>nul') do if not defined BIN set "BIN=tools\%%G"
if not defined BIN (
 echo No encuentro Godot. Revisa tools\godot_local.txt o coloca Godot 4.7 en tools.
 popd
 pause
 exit /b 1
)
echo Canouro Circular VFX 2 - F2 ataques - F5 a F8 versiones - F9 reiniciar
"%BIN%" --path . res://escenas/CanouroCircularVFX.tscn
set "RC=%ERRORLEVEL%"
popd
if not "%RC%"=="0" pause
exit /b %RC%
