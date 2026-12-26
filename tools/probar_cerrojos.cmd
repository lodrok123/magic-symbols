@echo off
rem 25/12/2026 - Cerrojos nuevos de Gondemunde: cuatro salas de prueba, fuera de la ruta.
rem   tools\probar_cerrojos.cmd            las cuatro, seguidas por un corredor
rem   tools\probar_cerrojos.cmd pozo       directo a una (lenguas, pozo, tablas, maestro)
setlocal
set "SALA=%~1"
if "%SALA%"=="" set "SALA=cerrojos"
call "%~dp0probar_gondemunde.cmd" %SALA%
