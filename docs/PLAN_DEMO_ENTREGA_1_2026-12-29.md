# Entrega I de la demo, en detalle (29/12/2026)

> Detalle de la primera entrega de [PLAN_DEMO_2026-12-29](PLAN_DEMO_2026-12-29.md). Pablo, 29/12: «vamos a revisar la entrega 1 e ir puliéndola para ir progresivamente puliendo cada entrega de forma que no tengamos que volver».
> Cada tarea dice qué hay hoy, qué falta y qué prueba la cierra. Lo de «qué hay hoy» se leyó en el código el 29/12; lo que además se lanzó está en el §1. Es una propuesta de Claude: Pablo la corrige antes de empezar.

**Para qué sirve esta entrega:** que desde la Entrega II cualquier cambio se pueda comparar con lo de antes, y que ninguna entrega se pare por una pregunta sin contestar.

## 0. Cómo va (30/12/2026)

| Tarea | Estado |
|---|---|
| I-1 Barrido | **Hecho** (`f091cfc17`): trece niveles de trece en verde |
| I-2 Inventario | **Hecho** (`30e98fea3`): 64 cofres, tabla en `RUTA_DEMO.md`. Queda una pregunta para Pablo (MS-1125) |
| I-3 Hondero | Hecho; Pablo cierra MS-1111 |
| I-4 Glifos | **Hecho** (`6eaeaa24a`). La prueba encontró un fallo real: los glifos ganados se perdían en Monte Sumicio. Arreglado |
| I-5 Salas sin salida | **Hecho** (`8a9b01834`, [SALAS_SIN_SALIDA](SALAS_SIN_SALIDA_2026-12-30.md)): los doce mapas sin fallos; el montacargas de La ladera, arreglado el 31/12 (MS-1135). Dos salas del Bosque 03, sin veredicto |
| I-6 Primer tramo | **Hecho** (`6f39d0280`): de «Nueva partida» a la puerta del Bosque 01. Hay que repetirlo cuando Pablo cierre la cueva |
| I-7 Métricas | **Hecho** (`a6f3602ea`). Falta la partida de Pablo |
| I-8 Decisiones y código | Sin empezar; pide respuestas de Pablo (MS-1059, MS-1062, MS-688) |
| I-9 Tablero por entregas | Sin empezar |
| Partida de referencia | La juega Pablo |

Nada de esto está jugado. El barrido se pasó con cambios sin confirmar de otras sesiones en la copia (mapas del Bosque 01, Bosque 02 y Puesto): se repite cuando entren.

## 1. Línea base del 29/12

> Es la foto de partida. La del 30/12 (`output\pruebas_ruta\2026-12-30_052104.md`) da los trece en verde, y **todos los rojos de la tabla eran de la prueba**, no de los niveles; tampoco los dos que aquí salen como posibles fallos reales.

Barrido de la ruta del 29/12 a las 13:29, con los cinco subniveles pasados a mano (`output\pruebas_ruta\2026-12-29_132905.md`). **Sale bien un nivel de doce.** Se pasó con otras sesiones trabajando en la copia: el mapa del Bosque 01 tenía cambios sin confirmar de otra sesión, así que su fila no es limpia.

| Nivel | Hoy | El 26/12 | Qué falla | Lectura provisional |
|---|---|---|---|---|
| Cueva de Terra Fina | Error de script | Bien | `prueba_nivel_ruta.gd:212`: un cofre montado no tiene la propiedad `glifo` o `sello` y la prueba se rompe | Fallo de la prueba; no llega a mirar el nivel |
| Bosque 01 | 3 fallos | Bien | Los braseros de `cats22` no casan con el plano; el plano no tiene camino a la salida al Bosque 02 ni, viniendo de él, a la de la cueva | Probablemente de la prueba: según MS-1112, en el mapa de texto las piezas están en su sitio y el plano llega a las dos salidas. Falta saber qué plano lee la prueba |
| Bosque 02 | 3 fallos | 3 fallos | A pie no se llega a `cat8_cofre` | Sin mirar. Mapa provisional: se rehace en la IV |
| Bosque 03 | 7 fallos | 4 fallos | Sin camino al hogar; viniendo de la cueva, sin camino a la salida al bosque ni a los cofres de Suelo y Carga; `cat14_cofre` | El hogar lo abre una escena: la prueba no lo sabe. La vuelta desde la cueva **puede ser real** |
| Cueva del Canouro | 1 fallo | 1 fallo | No encuentra la salida de vuelta | La salida aparece al dejar la carta: la prueba no lo sabe |
| Monte Sumicio | 4 fallos | 4 fallos | La salida a Gondemunde «no existe» | Solo existe con el agua: la prueba no lo sabe |
| Gondemunde, patio | 96 fallos | 40 fallos | Desde la entrada de Sumicio no se llega a las salidas de las casas | Sin mirar. Ha crecido desde el 26/12 |
| Casas | 56 fallos | No se pasaba | De una casa no se llega a la salida de otra | Las casas son salas sueltas: la prueba no lo sabe |
| Prisión Moura | Bien | No se pasaba | — | — |
| Torre de Hedra | 3 fallos | No se pasaba | 8 de 12 tramos de escalera; no se llega al cofre de la tierra ni a la salida de la grúa | Sin mirar |
| La ladera | 6 fallos | No se pasaba | No se llega a dos cofres | Sin mirar; son salas de cuestas |
| Las terrazas secas | 4 fallos | No se pasaba | Sin camino a la salida de arriba ni a un cofre | Sin mirar |

En las tres tablas que se conservan (26/12 y dos del 29/12) el barrido no ha salido entero en verde ninguna vez. Las cinco primeras filas coinciden con la pasada de las 2:30 de otra sesión, que está apuntada en MS-1112; las otras siete son nuevas de esta pasada.

**Lo que esto cambia:** hoy el barrido no sirve de línea base. Un rojo no dice si la ruta está rota o si la prueba no conoce una regla del juego. Antes de medir nada más, hay que dejarlo de fiar (I-1).

## 2. Tareas

Quién: **S** = código, lo escribe un subagente Sonnet con encargo completo; **C** = análisis o documento, Claude; **P** = Pablo.

### I-1. Un barrido de la ruta del que fiarse · C clasifica, S arregla

Es la tarea más larga de la entrega y va la primera: las demás se miden con ella.

- **Hoy:** un nivel bien de doce (§1). Además, `herramientas/pruebas_ruta.py` saca la lista solo de `Niveles.RUTA_DEMO`: ocho niveles, con el tránsito al pantano y sin ningún subnivel. La prueba por nivel ya acepta los subniveles; si se le pasan a mano, el lanzador avisa de que «no están en la ruta», y el aviso es engañoso.
- **Falta, en este orden:**
  1. Arreglar el error de script de la cueva (`prueba_nivel_ruta.gd:212`), que tapa todo lo demás de ese nivel.
  2. Abrir cada rojo de la tabla y ponerlo en uno de tres montones: la ruta está rota, la prueba no conoce una regla, o es de un cambio a medias de otra sesión.
  3. Enseñar a la prueba las reglas que le faltan, sin aflojarla: salidas que aparecen con una escena o una marca de partida (el hogar, la carta del Canouro, el agua de Sumicio), salas sueltas dentro de un mismo mapa (las casas) y cofres detrás de un puzle de física.
  4. Arreglar en el juego lo que esté roto de verdad. Los candidatos más serios: en el Bosque 03, la vuelta desde la cueva hasta la salida al bosque; en el patio de Gondemunde, la llegada desde Sumicio (de 40 fallos a 96 en tres días).
  5. Que el lanzador recorra también los de `Niveles.SUBNIVELES` y corregir el aviso.
- **Lo del Bosque 02 no se arregla aquí:** el mapa es provisional y se rehace en la Entrega IV. Su fallo se apunta como conocido, con su tarjeta.
- **Hecho cuando:** `tools\pruebas_ruta.cmd --lista` da trece niveles y el barrido completo sale en verde, salvo lo apuntado como conocido con tarjeta y entrega.

### I-2. Inventario real de mapas y recompensas · C

- **Hoy:** `prueba_reparto_cofres.gd` cuenta **62** cofres (25 comunes, 16 raros, 15 épicos, 6 legendarios) en ocho mapas. `DECISIONES_VIGENTES.md` dice 61. La prueba no mira Monte Sumicio, la cueva del Canouro, el patio de Gondemunde ni las terrazas.
- **Falta:** una tabla única, por mapa, de cofres por calidad, glifos y sellos, fragmentos de savia y de tintero, recetas y gemas; y decir qué premios tienen los cuatro mapas que la prueba no mira.
- **Hecho cuando:** la tabla está en `RUTA_DEMO.md`, la cifra de `DECISIONES_VIGENTES.md` coincide y la prueba cubre todos los mapas de la ruta que tienen cofres.

### I-3. El hondero · hecho, falta cerrar la tarjeta

- **Medido el 29/12:** `prueba_hondero`, 0 fallos y 80 comprobaciones bien en dos pasadas seguidas (14:03 y 14:06). El fallo del punto 10 de MS-1111 (la flecha con Rebote no le prende) ya no sale tras el cambio de la aspillera.
- **Falta:** que Pablo dé por cerrada MS-1111. No queda trabajo.

### I-4. Los glifos ganados no se pierden · S

- **Hoy:** solo el **muro** tiene prueba de «ganado en su cofre, guardado y cargado» (`prueba_reparto_cofres.gd`). No hay ninguna para rebote, buscar, suelo ni carga, ni tras cargar ni tras viajar. Haz y muro quedan además tapados: el Bosque 01 los da por tabla aunque no se hayan ganado.
- **Falta:** una prueba que, por cada glifo y sello de la ruta, abra su cofre de verdad, guarde, salga, cargue, viaje al nivel siguiente y mire que sigue en el libro y que se puede escribir.
- **Hecho cuando:** esa prueba pasa para haz, muro, rebote, buscar, suelo, carga, agua y tierra.

### I-5. Ninguna sala se queda sin salida · C, luego S

- **Hoy:** hay una docena de pruebas sueltas de barriles y rocas que vuelven a su sitio, de rejas resueltas que siguen abiertas y de «El cebo». No hay ninguna general para toda la ruta.
- **Falta:** primero, una lista por mapa de todo lo que se puede perder, romper o gastar en una sala (barril, roca, caja, cuerda, agua, enemigo que hace de pieza) y qué lo devuelve. Después, una prueba que recorra esa lista: pierde cada pieza y mira que vuelve o que la sala sigue teniendo salida.
- **Hecho cuando:** la lista no tiene ninguna pieza sin regla de vuelta y la prueba pasa en los mapas de la ruta.
- **31/12:** la lista está completa y la prueba es `prueba_sin_salida`. Pasa en los doce mapas; el único fallo, el montacargas de La ladera, se arregló el mismo día (MS-1135). `cat14` y `cat15` del Bosque 03 quedan sin veredicto: la búsqueda no se acaba.

### I-6. El recorrido real, por tramos que se pasan la partida · S

- **Hoy:** no hay ninguna prueba que vaya de «Nueva partida» al final sin estados puestos a mano.
  - `prueba_ruta_demo.gd` viaja los nueve tramos, pero fuerza el final en el pantano, usa las salidas por llamada, pone flags, vence al Canouro de un golpe de 9999 y se teletransporta.
  - `prueba_final_gondemunde.gd` prueba el final de serie, no el recorrido.
  - `prueba_ruinas01_recorrido.gd` anda y resuelve obras, prisión y torre, pero recibe a mano rebote, buscar y suelo y quita los enemigos del patio.
  - `recorrido_demo_c.gd` anda y combate desde la cueva vacía hasta el Bosque 02, pero parece desfasada: exige el mismo equipo todo el camino y la cueva ahora da haz y muro.
- **Propuesta:** no una prueba enorme, sino tramos encadenados. Cada tramo empieza con la partida que guardó el anterior, así nadie pone estados a mano. En esta entrega se hace el primero (de «Nueva partida» a la puerta del Bosque 01, abriendo los cofres de haz y muro y venciendo al Xigantón) y el mecanismo de pasar la partida. Cada entrega posterior añade su tramo como parte de su «hecho cuando».
- **Límite aceptado** (Pablo, 30/12: «Protegida medimso en playtest»): los jefes se vencen con daño real pero con la vida de la jugadora protegida, y eso se dice en la cabecera. Si el combate es justo se mide en los playtests.
- **Ojo con el primer tramo:** la cueva cambia de enemigos (solo limos) y Pablo la está ajustando. El tramo se escribe cuando el mapa esté quieto.
- **Hecho cuando:** el tramo de la cueva pasa partiendo del menú y deja la partida que usará el tramo del Bosque 01.

### I-7. Las métricas que faltan · S

El registro de partida está encendido de serie, también en la build, y `herramientas/metricas_partida.py` ya da tiempo por zona, hechizos por receta, impactos sin reacción, fallos al lanzar, daño, muertes, enemigos caídos, atascos y cómo se resolvió cada sala.

| Métrica pedida | Estado | Qué hay que hacer |
|---|---|---|
| Tiempo por sala | Parcial | Ver «zonas sin nombre», abajo |
| Tiempo hasta el primer intento | Se puede calcular | De la entrada en la sala al primer hechizo lanzado allí. No cuenta empujar ni el golpe F |
| Hechizos utilizados | Ya está | — |
| Impactos válidos y fallidos | Ya está | — |
| Apertura de pistas | Fuera | Pablo, 30/12: el juego no tiene pistas. En su lugar, el tiempo de atasco por sala, que el resumen ya da |
| Abandono de puzles | Se puede calcular | Entrar y salir sin el evento que cierra la sala |
| Reintentos | Ya se registra | El resumen aún no lo usa |
| Muertes | Ya está | — |
| Cofres ignorados | Se puede calcular | Falta apuntar al entrar los cofres ya abiertos, o saldrían como ignorados los de otra sesión |
| Retrocesos entre salas | Se puede calcular | Sin contar las dos vueltas que la ruta pide (Bosque 02 y el puesto) |
| Tiempo con el grimorio | Falta el evento | El juego ya cuenta esos segundos en sus estadísticas; no los escribe en el registro |

Tres arreglos sin los que lo anterior sale mal:

- **Zonas sin nombre.** `GondCasas`, `GondPrision`, `GondTorre`, `GondTerrazas`, `Ruinas_01` y `CuevaCanouro` no tienen zonas con nombre, y Monte Sumicio no tiene zonas. En esos mapas todas las salas salen juntas bajo el nombre de su luz. Hay que nombrarlas.
- **La última sala de cada nivel se pierde.** Al cambiar de nivel no se apunta el tiempo de la zona en la que estaba.
- **Comparar partidas.** Hoy cada partida da un resumen suelto. Falta una fila por nivel y partida en un archivo común (`metricas\historial.csv`), con el commit, para ver si un cambio mejora o empeora.

**Hecho cuando:** de una partida de Pablo sale un resumen con las diez métricas que quedan y su fila en el historial.

### I-8. El documento de decisiones y el código dicen lo mismo · C

- **Hoy:** MS-1059 lista ocho puntos en que no coinciden. MS-1062: el primer libro tiene tope de 6 y la decisión dice «sin tope». Y `RUTA_DEMO.md` da el Brazal tras vencer al Canouro mientras `DECISIONES_VIGENTES.md` lo da en la cabaña, antes (MS-688).
- **Falta:** que Pablo conteste cada punto y corregir el lado que esté mal.
- **Hecho cuando:** MS-1059 y MS-1062 cerradas.

### I-9. El tablero, repartido por entregas · C, corrige P

- **Hoy:** 139 tarjetas en «Para probar», 56 en «Para revisar», 114 en «Por hacer», 20 en «En curso».
- **Falta:** una etiqueta por entrega (I a VIII) o el paso a «Después de la demo». Claude propone el reparto entero y Pablo corrige lo que no cuadre.
- **Hecho cuando:** ninguna tarjeta de esas cuatro listas está sin entrega.

## 3. Lo que ha decidido Pablo en esta entrega (30/12)

Las siete preguntas están contestadas y escritas en `DECISIONES_VIGENTES.md`.

| N.º | Pregunta | Respuesta de Pablo | Qué cambia |
|---|---|---|---|
| D1 | Largo del haz | «Lo dejaba a 2 casillas y le daria el uso de ataque mas cercano» | Ya estaba encendido desde el 29/12 por otra sesión. El haz es el ataque de cerca |
| D2 | ¿Mantener la tecla sostiene el chorro? | «Si siempre. Pero consume mas tinta» | Encendido en todo el juego. Sostenerlo cobra la mitad del coste de la página por segundo; si pide más, falta el número |
| D3 | Goblins: velocidad, arquero e IA | «debemos buscar otras opciones que no sean aumentar su velocida como darle a los guerreros escudos siempre (de madera o metal)» · «Si» · «Si enciendela» | El guerrero no corre y lleva escudo siempre. Arreglados los dos fallos del arquero. IA nueva y reglas de daño R1 a R5, encendidas |
| D4 | ¿Pistas que se piden? | «No, de cara al juego no debe haber pistas. Si un puzzle no esta claro entonces el problema es del diseño. Medimos el tiempo» | La métrica de pistas sale de I-7; los atascos se miden por tiempo |
| D5 | ¿Limos en la cueva? | «En la ruta de la cueva solo debe haber limos» | La cueva, solo limos; los goblins se prueban en el bosque. La cueva la ajusta Pablo |
| D6 | Gatipedros | «Quiero plantearlo como un pequeño tutorial» | Tutorial de varias situaciones cortas, dentro de TerraFina cuando esté terminada. Sus salas pasan por el laboratorio |
| D7 | Jefes en el recorrido automático | «Protegida medimso en playtest» | I-6 se hace con la vida protegida |

Quedan dos cosas por confirmar, que no paran nada: si los goblins guerrero y arquero salen del todo de la cueva (y qué limos entran), y si «más tinta» pide subir el coste de sostener el chorro.

## 4. Lo que juega Pablo en esta entrega

- **La cueva, con todo encendido.** Pablo la está ajustando para probarlo junto; los goblins, después, en el Bosque 01.
- **La partida de referencia (propuesta).** La ruta entera sigue sin jugar de un tirón. Una partida de Pablo de la cueva a donde llegue, con las métricas nuevas, es la base contra la que se compara todo lo que venga. Como mínimo, la cueva y el Bosque 01, que son las dos entregas siguientes.

## 5. Orden dentro de la entrega

1. I-1: sin un barrido del que fiarse no hay línea base. I-3 ya está.
2. I-7: las métricas, para que la partida de referencia ya las lleve.
3. Pablo juega la cueva con todo encendido y la partida de referencia. Mientras tanto, I-2, I-8 e I-9, que son de documentos.
4. I-4, I-5 e I-6: las tres pruebas nuevas.

Lo que no depende de Pablo (I-1, I-7, I-2, I-9) puede empezar ya. La partida de referencia espera a I-1 e I-7.

## 6. Hecho cuando

- El barrido de trece niveles pasa, o cada fallo tiene tarjeta y entrega asignada.
- Las pruebas nuevas de I-4, I-5 e I-6 pasan.
- Hay una partida de referencia de Pablo con su resumen y su fila en el historial.
- D1 a D7 están contestadas y escritas en `DECISIONES_VIGENTES.md`. **Hecho el 30/12.**
- El tablero está repartido por entregas.
