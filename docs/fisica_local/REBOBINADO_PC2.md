# Rebobinado en el Taller de Vínculos

Si el segundo PC tiene la entrega del Santuario, extrae Santuario-a-Rebobinado-PC2.zip junto a la carpeta MagicSymbols y acepta la sustitución en la copia de pruebas. Para empezar de cero usa MagicSymbols-Camaras-PC2.zip. Conserva los resultados anteriores.

## Recorrido manual

Abre LAB_VINCULOS.cmd o pulsa G en INICIAR.cmd. Deja un segundo entre acciones para poder reconocer cada estado.

1. Pulsa B, Tab y J para unir las barras. Levántalas con F y Q. Suelta con F y separa con X. Pulsa Retroceso y después P cuando vuelvan a estar unidas. Usa coma para retroceder una muestra y punto para avanzar. Intro o Retroceso confirma. Si vuelves al agarre, F debe soltar ambas juntas. Esc durante la revisión recupera el presente.
2. Reinicia con R fuera de la revisión. Repite con K y prueba T para anclar una barra. Comprueba el giro tras varios ciclos de cancelar y confirmar. Anota cualquier salto, vibración o recorrido adicional. Repite con L, Y y O y compara la dirección del movimiento al reanudar.
3. Reinicia. Con clic selecciona la pieza 1, pulsa B, elige la 4 y pulsa U. Con la 4 seleccionada pulsa 1 para mojarla. Pulsa B, elige la pieza 2 y pulsa U. Selecciona la pieza 1 y pulsa 4. Las tres deben mostrar corriente. Selecciona la pieza 4 y pulsa 2. La pieza 2 debe perder corriente. Retrocede al estado húmedo, cancela y repite confirmando. Comprueba peso, hielo y señal en ambos sentidos.
4. Sigue la [guía del Taller](TALLER_PC2.md) hasta abrir la puerta. Retrocede hasta antes de abrirla. Revisa la placa, el circuito y el tiempo estable en pantalla. Confirma y comprueba que la puerta termina de abrirse tras el tiempo restante. Repite después de cruzar para comprobar que también retroceden el personaje y la victoria.

## Diseño e investigación

El [estudio previo](TIEMPO_LOCAL.md) se amplió con una lectura local de los paquetes de actores mediante auditoria_rebobinado_local.py. Los [recuentos](registro_conjuntos.json) cubren 15 049 paquetes sin errores. De 604 con ReverseRecord, 551 contienen Constraint, 479 incluyen rutas químicas y 449 reúnen ambas señales. Hay 192 rutas distintas con la marca. Dentro de una misma entrada aparecen la marca y Constraint 19 veces, y la marca y Chemical 290 veces, contando repeticiones. La coincidencia de términos no demuestra qué se guarda ni cómo se reconstruye. El paquete contiene los recuentos y la implementación propia de Magic Symbols.

La sala usa una historia común porque una resonancia puede cerrar un circuito lejos del grupo agarrado. cronica_taller.gd toma muestras tras actualizar mecanismos, a un máximo de 60 Hz durante ocho segundos. Hay hasta 481 muestras con ambos extremos, más una copia del presente al comenzar. La revisión retrocede a velocidad doble y se detiene al inicio. Las acciones entre dos muestras pueden quedar fuera del recorrido. Cancelar recupera también los cambios hechos después de la última muestra.

Cada muestra conserva las poses, velocidades, reposo, anclas, mano, selección, energía, referencias y pivotes de enlaces, contactos, fuentes, clima, materiales, personaje y progreso de salida. Durante la revisión se congelan los cuerpos, se retiran las juntas y se suspende la evolución de fuerzas, química y objetivos. Se recalculan corriente, masa y aspecto. Al confirmar se descarta el futuro y se reconstruyen las juntas tras colocar ambos extremos. Las piezas sostenidas esperan hasta soltar. La bisagra descuenta el giro acumulado respecto de su marco inicial.

El historial vive en memoria hasta reiniciar el Taller. Requiere inventario fijo. No conserva los impulsos internos del solucionador de contactos ni garantiza trayectorias idénticas tras reanudar. Verificar sobre todo las bisagras con carga y las colisiones al salir de la pausa.

## Ensayos pendientes en el segundo PC

Ejecuta PROBAR_REBOBINADO.cmd o pulsa Z. Se esperan tres procesos y 96 filas en modo rebobinado. PROBAR_TODO.cmd incluye estos procesos en las posiciones 58–60 de completo_camaras, con 1163 filas en total.

| Casos | Comprobación |
|---|---|
| R01–R09 | Capacidad, caducidad, velocidad, bloqueo de acciones, pasos y cancelación |
| R10–R16 | Rama nueva, cohesión tras un impulso físico, duplicados y límites de bisagra |
| R17–R22 | Agarre, energía, soltar, anclar y recuperar las referencias de mecanismos remotos |
| R23–R28 | Hielo, agua, resonancia, conducción, masa y transferencia de calor |
| R29–R32 | Salida, reversión de victoria, carga y reanudación del temporizador |

La mayoría de casos prepara estados controlados. R13 deja avanzar el motor físico. R16 verifica el límite configurado y requiere complementar la prueba con giro real. Devuelve el ZIP de Resultados y anota frecuencia, teclas y pieza seleccionada ante cualquier incidencia. Consulta el [plan general](PLAN_PC2.md).

