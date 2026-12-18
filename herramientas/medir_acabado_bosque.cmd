@echo off
rem Mide el coste del acabado de bosque V1-V10 en el juego: Bosque 01 y BosqueProto01, con acabado y sin el.
rem El resultado queda en herramientas\medir_acabado_bosque.log (lineas RESUMEN y MEDIDA).
cd /d "%~dp0.."
set "APPDATA=%TEMP%\MagicSymbols-MedirAcabado"
del /q "herramientas\medir_acabado_bosque.log" 2>nul
for %%N in (Bosque_01 BosqueProto01) do (
  for %%A in (0 1) do (
    set "MS_MEDIR_NIVEL=%%N"
    set "MS_ACABADO_BOSQUE=%%A"
    "tools\Godot_v4.7.2-stable_win64.exe" --path . --script res://herramientas/medir_acabado_bosque.gd >> "herramientas\medir_acabado_bosque.log" 2>&1
  )
)
findstr /b "RESUMEN MEDIDA" "herramientas\medir_acabado_bosque.log"
pause
