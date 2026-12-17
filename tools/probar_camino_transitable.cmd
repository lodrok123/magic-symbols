@echo off
rem Prueba del camino transitable (17/12/2026): anda el nivel con las colisiones de verdad de la entrada a cada salida, cofre y claro.
rem Uso: probar_camino_transitable.cmd Bosque01Prototipo01 [OtroNivel ...]   (sin nombre: Bosque01Prototipo01)
rem Solo enseña el resultado: los ERROR/WARNING de «leaked at exit» que Godot escribe al cerrarse sin ventana no son fallos de la prueba.
set NIVELES=%*
if "%NIVELES%"=="" set NIVELES=Bosque01Prototipo01
"C:\Users\pablo\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --fixed-fps 30 --path E:\magic-symbols --script res://herramientas/prueba_camino_transitable.gd -- %NIVELES% 2>&1 | findstr /R /C:"^OK" /C:"^FALLO" /C:"^AVISO" /C:"#####" /C:"casillas de camino" /C:"se corta" /C:"SCRIPT ERROR"
