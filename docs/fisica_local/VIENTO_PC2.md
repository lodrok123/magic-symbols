# Canal del Viento · validación en el segundo PC

El [banco de viento](../../objetos/mecanismos/banco_viento.gd) consulta un único [campo de aire](../../mundo/aire_compartido.gd) en tres franjas de vela, diez tramos de tela y las celdas que contienen vapor. La presión depende de la velocidad relativa perpendicular a la vela. Una pantalla en la entrada intercepta la corriente a su altura. El vapor sigue difundiéndose en calma y se disipa con el tiempo. El abrigo del viento no es una pared impermeable al gas.

La balsa se desplaza sobre un eje con inercia, resistencia y topes. El banderín utiliza péndulos amortiguados. La vela se curva visualmente según la presión. El modelo no resuelve navegación libre, torsión del casco ni turbulencias detrás de una pared. Las constantes se eligieron para este laboratorio. En el embarcadero la vela orienta el empuje del hechizo según el tramo de ruta. En el depósito cada celda de vapor consulta la ráfaga local. Cada escena conserva su propio campo.

## Comparación manual

1. Abrir LAB_VIENTO.cmd. Pulsar 8 para pausar y R para volver al estado inicial.
2. Pulsar 3 y luego 6. Con la pantalla baja, la parte inferior de la nube recibe menos corriente que el banderín. Volver a pulsar 3. Con la pantalla completa la balsa debe perder velocidad y la tela volver a colgar.
3. Retirar la pantalla con 3. Girar la vela dos veces con 4. La balsa pierde empuje mientras el vapor y el banderín siguen recibiendo aire. Recoger la vela con 5 y volver a desplegarla. El ángulo se conserva.
4. Invertir con 1, cambiar intensidad con 2 y emitir otra nube con 6. Ocultar el vapor con 7. El indicador de posición del vapor debe seguir cambiando.
5. Revisar también el embarcadero y el depósito. El muelle debe seguir siendo alcanzable y el viento del depósito debe llevar vapor al colector.

## Medición automática

[V01–V12](../../herramientas/fisica_pc2/viento.gd) cargan la escena a 30, 60 y 120 Hz. El modelo limita los subpasos mecánicos a 1/120 s y el gas mantiene su actualización de 0,1 s. Se compara el estado después del mismo tiempo simulado. No es una medición de fotogramas por segundo.

| Casos | Comprobación |
|---|---|
| V01–V03 | Reposo, empuje inicial y desplazamiento dentro de los topes |
| V04–V06 | Anclaje y longitud de la tela, desplazamiento de la nube y balance de vapor incluyendo disipación |
| V07–V09 | Sentido inverso, abrigo parcial y pantalla completa |
| V10–V12 | Vela recogida, orientación de canto y equivalencia al ocultar el vapor |

Devolver el ZIP que genera PROBAR_VIENTO.cmd o PROBAR_TODO.cmd dentro de Resultados. Si la escena no se abre, incluir el registro de inicio. El indicador de empuje es la fuerza aerodinámica sobre el eje, no la fuerza neta tras el frenado.
