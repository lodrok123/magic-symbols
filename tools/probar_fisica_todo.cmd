@echo off
rem Bateria completa de fisica (39 ejecuciones). Deja el informe en Resultados\Fisica-*.zip
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0..\herramientas\fisica_pc2\ejecutar.ps1" %*
pause
