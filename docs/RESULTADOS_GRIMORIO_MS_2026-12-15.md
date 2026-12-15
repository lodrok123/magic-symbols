# Grimorio, carga y apuntado en marcha

15 de diciembre de 2026 · [Plan de ejecución](PLAN_ANIMACION_MS_2026-12-15.md) · [Apoyos y zancada](RESULTADOS_APOYOS_MS_2026-12-15.md)

## B1 · Ventanas y transferencia de objetos

[Jugador3D](../jugador/jugador_3d.gd) asigna un número a cada lanzamiento y emite hitos de preparación, disparo, permiso y cierre. [El visor](../herramientas/visor_ventanas_cast.gd) añade el instante en que el dedo o el gesto de suelo llegan a destino. Se registran fotograma, reloj del escenario y tiempo de recuperación. Es posible que dos señales compartan tiempo y caigan en fotogramas contiguos por el orden de proceso. Lanzador3D conserva la responsabilidad exclusiva de disparar. Los observadores de la animación no producen un segundo hechizo.

La confirmación es idempotente. El mismo aviso repetido no reinicia la cuenta. La voltereta y guardia conservan la salida inmediata tras disparar. La excepción de cancelación previa por voltereta con devolución de la tinta sigue en su ruta propia. Movimiento y página esperan 0,10 s de juego, la pausa de impacto suspende la cuenta y el haz sostenido no usa esa salida.

En [CargarObjeto3D](../jugador/cargar_objeto_3d.gd), la suelta se completa antes de notificarla. El jarrón, la caja o la piedra solo tienen un propietario dentro del manejador de la señal. El informe de suelta incluye instante objetivo y observado. Se comprobó que un golpe aplicado desde el propio receptor de la señal no recupera ni rompe la carga liberada. Se mantiene la ruta independiente de consumibles.

### Cómo comprobarlo

```powershell
godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_cast_fase_a.gd
godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_casteo_libro.gd
godot --headless --fixed-fps 30 --path . --script res://herramientas/escenario_gamefeel_tanda1.gd
godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_recoger_lanzar.gd
godot --fixed-fps 30 --path . --script res://herramientas/captura_cast_fase_a.gd -- --ventanas salida=res://output/animacion_b/visor/
```

La prueba de casteo genera output/animacion_b/ventanas.csv. La última orden es optativa y añade el panel de tiempos a la captura de juego. El panel no se monta en la partida.

## B2 · Apuntar con el grimorio abierto

[ArbolAnimPj](../jugador/arbol_anim_pj.gd) mezcla una pose fija del conjuro sobre la locomoción de la jugadora intermedia. El filtro afecta solo a las pistas de rotación de brazos, antebrazos, manos y, en la variante elegida, clavículas. El tiempo de marcha sigue gobernando las piernas. Se mantienen los objetivos de IK de [CasteoLibro3D](../jugador/casteo_libro_3d.gd). [DedoSenala](../jugador/dedo_senala_3d.gd) ajusta la muñeca a la dirección real de la punta hacia la página con un máximo de 38 grados. La compensación se retira al soltar. El libro se aproxima al pecho durante 0,15 s. Las variantes de suelo, apuntado alto y lectura quieta mantienen sus rutas previas.

En la primera comparación se detectó que un pie parecía diferir por el instante de entrada. Se reinició la misma reproducción antes de muestrear cada variante. El barrido inicial comparó diez ubicaciones y tres máscaras. Una máscara por sí sola no alcanzaba el libro. El cambio principal fue acercarlo y elevarlo a una posición alcanzable por ambos brazos. La tabla compara las configuraciones completas.

| Variante | P95 muñeca izquierda a anclaje | P95 índice a página | Diferencia máxima de altura de puntas |
|---|---:|---:|---:|
| Marcha anterior | 19,69 % | 11,41 % | Referencia |
| Brazos con ajuste del libro y muñeca | 2,98 % | < 0,001 % | 0 |
| Brazos y clavículas con ambos ajustes | 0,49 % | < 0,001 % | 0 |

Valores relativos a la altura de la jugadora. Se midieron 64 poses por variante a 30 fps en la señal skeleton_updated, después de los modificadores. La distancia es entre referencias del esqueleto y el objetivo matemático. No certifica ausencia de intersecciones entre los dedos, las mangas y la malla del libro. Las capturas son de laboratorio.

Ejecutar con ventana para obtener las medidas y las capturas en output/animacion_b. El modo 0 de Pj3D.mascara_apuntar recupera la marcha anterior, 1 prueba los brazos y 2 incluye las clavículas.

```powershell
godot --windowed --resolution 560x480 --fixed-fps 30 --path . --script res://herramientas/medir_apuntado_marcha.gd
```

A 60 fps se repitió la comparación con 64 muestras por máscara. La separación P95 de la mano izquierda fue del 19,71 %, 2,99 % y 0,50 % respectivamente. La diferencia de altura de los pies fue cero y la separación del índice en las dos configuraciones nuevas volvió a quedar por debajo de 0,001 %. Se comprobó también la activación del gesto en el escenario de juego al mantener una página y caminar, así como la retirada de la capa al cancelar.

## C · Dirección de las piernas al apuntar

De los tres casos propuestos para C se seleccionó la dirección de las piernas. El controlador de apuntado mantiene la mirada hacia el objetivo y la marcha usaba el mismo ciclo hacia delante en cualquier rumbo. El recorrido lateral y el retroceso mostraban deslizamiento. No se añadió un final por pie ni un sistema de manos sobre bloques. Son intervenciones independientes que requerirán una prueba específica si se detecta un defecto.

[El modificador de paso](../jugador/paso_apuntado_3d.gd) recibe el desplazamiento horizontal efectivo después de las colisiones. Lo pasa al sistema local de la jugadora y suaviza los cambios de dirección. Conserva el ciclo, su altura de tobillo y la orientación del pie. Para evitar que la puntera atraviese el suelo al acortar el paso lateral, resuelve la flexión en muslo y pierna con sus longitudes actuales. El primer ensayo rotaba la pierna rígida y la punta bajaba hasta −0,0324 unidades. Con flexión, el peor mínimo lateral fue −0,0062, comparable al del propio clip frontal de −0,0063. La punta corregida se comunica al sistema de pisadas A1. No se toca la trayectoria física de la jugadora.

### Medida de deslizamiento

[La prueba de dirección](../herramientas/prueba_paso_apuntado.gd) muestrea ambos tobillos durante la parte central del apoyo. Se mide el módulo de la suma de su velocidad horizontal media y el vector de desplazamiento nominal de 1,6 unidades por segundo. Menor es mejor. La referencia proyecta la marcha frontal sin corregir en cada dirección. Es un indicador de laboratorio a velocidad constante, no una medida de desplazamiento acumulado sobre el mapa.

| Dirección relativa | Sin corrección | Con corrección |
|---|---:|---:|
| Frontal | 0,155 | 0,155 |
| 45° | 1,187 | 0,423 |
| 90° | 2,166 | 0,741 |
| 135° | 2,819 | 0,556 |
| Retroceso | 3,045 | 0,481 |
| 225° | 2,809 | 0,472 |
| 270° | 2,146 | 0,697 |
| 315° | 1,161 | 0,327 |

Se comprobó también el retorno a la dirección inicial. No se observaron cruces de tobillos en las muestras. La corrección mejora el avance lateral y el retroceso, pero queda deslizamiento. No se trata de un bloqueo perfecto del pie ni de una solución para escaleras. Para volver a la marcha frontal manteniendo el grimorio, desactivar paso_direccional en Pj3D.

```powershell
godot --windowed --resolution 560x480 --fixed-fps 30 --path . --script res://herramientas/prueba_paso_apuntado.gd
```

## Validación y límites

En Godot 4.7.2 terminaron con cero fallos las pruebas de ventanas de lanzamiento y libro a 30 y 60 fps, controles e interrupciones y objetos a 30 fps, estados a 60 fps y marcha a 30 fps. También se repitió la prueba de enlace de zancada A2. Los escenarios grandes siguen avisando de recursos y objetos sin liberar al cerrar. Las pruebas visuales cubren un modelo y el apuntado frontal con libro abierto. No se han probado todas las combinaciones de ropa, terreno, cámara y estados de combate. Las capturas son de laboratorio. No se han modificado los recursos de animación originales.
