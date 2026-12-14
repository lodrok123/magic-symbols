@echo off
setlocal
cd /d "%~dp0"
echo.
echo   MAGIC SYMBOLS   /   R0   /   Bosque 02
echo.
echo   1   Jugar el cuenco del campamento (vapor que oculta)
echo   2   Jugar la telarana con fuego
echo   3   Jugar la telarana con hielo de laboratorio
echo   4   Validar los dos pilotos, la matriz y los controles
echo   5   Capturar los dos pilotos desde cuatro angulos
echo   6   Salir
echo.
choice /C 123456 /N /M "Elige una opcion [1-6] "
if errorlevel 6 exit /b
set "R0_OPCION=%errorlevel%"
powershell.exe -NoProfile -File "%~dp0herramientas\r0_reactividad.ps1" -Opcion %R0_OPCION%
set "resultado=%errorlevel%"
pause
exit /b %resultado%
