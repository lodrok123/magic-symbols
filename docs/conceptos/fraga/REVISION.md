# Fraga de Cailiag y el Canouro · revisión interna

## Arranque

Desde la raíz, ejecuta `FRAGA.cmd`. En el paquete de revisión usa `Jugar Fraga.cmd`. Los dos pasan `-- --fraga` y mantienen las partidas bajo `%LOCALAPPDATA%\MagicSymbols-Fraga\Revision`. El ejecutable normal conserva el perfil de campaña. Solo el perfil de revisión corta el viaje al cruzar el portón con permiso.

El corte se controla en `HiloDemo.acaba_en`. Una partida nueva comienza en Terrafina y pasa por Bosque 01, Bosque 02, Puesto y Cueva. Al regreso a Bosque 02, `FinDemo` reemplaza la salida a Monte Sumicio. La casilla de retorno es (82,5). El permiso no otorga el sello de Agua.

## Datos y piezas

- Bosque 01 tiene una escena editada a mano. Conservarla al cambiar el mapa de autoría. Pulso usa el id `raido`. El perfil corto exige aprender Pulso y Rebote. El desafío de cada hallazgo se puede dejar para la vuelta.
- Bosque 02 conserva entradas y nombres de piezas. En (68,64) la cámara encuadra también el farol. La placa de (67,66) acepta la roca. El laboratorio `PtEsclusaFraga` reproduce la geometría.
- En la tahona, el carro detecta Suelo al cambiar de casilla. En el secadero, el agua vuelve a mojar el material mientras siga el riego. El pedal corta el agua. La regla de calor especial se limita al objeto del taller. Si la mochila se llena, el resto queda reservado en las marcas del taller y se entrega en el puesto cuando hay sitio.
- Los dos objetos del Canouro comparten un hallazgo. Con un objeto ya adquirido, solo se presenta el otro. La carta conserva su propia interacción.
- Las piezas decorativas están en `escenas/ruinas_fraga.gd`. Las siete plantas en `Atlas.html` sirven de guía para leer la sala. Evitar convertir los trazos del plano en indicadores de receta obligatoria.

## Repetir pruebas

En PowerShell, con el directorio del juego como carpeta actual y el motor de `tools/godot_local.txt`, ejecuta cada caso por separado. La prueba de perfil admite también quitar el argumento final para comprobar la campaña.

```powershell
$motor = Get-Content tools/godot_local.txt -First 1
& $motor --headless --path . --fixed-fps 30 --script res://herramientas/prueba_perfil_fraga.gd -- --fraga
& $motor --headless --path . --fixed-fps 60 --script res://herramientas/prueba_secretos_fraga.gd -- --fraga
& $motor --headless --path . --fixed-fps 30 --script res://herramientas/prueba_esclusa_ruta.gd -- --fraga
& $motor --headless --path . --fixed-fps 30 --script res://herramientas/prueba_esclusa_ruta.gd -- --fraga peso
& $motor --headless --path . --fixed-fps 60 --script res://herramientas/prueba_talleres_fraga.gd
& $motor --headless --path . --fixed-fps 60 --script res://herramientas/prueba_reserva_fraga.gd
& $motor --headless --path . --fixed-fps 60 --script res://herramientas/prueba_canouro_completo.gd
& $motor --headless --path . --fixed-fps 60 --script res://herramientas/prueba_canouro_ruta.gd -- legado
& $motor --headless --path . --fixed-fps 60 --script res://herramientas/prueba_umbral_fraga.gd -- --fraga
```

Los escenarios de interacción colocan a la jugadora y preparan el estado que se quiere probar. Para observar diversión, orientación, uso de Flecha y claridad del portón, jugar una partida nueva sin ayudas y guardar el registro de esa sesión.
