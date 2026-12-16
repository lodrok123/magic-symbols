@echo off
rem 16/12/2026 · Exporta la demo para Windows con el preset «Windows (demo)» de export_presets.cfg.
rem Sale en E:\magic-symbols-builds\demo\MagicSymbols.exe (+ MagicSymbols.pck). Hace falta tener instaladas las plantillas
rem de exportación de Godot 4.7.2 (en el editor: Editor > Gestionar plantillas de exportación > Descargar e instalar).
cd /d E:\magic-symbols
if not exist "E:\magic-symbols-builds\demo" mkdir "E:\magic-symbols-builds\demo"
"E:\magic-symbols\tools\Godot_v4.7.2-stable_win64.exe" --headless --path "E:\magic-symbols" --export-release "Windows (demo)" "E:\magic-symbols-builds\demo\MagicSymbols.exe"
echo.
if exist "E:\magic-symbols-builds\demo\MagicSymbols.exe" (echo Hecho: E:\magic-symbols-builds\demo\MagicSymbols.exe) else (echo No se ha exportado: mira el mensaje de arriba ^(faltan las plantillas?^))
pause
