# Base visual del bosque

La escena normal monta `Pintura/BosqueV9` cuando están activos el acabado y el estilo pintado de bosque. La selección de bioma sigue en `presentacion/prueba_test2.gd`. Las cuevas, las ruinas y los laboratorios con controles de comparación conservan su configuración. Para volver al acabado pintado anterior en un arranque, usa la variable de entorno `MS_BOSQUE_V9=0`.

## Recursos y ciclo de vida

Los módulos viven en `presentacion/acabado_bosque/pintado`.

- `bosque.gd` coordina los materiales y las mallas. Obtiene la posición del jugador del nivel activo. Las mallas son visuales y no modifican las colisiones.
- `campo.gd` usa ocho muestras por casilla. Calcula humedad, proximidades, cubierta, dirección de trazo y color indirecto a partir de las máscaras del nivel. Bosque 01 usa el mapa de oclusión preparado para su distribución de 52 casillas de lado. Si cambia su disposición, hay que renovar AO.png o usar la estimación por máscaras que emplean los demás mapas.
- `pintura.gd` y `copas.gd` amplían los shaders del acabado anterior. Al modificar el shader base hay que revisar las inserciones en vertex, ALBEDO y NORMAL_MAP. Las texturas de pinceladas y hojas almacenan datos por canal.
- `setos.gd` lee los grupos de tres centros del borde del nivel y enlaza tramos antes de repartirlos por sectores. Las semillas dependen de la posición. Se conserva la geometría de colisión previa.
- `hierbas.gd`, `flora.gd` y `musgo.gd` distribuyen el detalle local. El musgo conserva una intensidad de 0,5. El reloj ambiental sigue el tiempo de juego.

Los sectores tienen diez unidades de lado. El área inmediata se construye al entrar o saltar a otra zona. El segundo anillo se completa progresivamente y se liberan las áreas que salen del radio de carga. El detalle de suelo y la vegetación baja están ajustados a la altura principal del bosque.

## Comprobación manual

Abre PruebaBosque01 y PruebaBosque02 desde escenas. Comprueba que se monta el nodo de acabado, que los setos conservan su forma al volver sobre los pasos y que se mantiene la lectura de los caminos. Revisa los efectos de humedad, hielo y fuego si cambias la mezcla del suelo. Comprueba el registro de Godot por si hay errores de compilación de shaders.
