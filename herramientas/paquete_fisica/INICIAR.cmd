@echo off
setlocal EnableExtensions
cd /d "%~dp0"
if not exist project.godot cd /d "%~dp0..\.."
set "motor=%CD%\tools\Godot_v4.7.2-stable_win64.exe"
if not exist "%motor%" (
 echo Falta Godot. Extrae todo el ZIP antes de abrir INICIAR.cmd.
 pause
 exit /b 2
)
if not exist "Resultados" mkdir Resultados
if not exist "Resultados\.gdignore" type nul > "Resultados\.gdignore"
set "op=%~1"
if /i "%op%"=="auto" goto todas
if /i "%op%"=="rapida" goto rapida
:menu
cls
echo  MAGIC SYMBOLS    /    MISIONES Y PRUEBAS PC2
echo.
echo      JUGAR                                PRUEBAS
echo  X   Las camaras del alquimista       R   Luz, superficies y presion
echo  W   El molino de las nubes           Y   Energia, transmision y fuego
echo  Z   Pruebas de rebobinado
echo  H   Santuario del Tiempo              O   Magia temporal
echo  G   Taller de Vinculos                K   Manipulacion y ensamblajes
echo  L   El Valle de los Elementos         B   Valle a 30, 60 y 120 Hz
echo  J   Magia, terreno y enemigos         S   Interacciones
echo  I   El Viaducto                       E   Resistencia y colapso
echo  F   La Fundicion                      U   Clima y electromagnetismo
echo  M   La Montana                        A   Materiales
echo  P   Pasos del rio                     N   Plataformas y navegacion
echo  V   Canal del viento                  T   Viento, vapor y velas
echo  D   Deposito de los cuatro elementos  Q   Quimica
echo  7   Mecanismos y poleas               C   Flotadores y balanza
echo.
echo  1   Embarcadero con arquero y balsa   4   Puzles de tierra
echo  2   Puzles de agua                    5   Agua y vapor
echo  3   Puzles de fuego                   6   Elementos integrados
echo.
echo  8   Diagnostico rapido     9   Bateria completa     0   Salir
echo.
choice /c 1234567890DQVTPNMACFUIEJSLBGKHOZWYXR /n /m "Elige una opcion: "
set "n=%errorlevel%"
if %n%==36 (
 call PROBAR_CAMARAS.cmd
 goto menu
)
if %n%==35 (
 call LAB_CAMARAS.cmd
 goto menu
)
if %n%==34 (
 call PROBAR_MOLINO.cmd
 goto menu
)
if %n%==33 (
 call LAB_MOLINO.cmd
 goto menu
)
if %n%==32 (
 call PROBAR_REBOBINADO.cmd
 goto menu
)
if %n%==31 (
 call PROBAR_SANTUARIO.cmd
 goto menu
)
if %n%==30 (
 call LAB_SANTUARIO.cmd
 goto menu
)
if %n%==29 (
 call PROBAR_VINCULOS.cmd
 goto menu
)
if %n%==28 (
 call LAB_VINCULOS.cmd
 goto menu
)
if %n%==27 (
 call PROBAR_VALLE.cmd
 goto menu
)
if %n%==26 (
 call LAB_VALLE.cmd
 goto menu
)
if %n%==25 (
 call PROBAR_INTERACCIONES.cmd
 goto menu
)
if %n%==24 (
 call LAB_INTERACCIONES.cmd
 goto menu
)
if %n%==23 (
 call PROBAR_VIADUCTO.cmd
 goto menu
)
if %n%==22 (
 call LAB_VIADUCTO.cmd
 goto menu
)
if %n%==21 (
 call PROBAR_FUNDICION.cmd
 goto menu
)
if %n%==20 (
 call LAB_FUNDICION.cmd
 goto menu
)
if %n%==19 (
 call PROBAR_CARGAS.cmd
 goto menu
)
if %n%==18 (
 call PROBAR_MONTANA.cmd
 goto menu
)
if %n%==17 (
 call LAB_MONTANA.cmd
 goto menu
)
if %n%==16 (
 call PROBAR_PUENTES.cmd
 goto menu
)
if %n%==15 (
 call LAB_PUENTES.cmd
 goto menu
)
if %n%==14 (
 call PROBAR_VIENTO.cmd
 goto menu
)
if %n%==13 (
 call LAB_VIENTO.cmd
 goto menu
)
if %n%==12 (
 call PROBAR_QUIMICA.cmd
 goto menu
)
if %n%==11 (
 call LAB_DEPOSITO.cmd
 goto menu
)
if %n% GEQ 10 exit /b 0
if %n%==9 (
 if exist PROBAR_TODO.cmd (
  call PROBAR_TODO.cmd
  goto menu
 )
 goto todas
)
if %n%==8 goto rapida
if %n%==1 set "escena=Embarcadero"
if %n%==2 set "escena=LabPuzlesAgua3D"
if %n%==3 set "escena=LabPuzlesFuego3D"
if %n%==4 set "escena=LabPuzlesTierra3D"
if %n%==5 set "escena=LabAguaVaporCompleto"
if %n%==6 set "escena=LabElementosIntegrados"
if %n%==7 set "escena=LabConjuntosMecanicos"
call :sesion
echo Cierra la ventana del juego para volver.
start "" /wait "%motor%" --path . --log-file "%dir%\%escena%.log" "res://laboratorios/%escena%.tscn"
echo %escena% codigo %errorlevel% > "%dir%\resumen.txt"
echo Anota si has podido completar la prueba.
choice /c SNR /m "S completada, N fallo, R sin evaluar"
if errorlevel 3 (echo Sin evaluar>>"%dir%\resumen.txt") else if errorlevel 2 (echo Fallo manual>>"%dir%\resumen.txt") else (echo Completada>>"%dir%\resumen.txt")
goto menu
:rapida
set "larga=0"
goto ejecutar
:todas
set "larga=1"
:ejecutar
call :sesion
set "fallos=0"
for %%T in (prueba_balsa_fisica prueba_cobertura_vapor prueba_materia_propiedades prueba_materia_reactivos prueba_agua_sim prueba_agua_vapor_completo prueba_flotador) do call :prueba %%T 60
if "%larga%"=="1" (
 call :integracion                   
 call :prueba escenario_embarcadero_extendido 15
)
echo.
type "%dir%\resumen.txt"
echo Pruebas con incidencias: %fallos%
echo Resultados en "%dir%"
if defined op exit /b %fallos%
pause
goto menu
:sesion
set "dir=%CD%\Resultados\sesion-%RANDOM%-%RANDOM%"
if exist "%dir%" goto sesion
mkdir "%dir%\perfil"
set "APPDATA=%dir%\perfil"
echo Magic Symbols %date% %time% > "%dir%\resumen.txt"
exit /b
:prueba
echo Ejecutando %1 ...
set "log=%dir%\%1.log"
start "" /wait "%motor%" --headless --path . --fixed-fps %2 --quit-after 18000 --log-file "%log%" --script "res://herramientas/%1.gd" > "%dir%\%1-consola.txt" 2>&1
if errorlevel 1 goto fallo
if not exist "%log%" goto fallo
findstr /l /c:"FALLOS: 0" "%log%" >nul  || goto fallo
findstr /c:"SCRIPT ERROR:" /c:"ERROR:" "%log%" >nul && goto fallo
echo OK    %1 >> "%dir%\resumen.txt"
exit /b 0
:fallo
echo FALLO %1 >> "%dir%\resumen.txt"
set /a fallos+=1 >nul
exit /b 0
:integracion
call :prueba prueba_conjuntos_mecanicos 60
call :prueba escenario_embarcadero 15
exit /b 0
