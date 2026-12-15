# Plan de ejecución de animación para Magic Symbols

15 de diciembre de 2026 · [Resultados de A0, A1 y enlace de zancada A2](RESULTADOS_APOYOS_MS_2026-12-15.md) · [Evidencia de Tears of the Kingdom](ESTUDIO_ANIMACION_TOTK_2026-12-15.md)

[Resultados de B1, B2 y dirección de las piernas de C](RESULTADOS_GRIMORIO_MS_2026-12-15.md)

**Primer entregable jugable.** Poder recorrer el mismo camino con el sistema actual y con apoyos sincronizados, alternarlos desde el laboratorio y ver en cámara lenta dónde caen el pie, la huella y el sonido. Mantener intactas velocidad, colisión y respuesta al mando. Empezar por la jugadora y dos clips. La calidad del resultado decide si se amplía al resto.

## 1. Qué merece inversión

| Orden | Cambio | Beneficio observable | Coste estimado | Dependencia |
|---|---|---|---|---|
| A0 | Medidas y repetición de ruta | Localizar el desfase y separar causas | 1–2 jornadas | Ninguna |
| A1 | Apoyos por fase y efectos por pie | Sonido y superficie coinciden con la pisada | 2–3 | A0 |
| A2 | Transición andar ↔ correr y frenada | Evitar repetir pie y reducir deslizamiento | 2–3 | A1 y fallo visible |
| B1 | Ventanas de grimorio y objetos | Proteger la respuesta al interrumpir | 1–2 | A0, independiente de A1 |
| B2 | Apuntar en marcha por regiones | Estabilizar libro y manos al moverse | 3–5 | B1 y referencia de locomoción |
| C | Dirección de piernas, finales por pie o manos en bloque | Resolver defectos que sobrevivan a las pruebas | Por estimar | Decisión visual por caso |

Estimación inicial para una persona familiarizada con el proyecto, sin creación de clips. El primer piloto cuesta 3–5 jornadas. Ejecutar A0 a B2 completos supone 9–15 jornadas. No es un calendario comprometido. B1 puede adelantarse si la prioridad pasa al combate. No hay dependencia de archivos de Zelda en ninguna fase.

**Aplazar** un sistema global de IK de pies, animación por búsqueda de poses, desplazamiento físico dirigido por clips, un editor general de grafos y la conversión masiva de enemigos. No hay medición que justifique esos costes. Se conserva ArbolAnimPj como punto único de reproducción.

## 2. Diagnóstico de partida

- [Jugador3D](../jugador/jugador_3d.gd#L1259) mide la distancia después de resolver el choque. [El emisor](../jugador/jugador_3d.gd#L1439) acumula recorrido, compara con 0,85 o 1,10 unidades y vuelve a cero al pasar el umbral. Descarta el exceso. La cadencia efectiva puede variar con la tasa de actualización. Caminar contra una pared y mover al personaje mediante fuerzas externas merecen pruebas separadas.
- [Caminar3D](../presentacion/caminar_3d.gd#L289) ya gestiona polvo, humedad y huellas. En [polvo](../presentacion/caminar_3d.gd#L322) y [salpicadura](../presentacion/caminar_3d.gd#L400) se puede elegir un lado mediante desplazamiento lateral. Si llega una posición de pie real hay que evitar desplazarla otra vez. Revisar también el vadeo y los retornos tempranos de puente.
- [ArbolAnimPj](../jugador/arbol_anim_pj.gd#L257) expone tiempo del recorte ya escalado. El alta de estado puede ejecutar dos avances de tiempo cero. Un reloj adicional basado en delta duplicaría ajustes de velocidad y complicaría las pausas.
- El [inventario del 6 de diciembre](revision_animaciones_2026-12-06/medidas.json) registra 55 clips de jugadora_intermedia. Walking se asignó a walk y Running a run. Walk002 aparece en el inventario. Confirmar visualmente su dirección antes de usarlo. No se identifican claramente cuatro direcciones ni pares de frenada. Running tenía dos avisos de brazos atrasados. Documentar la pose de partida antes de atribuir esas posiciones a una nueva máscara.

### ¿Cuánto desfase esperamos?

Hipótesis para priorizar. Se usan las duraciones redondeadas del inventario, velocidad de reproducción 1, dos apoyos uniformes por ciclo y las velocidades predeterminadas de Jugador3D. Las velocidades se pueden sobrescribir al cargar. La comparación ignora pérdida del exceso de distancia, fundidos y aceleraciones.

| Rol | Duración | Intervalo por clip | Intervalo por distancia | Diferencia por paso | Diferencia tras 10 pasos |
|---|---:|---:|---:|---:|---:|
| Andar | 1,04 s | 520 ms | 0,85 / 1,6 ≈ 531 ms | 11 ms | 113 ms |
| Correr | 0,67 s | 335 ms | 1,10 / 3 ≈ 367 ms | 32 ms | 317 ms |

Al correr, la deriva teórica acumulada en diez pasos se aproxima a un intervalo completo. **Empezar por una carrera recta de diez apoyos.** El cálculo no demuestra un defecto en pantalla. Comparar eventos del mismo lado y número de ciclo para que una pisada tardía no se empareje con la siguiente.

## 3. A0 · Instrumentar antes de tocar la respuesta

1. Ampliar [captura_pasos.gd](../herramientas/captura_pasos.gd) con una ruta reproducible y entrada grabada. Aprovechar [revision_animaciones_medir.gd](../herramientas/revision_animaciones_medir.gd) para muestrear el esqueleto que carga realmente Pj3D, incluidas correcciones de postura y zancada. No modificar los recursos compartidos.
2. Registrar en output/animacion_ms, por ejecución, modelo, estado real, clip resuelto, recorte, velocidad, fotograma, tiempo de simulación, posición del cuerpo, ambos pies en mundo, orientación, contacto estimado, lado emitido, celda, superficie y causa de descarte. Guardar la semilla y la secuencia de entradas junto a la traza.
3. Medir el orden de movimiento, evaluación del árbol y actualización del esqueleto. Dibujar sobre la captura las dos plantas, posición de efecto y contador de paso. Si la pose está retrasada, emparejar eventos y pose mediante fotograma antes de ajustar marcas. Medir emisión de la llamada de sonido y distinguirla de latencia audible.
4. Anotar manualmente los primeros contactos visibles en vídeo, sin consultar los marcadores que se están evaluando. Tomar al menos 30 apoyos de cada modo y tasa para la comparación. Repetir a 30 y 60 fps. Añadir una pasada con fotogramas largos inducidos.

**Salida.** Dos secuencias de referencia y tabla por modo y fps con mediana y percentil 95 del error absoluto en ms, fallos de lado, omisiones, duplicados y deslizamiento horizontal durante apoyo estable. Si el error ya es de un fotograma o menos y el lado es correcto, limitar A1 al laboratorio y priorizar el defecto visible de mayor impacto.

## 4. A1 · Contactos propios de la jugadora

### Contrato mínimo propuesto

| Dato | Propietario | Regla |
|---|---|---|
| Perfil de apoyos | Nuevo recurso local por modelo, clip resuelto y recorte | Lado, inicio y fin en fase 0–1, marca de impacto opcional y duración de referencia |
| Muestra de reproducción | ArbolAnimPj a través de Pj3D | Identidad de reproducción, estado, posición, duración, bucle y validez |
| Permiso de emitir | Jugador3D | Desplazamiento efectivo, intención, suelo y exclusiones |
| Pisada confirmada | Un único emisor en Jugador3D | Id de reproducción, vuelta, lado, marca, punto, modo, celda y superficie |
| Respuesta | Caminar3D y selección actual de sonido | Consumir la misma pisada una sola vez |

**Autoría.** En el laboratorio marcar apoyo y despegue de cada pie usando la pose final. Empezar por el pie completo. Verificar los puntos en cámara lenta. Si el clip cambia de duración o recorte, invalidar el perfil y avisar en desarrollo. No aplicar marcas del andar normal al andar con carga. Evitar editar GLB.

**Algoritmo de evaluación.**

1. Después del choque almacenar recorrido horizontal y contexto de ese tick. Seguir actualizando la fase aunque el desplazamiento sea cero para impedir que se acumulen pasos contra la pared.
2. Si el árbol está listo y largo es positivo, calcular fase = posición / largo. Si existe perfil pero la lectura es transitoriamente inválida, suspender y reanclar. Para un clip sin perfil usar la ruta de distancia. Al cambiar de fuente limpiar el acumulador anterior.
3. En nueva reproducción inicializar el apoyo actual sin reproducir el pasado. Distinguir reinicio del mismo estado, transición, salto manual y vuelta normal. Tratar la primera huella de arranque como caso de prueba. Si se pierde un impacto real en fase cero, admitirlo solo con evidencia de entrada desde pie libre y movimiento.
4. Detectar las marcas en el tramo abierto por la izquierda y cerrado por la derecha. En una vuelta dividirlo por la costura, incluyendo el cero una sola vez. Unir apoyos que continúan por el extremo. Si la pausa no mueve la fase, no emitir. Si el avance es tan grande que la vuelta resulta ambigua, reanclar y registrar el salto en vez de generar una ráfaga.
5. Durante el fundido elegir una única fuente de impactos. Probar primero el entrante. Mantener el estado de apoyo por lado entre las dos reproducciones para evitar duplicados. Un pie solo vuelve a impactar después de liberarse. No generar eventos desde los dos avances de tiempo cero.
6. Obtener posición del pie evaluado y proyectarla sobre suelo válido. Si falta hueso, usar aproximación lateral una sola vez. Verificar límites de mapa. Preservar el tratamiento de puentes, agua, hierba y roca. En bordes, registrar la celda del pie y la del cuerpo antes de decidir si cambiar la selección sonora. No cambiar las reglas físicas del terreno.
7. Emitir solo con movimiento elegible. Bloquear aire, nado, voltereta, empuje acoplado y desplazamiento pasivo. Separar sonidos de aterrizaje. Mantener la estela continua de agua independiente de los impactos.

**Pruebas nuevas.** Añadir un evaluador puro de intervalos con casos 0,94 → 0,06, 0,25 → 0,25, dos marcas cruzadas, reinicio, fundido, lectura inválida y cambio de fuente. Ampliar [prueba_caminar.gd](../herramientas/prueba_caminar.gd) preservando su verificación explícita de distancia como prueba de respaldo. Añadir integración con reproducción real, porque las pruebas que detienen el proceso de la jugadora no ejercitan el orden de actualización.

**Criterio propuesto.** En ciclos estables, percentil 95 de emisión dentro de un fotograma de la marca visual y mejora frente a A0 cuando el error inicial exceda ese límite. Cero duplicados, omisiones o lados erróneos en las secuencias anotadas. Ninguna pisada durante dos segundos contra pared. Mismos materiales y cantidad de efectos por paso que en la referencia salvo correcciones verificadas en bordes. Si falla, desactivar por perfil y mantener la ruta anterior.

## 5. A2 · Continuidad de zancada

**Solo si A0/A1 detectan repetición de pie o deslizamiento.** Conservar la histéresis de [Jugador3D](../jugador/jugador_3d.gd#L1296). Dentro del árbol, representar la posición del ciclo mediante último impacto, próximo impacto y fracción recorrida entre ambos. Al cambiar de andar a correr buscar el tramo homólogo del mismo lado en destino. Si el pie izquierdo ha recorrido el 40 % hasta el impacto derecho, entrar al 40 % de ese tramo en el otro ciclo. La fase absoluta puede diferir entre clips.

Comprobar primero que el árbol permite fijar la entrada sin cambiar el recorte, reiniciar cada tick ni alterar otros personajes. Probar un cambio aislado dentro de ArbolAnimPj. No usar controles externos sobre AnimationPlayer. Medir aparte deslizamiento durante el apoyo central, excluyendo pivote y despegue. Si persiste en recta, calibrar longitud de ciclo propia y limitar la corrección de velocidad a locomoción. No tocar el reloj global, el movimiento físico ni la velocidad de lanzamiento.

**Salida.** Diez cambios en cada sentido, frenada sobre cada pie, giro de 90° y de 180°, hielo y salida de ralentización. Sin duplicados ni un fotograma extra de espera para responder. Buscar una reducción de al menos 25 % de la mediana de deslizamiento cuando el problema sea visible, sin empeorar el percentil 95. Si solo falla la frenada, documentar dos poses de salida y presupuestar finales propios antes de introducir IK.

## 6. B1 · Reglas del grimorio y la carga

[El libro](../jugador/casteo_libro_3d.gd#L17) ya emite señales visuales. [Lanzador3D._disparar](../magia/lanzador_3d.gd#L2007) llama a [marcar_disparo](../jugador/jugador_3d.gd#L469). Este último es el origen actual de la ventana de salida. Registrar ambos cuando existan, con un identificador de acción. La confirmación de juego sigue siendo única. No conectar una segunda creación del hechizo a la señal visual.

| Prueba | Resultado esperado |
|---|---|
| Antes de la confirmación | Sin apertura anticipada de la recuperación |
| Guardia o voltereta tras disparo normal | Interrupción inmediata conforme a las reglas actuales |
| Movimiento u otra página a 0,05, 0,10 y 0,12 s | Bloqueo antes del umbral y permiso desde el primer tick que alcance 0,10 s de juego |
| Pausa de impacto y tiempo ralentizado | La pausa no consume recuperación. Registrar tiempo real y simulado |
| Haz sostenido | Mantener el gesto mientras dure el haz |
| Interrupción y nueva acción rápida | Sin doble cierre, disparo residual, libro duplicado ni IK retenida |

Ampliar [prueba_cast_fase_a.gd](../herramientas/prueba_cast_fase_a.gd), que ya prueba varios casos. Dibujar en el laboratorio preparación, emisión, permiso y fin sobre la misma escala. Solo extraer una tabla de ventanas si hay divergencia real entre variantes. No introducir almacenamiento automático de entradas anticipadas sin decisión de diseño.

Para [CargarObjeto3D](../jugador/cargar_objeto_3d.gd#L484), contrastar la suelta medida con el primer tick de vuelo. Cubrir objeto ligero, cargado, soltar en suelo y golpe antes y después de liberar. Debe haber un propietario del objeto en cada instante, una sola transferencia y ningún fotograma con el objeto simultáneamente en mano y vuelo. Mantener independiente la ruta de consumibles.

## 7. B2 · Apuntar mientras se camina

[La ruta actual](../jugador/jugador_3d.gd#L2111) pide walk en movimiento y una pose de conjuro o lectura al parar. También compensa la escala temporal de forma distinta. [Pj3D.apuntar](../jugador/pj_3d.gd#L1571) coordina el libro y CasteoLibro3D ya regula manos y dedo. Medir primero el resultado de ese sistema activo. Añadir otra capa solo si resuelve una desviación registrada.

1. Preparar una variante de laboratorio para el gesto frontal sostenido. Comparar sistema actual, máscara de brazos y máscara de brazos con clavículas. Conservar pelvis, piernas y raíz en locomoción. Revisar columna alta solo si hace falta alcance.
2. Construir la prueba dentro del árbol único. Mantener gesto de apuntado independiente de la fase de marcha. Comprobar la ubicación del TimeScale compartido antes de compensar el tiempo de página. Para la primera prueba usar pose superior sostenida sin avanzar un segundo reloj.
3. Medir después de las correcciones de esqueleto. Dar a cada brazo un único responsable. Evitar que libro y mano se persigan mutuamente como objetivos. Al perder el estado, liberar pesos y restaurar velocidad incluso por golpe, muerte o cambio de escena.
4. Repetir quieta, avance, retroceso, diagonales, ambos laterales y giro completo en ralentización. Medir separación de mano y página durante contacto previsto, ángulo entre dedo y objetivo al señalar, deslizamiento y tiempo de disparo. Normalizar distancias por altura de personaje.
5. Conservar la variante más pequeña que mejore mano y puntería sin empeorar pies, latencia ni lectura desde cámara de juego. Si el fallo se limita a retroceso y laterales, revisar Walk002 y catalogar huecos direccionales. No intentar corregir la dirección de piernas con una máscara de brazos.

## 8. Verificación, entrega y reversión

Cada fase se entrega en un cambio independiente con capturas A/B desde cámara normal y detalle, trazas, resultados por fps y una forma de volver al comportamiento anterior. Conservar las opciones experimentales apagadas fuera del laboratorio hasta superar sus criterios. Medir tiempo de CPU por fotograma y asignaciones con el registro desactivado. Evitar búsquedas de huesos o construcción de perfiles en cada actualización.

Pruebas existentes que forman la base de regresión, desde la raíz y con Godot disponible en PATH. Repetir a 60 fps y comparar fallos con A0. La captura visual requiere ventana.

```powershell
godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_estados_anim.gd
godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_caminar.gd
godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_cast_fase_a.gd
godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_casteo_libro.gd
godot --path . --script res://herramientas/captura_pasos.gd -- output/animacion_ms
```

**Puerta final.** Sin regresiones nuevas, revisión de capturas a velocidad normal y lenta, resultados numéricos adjuntos y reversión comprobada. Si la intervención añade complejidad sin una mejora medible o visible, mantener la variante anterior. Consultar el informe de resultados para las pruebas ejecutadas y los límites del piloto.
