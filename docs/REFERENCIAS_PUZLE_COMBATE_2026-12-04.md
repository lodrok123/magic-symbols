# Puzles + combate en otros juegos: números para el generador (04/12/2026)

Encargo de Pablo: «analizar qué hacen otros juegos con mezcla de puzles + combate para crear una base de diseño para el generador. Evitar en lo posible hacer cosas a ojo (aunque el último ajuste sea así)».

**Qué es esto:** cifras medidas en otros juegos, comparadas con lo que hace hoy nuestro generador (`herramientas/generador_mapas/generador_mazmorra.gd`), y una propuesta de reglas con su rango y su origen. **No se ha tocado código.**

Complementa `REFERENCIAS_JUEGOS_2026-11-21.md` (gamefeel, hechizos y combate, sin cifras). *Mages of Mystralia* y *Echoes of Wisdom* ya están analizados en sus propios documentos y aquí no se repiten.

---

## 0. Resumen en una página

1. **Hay pocos datos medidos de verdad, pero los que hay son buenos.** Hay tres fuentes que valen como medida:
   - **VGLC**: los grafos de salas anotados a mano de 38 mazmorras de Zelda (NES, *A Link to the Past*, *Link's Awakening*). Los hemos contado nosotros con un script.
   - **Los scripts reales de Hades**: las reglas de su generador de encuentros.
   - **El recuento completo de santuarios** de *Breath of the Wild* y *Tears of the Kingdom*.

   Lo demás son citas de desarrolladores o modelos de artículos académicos.
2. **Nuestro generador no hace salas mixtas.** En los Zelda, entre el 20 % y el 33 % de las salas tienen enemigos **y** puzle a la vez. En nuestros tres bosques, el 0 %: el generador excluye a propósito las salas de puzle al repartir enemigos (`generador_mazmorra.gd:2635`). Es la diferencia más grande que ha salido.
3. **La proporción entre puzles y combate depende del tipo de nivel:**
   - **Exterior** (santuarios de BotW/TotK): unos **3,6 puzles por cada combate**. Nuestros bosques están en **3 : 1**, así que ya cuadran.
   - **Mazmorra** (Zelda clásico): del **39 % al 62 % de las salas tienen enemigos**. Para la cueva y las ruinas nos quedamos cortos si las tratamos como el bosque.
4. **La estructura de las mazmorras de Zelda es muy estable entre juegos:**
   - 3–4 bucles por mazmorra.
   - El camino más corto de la entrada a la meta pasa por el 35–50 % de las salas.
   - 4–5 puertas de llave, y unas dos veces más puertas que se abren al limpiar la sala.
   - El objeto nuevo, entre el 50 % y el 70 % del recorrido.
   - El jefe, entre el 83 % y el 97 %.
5. **Hades reparte enemigos con un presupuesto, no con un número fijo.** Cada encuentro tiene un presupuesto de dificultad que crece con la profundidad. Se reparte en oleadas, **30 / 15 / 55** con tres: la segunda deja respirar y la tercera es el clímax. Cada enemigo tiene un coste. Hay un tope de enemigos vivos a la vez, que va de 2–3 a 8. Un enemigo nuevo aparece **siempre solo primero**, en un encuentro dedicado.
6. **Lo que predice la dificultad de un puzle** (estudio con Sokoban) es cuántas veces hay que **cambiar de objetivo**, no cuántos pasos tiene la solución. Lo podemos medir con el comprobador de puzles que ya tenemos.

---

## 1. Fiabilidad de cada dato

| Etiqueta | Qué significa |
|---|---|
| **[medido]** | Lo hemos contado o calculado nosotros a partir de datos publicados (VGLC, listas completas, scripts del juego). Se puede repetir. |
| **[publicado]** | Cifra dada por el estudio, un artículo o una wiki que la saca de los datos del juego. No la hemos comprobado nosotros. |
| **[cita]** | Afirmación de un desarrollador, sin cifra. |
| **[estimación]** | Deducción nuestra. Se dice de dónde sale. |

---

## 2. Qué mezcla de salas tienen otros juegos

### 2.1 Mazmorras de Zelda (VGLC, 38 mazmorras) [medido]

VGLC es el *Video Game Level Corpus*. Cada mazmorra es un grafo de salas con etiquetas: enemigo, puzle, llave, objeto, jefe… y el tipo de cada puerta.

Cómo se ha clasificado cada sala (cada sala cuenta en una sola clase):
- **Solo combate:** tiene enemigos y no tiene puzle.
- **Mixta:** tiene enemigos y puzle.
- **Solo puzle:** tiene puzle y no tiene enemigos.
- **Premio:** solo llave u objeto.
- **Vacía:** paso, sin etiqueta.
- **Especial:** entrada, jefe o meta.

| | Zelda NES (18) | A Link to the Past (12) | Link's Awakening (8) |
|---|---|---|---|
| Salas por mazmorra, media (mín.–máx.) | 29,5 (12–66) | 35 (14–65) | 41 (21–59) |
| Salas con enemigos (cualquiera) | **62 %** | **53 %** | **39 %** |
| Solo combate | 31 % | 20 % | 18 % |
| **Mixtas** (enemigos + puzle) | **30 %** | **33 %** | **20 %** |
| Solo puzle | 10 % | 17 % | 23 % |
| Vacías / de paso | 10 % | 12 % | 14 % |
| Solo premio | 8 % | 10 % | 15 % |
| Especiales (entrada, jefe, meta) | 10 % | 9 % | 7 % |

**Tendencia:** de un juego al siguiente hay menos combate puro (31 → 20 → 18 %) y más puzle puro (10 → 17 → 23 %). Las mixtas se mantienen entre el 20 % y el 33 %.

### 2.2 Santuarios de BotW y TotK (mundo abierto) [medido, recuento de listas completas]

| | Breath of the Wild (120) | Tears of the Kingdom (152) |
|---|---|---|
| Puzle | 71 (59 %) | 79 (52 %) |
| Combate | 20 (17 %) | 22 (14,5 %) |
| «Bendición»: llegar al santuario es el reto | 29 (24 %) | 51 (34 %) |
| Puzles por cada combate | 3,6 | 3,6 |
| Segundos por santuario, al ritmo del récord mundial (contando el viaje) | ~112 s | ~118 s |

- **Uso del tiempo por santuario:** es el mínimo absoluto, al ritmo del récord del speedrun de todos los santuarios. No hay datos publicados de un jugador normal.
- **Santuarios de elemento:** 16 de los 71 de puzle de BotW (23 %) llevan un elemento en el nombre. Todos esos elementos sirven también para combatir [medido sobre los nombres].

### 2.3 Otros juegos (solo estructura o citas)

- **Death's Door:**
  - Hay 4 herramientas, y todas sirven a la vez de arma y de llave de puzle [publicado].
  - Los jugadores olvidaban cómo usar el gancho entre un puzle y el siguiente [cita, blog de Unity]. **Una mecánica que no se repite se olvida.**
- **Ittle Dew 2:** 4 armas, todas también herramientas de puzle [publicado].
- **Magicka:** 8 elementos que sirven igual para combatir que para resolver.
- **Hyper Light Drifter:** 4 zonas de 8 módulos cada una [publicado]. Su director trata cada combate «como un puzle» y se pregunta si es justo [cita].
- **Genshin Impact:**
  - Un puzle de elementos en el exterior abre una mazmorra, y dentro hay combate.
  - Más de 9 enemigos tienen un escudo de elemento que solo rompe otro elemento concreto, según una tabla fija [publicado].
- **Hades:**
  - Las trampas hacen mucho más daño a los enemigos que a la jugadora: placas de pinchos, tuberías de vapor [publicado].
  - Salas por bioma: 14, 10 y 11; jefes en las cámaras 14, 24 y 36 [publicado].
- **Lara Croft and the Guardian of Light:** 20 tumbas de reto, que son puzles opcionales; de 0 a 2 por nivel [publicado].
- **No se ha encontrado:** la proporción entre puzle y combate de Tunic, Death's Door, Minish Cap, Ocarina of Time y Divinity: Original Sin 2.

---

## 3. Estructura del nivel: puertas, bucles y posiciones [medido, VGLC]

| | Zelda NES | ALttP | LA |
|---|---|---|---|
| Camino más corto de la entrada a la meta, en salas (media) | 11,8 | 17,7 | 14,5 |
| Ese camino, en proporción al total de salas | 40 % | 50 % | 35 % |
| Puertas de llave por mazmorra | 4,2 | 5,2 | 4,0 |
| **Puertas que abren al limpiar la sala** | **8,8** | **7,6** | **10,0** |
| Paredes que se rompen con bomba | 4,7 | 0,7 | 1,8 |
| Puertas de interruptor | 0,2 | 1,3 | 2,5 |
| Puertas que piden el objeto de la mazmorra | 0,9 | 0,9 | 3,4 |
| Bucles por mazmorra (media) | 4,3 | 3,0 | 3,75 |
| Posición del objeto de la mazmorra (mediana) | 0,70 | 0,50 | 0,72 |
| Posición del jefe | 0,86–0,94 | 0,83–0,97 | 0,88–0,95 |

- **Bucles** = aristas − salas + componentes.
- **Posición** = distancia de la entrada a esa sala / distancia de la entrada a la meta. Ejemplo: 0,5 es a mitad de camino.
- **El camino más corto es una cota baja:** ignora los rodeos que obligan las llaves, así que el camino real es algo más largo.
- **La primera y la última mazmorra de cada juego:** las primeras tienen entre 12 y 31 salas y la última siempre es la más grande, con 59 a 66.

### Lo que dice la teoría sobre la estructura [publicado]

- **Unexplored** (Dormans), el ejemplo de generador de mazmorras con bucles:
  - Cada nivel tiene **1 bucle principal**, elegido entre 24 tipos, más «un par» de bucles menores.
  - Tipos de bucle: llave y cerradura en ramas distintas, atajo oculto, riesgo/premio (camino corto con muchos enemigos frente a camino largo con pocos), centro con salida cerrada por un reto…
  - Tipos de cerradura: dura (solo abre la llave), blanda (la llave solo ayuda), con plazo, que se vuelve a cerrar, de un solo sentido (un puente que se hunde)…
- **Dormans (2010)**, enseñar una herramienta en la mazmorra del bosque de *Twilight Princess*:
  1. Se presenta sola.
  2. Se repite.
  3. Se combina con otras.
  4. El jefe la pone a prueba.

  El jefe intermedio y el objeto llegan «a la mitad o a los dos tercios».
- **Generador de Zelda de Gutierrez y Schrum (2020):**
  - Esqueleto: `entrada → enemigo → llave → cerradura → enemigo → llave → puzle → cerradura → enemigo → meta`.
  - De 1 a 3 enemigos por sala.

---

## 4. Encuentros: cuántos enemigos, cuáles y en qué orden

### 4.1 Hades [medido en sus scripts: `EncounterData.lua`, `RunManager.lua`, `EnemyData.lua`]

| Bioma | Presupuesto base | + por sala de profundidad | Oleadas | Tipos de enemigo por oleada | Enemigos vivos a la vez (inicio → máx.) |
|---|---|---|---|---|---|
| Tártaro | 30 | +11 | 1–3 | 1–2 | 2,3 → 8 (+0,35 por sala) |
| Asfódelo | 170 | +25 | 2–3 | 2 | 5 → 8 |
| Elíseo | 220 | +70 | 2–3 | 2 | → 6 |
| Estigia | 900 | 0 | 3 | 2–4 | 5 → 8 |

**Cómo convierte el presupuesto en enemigos:**
- **Presupuesto del encuentro** = base + rampa × profundidad.
- **Reparto en oleadas:**
  - 2 oleadas: 50 / 50.
  - **3 oleadas: 30 / 15 / 55.**
  - 4 oleadas: 30 / 10 / 20 / 40.
- **Coste de cada enemigo:**
  - Tártaro: entre 3 (enjambre) y 15 (glotón).
  - Elíseo: entre 45 y 80.
  - Al pasar de bioma no se añaden más cuerpos: se cambian por enemigos que cuestan más.
- **Tope por tipo:**
  - 1 pesado por encuentro.
  - Invocadores: 3–4.
  - Escudo de apoyo: 2.
- **Primera oleada:** un solo tipo de enemigo. Cada oleada siguiente añade un tipo más.
- **Enemigo nuevo:**
  - Tiene un encuentro propio con 2 unidades y un tope de 2 vivos.
  - No sale mezclado en encuentros al azar hasta que se ha hecho ese encuentro de presentación.
  - Ningún encuentro de presentación antes de la profundidad 3.
- **Salas fijas del Tártaro:**
  - Tienda: entre las salas 4 y 7.
  - Minijefe: entre las 5 y 9 (del 40 % al 75 % del bioma).
  - Descanso: en la 11, justo antes del jefe.
  - Fuente de curación: una vez por partida, desde la sala 3.
- **Enemigos a distancia:**
  - 2 de los 8 tipos del Tártaro (25 %).
  - Unos 5 de los 10 del Asfódelo.
  - 2 de los 9 del Elíseo.

  [medido, clasificación nuestra de las listas]

### 4.2 Otros [publicado]

- **Binding of Isaac:**
  - Salas por planta = `mín(20, 5 + aleatorio(0,1) + piso(planta × 10/3))`.
  - Las salas especiales van en los callejones sin salida, empezando por el **más lejano** a la entrada: primero el jefe, luego la tienda y el tesoro.
  - La vida de los enemigos sube entera en las plantas 1–4, más despacio después y deja de subir en la 10.
- **Enter the Gungeon:**
  - Los grafos de nivel («flujos») están hechos a mano: 4 en el primer piso y 8 en el segundo. Se rellenan con salas sacadas de un fondo de unas 300.
  - «La mayoría de los cofres» están detrás de bucles de un solo sentido o al fondo del nivel.
- **Dead Cells:** mapa de mundo fijo, salas hechas a mano y un grafo de conceptos por bioma (longitud, salas especiales, cuánto laberinto) que el generador respeta.

---

## 5. Ritmo: tensión y descanso [publicado]

- **Director de Left 4 Dead** (Booth, GDC 2009). La intensidad sube con el daño recibido y baja sola con el tiempo. El director pasa por cuatro estados:

  | Estado | Qué hace | Duración |
  |---|---|---|
  | **Subida** | todos los enemigos que tocan | hasta que la intensidad llega al pico |
  | **Pico** | se mantiene | 3–5 s más |
  | **Bajada** | lo mínimo de enemigos | hasta que la intensidad sale del pico |
  | **Calma** | casi nada | **30–45 s**, o hasta avanzar bastante |

  Las hordas llegan cada 90–180 s y nunca durante la calma.
- **Sonancia** (Lopes, Liapis y Yannakakis, 2016). Curva de tensión sobre el camino principal:
  - **+1 por sala con monstruo.**
  - **−0,5 por sala vacía** (sin bajar de 0).

  El nivel se puntúa por lo cerca que queda su curva de una forma objetivo. Hay ocho formas: en escalada, con punto de descanso, con desenlace (el pico más alto cerca del final, pero no en el final), etc.
- **Dead Cells:** «picos dramáticos y pausas para relajarse» [cita, sin cifras].
- **Curva de interés de Schell:** sin cifras.

---

## 6. Dificultad de los puzles [publicado]

**Jarušek y Pelánek (2010), Sokoban.** Comparan cada métrica con la mediana del tiempo humano en resolver el nivel:

| Métrica | Correlación (Spearman) |
|---|---|
| Tamaño del espacio de estados | −0,07 (no predice nada) |
| Pasos de la solución más corta | 0,47 |
| Jugadas contraintuitivas | 0,69 |
| **Cambios de objeto** (cuántas veces se pasa de mover una caja a otra) | **0,74** |
| **Descomposición en 2 subproblemas** | **0,82** |

**Traducción a nuestro juego** [estimación]: la dificultad la marca **cuántas veces hay que cambiar de activador o de elemento** (brasero A → placa → brasero B), no cuánto se tarda. Nuestro comprobador (`comprobar_puzles_*.gd`) ya juega la solución, así que puede contarlo.

**Secuencia de enseñanza de Nintendo** (Hayashida, *Mario 3D*): presentar → desarrollar → giro → cierre, con una mecánica por nivel. Es la misma idea que la secuencia de Dormans (§3).

---

## 7. Comparación con nuestros niveles generados [medido en `NIVELES_BOSQUE_2026-11-26.md`]

| | BosqueGen01 | BosqueGen02 | BosqueCabana | **Total** | Referencia |
|---|---|---|---|---|---|
| Claros | 9 | 12 | 10 | 31 | — |
| Con puzle | 5 (56 %) | 7 (58 %) | 6 (60 %) | **58 %** | BotW 59 %, TotK 52 % |
| Con enemigos | 1 (11 %) | 3 (25 %) | 2 (20 %) | **19 %** | BotW 17 %; mazmorras de Zelda 39–62 % |
| **Mixtos** | 0 | 0 | 0 | **0 %** | **Zelda 20–33 %** |
| Enemigos por claro de combate | 3 | 3 | 3 | 3 | Gutierrez y Schrum, 1–3; Hades, 2,3 vivos al empezar |
| Arqueros | 0 de 6 | 3 de 9 | 2 de 6 | **24 %** | Hades: 25 % de los tipos del Tártaro |

**Lectura:**
- **El bosque ya está dentro del rango de los santuarios** (mundo abierto).
- **Le faltan los mixtos.** Todos los juegos que funcionan los tienen. Death's Door y Genshin son buenos ejemplos de lo que es un mixto ahí: el combate es el puzle, o el puzle se hace con enemigos encima.
- **La cueva y las ruinas, si van a ser mazmorras,** deberían seguir la tabla de Zelda (§2.1) y no la del bosque.

**Lo que hace hoy el generador** (`generador_mazmorra.gd:2632–2650`):
- Enemigos por sala = `área / CASILLAS_POR_ENEMIGO × fuerza × (0,6 + 0,8 × distancia / distancia máxima)`, con un tope de 5.
- Cada enemigo tiene un 30 % de probabilidad de ser arquero.
- No hay presupuesto ni coste por tipo, no hay oleadas y ningún enemigo se presenta solo primero.

---

## 8. Propuesta de base de diseño para el generador

Cada regla lleva su rango y su origen. **Lo «a ojo» queda solo para elegir un valor dentro del rango.**

| # | Regla | Rango de referencia | Origen | Pieza del generador que tocaría |
|---|---|---|---|---|
| R1 | **Mezcla de salas según el tipo de nivel.** Exterior (bosque): puzle 50–60 %, combate 15–20 %, «llegar es el reto» 25–35 %. Mazmorra (cueva, ruinas): con enemigos 40–60 %, mixtas 20–33 %, solo puzle 10–23 %, vacías 10–14 %, premio 8–15 %. | BotW/TotK; VGLC | §2 | `puzles`, `enemigos`, nuevo `mixtas` |
| R2 | **Rol de sala «mixta».** Puzle con enemigos encima, o combate que es el puzle: escudo de elemento, enemigo que es un interruptor, trampa que hay que volver contra ellos. | 20–33 % (Zelda) | §2.1, §2.3 | quitar la exclusión de `rol == "puzle"` en las plantillas que lo pidan (`; mixta si`) |
| R3 | **Puertas:** unas dos que se abren al limpiar la sala por cada una de llave; 4–5 cerraduras «duras» en una mazmorra de ~30 salas. | 7,6–10 frente a 4–5,2 | §3 | `salas_cerradas`, `barreras`, `llave` |
| R4 | **Bucles:** 1 principal + 1–3 menores; 2–4 bucles en 25–40 salas. | 3,0–4,3 por mazmorra | §3, Unexplored | `bucles_claros`, `bucles` |
| R5 | **Camino principal:** 35–50 % de las salas; el resto es opcional (premios, secretos). | 35–50 % | §3 | métrica para validar, no un parámetro |
| R6 | **Posiciones en el camino:** sello o glifo nuevo a 0,5–0,7, con 1–3 usos después; campamento o minijefe a 0,4–0,75; jefe a 0,83–0,97 con una sala de descanso justo antes. | VGLC, Hades | §3, §4.1 | colocación por `dist` |
| R7 | **Presupuesto de encuentro:** coste por enemigo, presupuesto = base + k × profundidad, con un tope de vivos que sube de 2–3 a 5–8. El coste de cada enemigo se fija midiendo cuánto tarda la jugadora en matarlo (ver §9). | Hades | §4.1 | sustituye a `área / CASILLAS_POR_ENEMIGO` |
| R8 | **Oleadas:** 1 al principio del juego, 2–3 después; con 3, reparto 30 / 15 / 55; la primera oleada con un solo tipo de enemigo. | Hades | §4.1 | campamento, salas cerradas |
| R9 | **Enemigo nuevo, primero solo:** la primera vez sale en un claro propio con 2 unidades, antes de mezclarlo con otros. | Hades | §4.1 | orden de reparto por nivel |
| R10 | **Tensión y descanso:** curva de Sonancia por el camino principal (+1 con combate, −0,5 vacía; un puzle, ¿+0,5?). Después de cada pico, al menos una sala de calma. | L4D, Sonancia | §5 | métrica para validar |
| R11 | **Secuencia de puzles dentro de un nivel:** presentar (1 mecánica, 1 cambio de activador) → desarrollar (la misma mecánica, 2–3 cambios) → giro (un segundo elemento) → cierre (con combate o con el jefe). | Dormans, Nintendo, Sokoban | §3, §6 | ordenar el catálogo por un `; dificultad` medido |
| R12 | **Repetir cada mecánica a pocas salas** de haberla enseñado; si no, se olvida. | Death's Door | §2.3 | validación |
| R13 | **Trampas a favor:** las trampas del bioma hacen más daño a los enemigos que a la jugadora. | Hades | §2.3 | diseño de trampas, no generador |
| R14 | **Siempre hay algo a la vista:** ≤ 20 % del recorrido sin ningún punto de interés en pantalla (objetivo ≤ 10 %); ningún tramo de más de 6 s corriendo (unas 2 pantallas) sin ver nada; pasillos entre salas de ≤ 3 s, y los más largos se tratan como una sala con contenido. | Zelda NES (VGLC), tiempo en cruzar una pantalla | §11 | `ancho_camino`, `sinuosidad`, `tamano_claro`, `jarrones`; contenido en los caminos |

---

## 9. Cómo medir el generador y cerrar el ajuste

Para que el último ajuste a ojo sea pequeño hacen falta tres herramientas:

1. **Medidor de mapas** (hecho, `herramientas/medir_mapas.gd`; resultados en §11). Saca para cada `.txt` generado las mismas métricas que hemos usado con VGLC:
   - mezcla de salas
   - camino principal y su proporción
   - bucles
   - puertas por tipo
   - posición del objeto y del jefe
   - curva de tensión

   Pasado por 500–1.000 semillas, da el «rango expresivo» del generador (Smith y Whitehead, 2010): un histograma con lo que sale en realidad, para compararlo con las tablas de arriba. El script del VGLC ya hace la parte del grafo (ver *Datos*).
2. **Coste de cada enemigo.** Medir en el juego, con hechizos reales como hace el comprobador de puzles, cuánto se tarda en matar a cada uno y cuánto daño hace. De ahí sale el coste de R7 sin adivinarlo.
3. **Dificultad de cada puzle.** Que el comprobador cuente los cambios de activador o elemento de su solución y lo escriba en `; dificultad`, para que R11 los pueda ordenar.

---

## 11. Medidas de nuestros mapas y densidad (añadido el mismo día)

Pablo, al jugar: «en Zelda siempre hay algo a la vista; en las últimas salas generadas he tenido que andar mucho. Esto afecta al flujo». Se ha medido.

### 11.1 El medidor

`herramientas/medir_mapas.gd`, sin interfaz. No toca el generador.

```
tools\Godot_v4.7.2-stable_win64.exe --headless --path . --script res://herramientas/medir_mapas.gd -- mapas=BosqueGen01,BosqueGen02 [semillas=N] [zoom=6] [salida=output/medidor_mapas] [detalle]
```

**Qué hace:**
- Regenera cada mapa desde su `.txt`, como las pruebas.
- Con `semillas=N`, rehace el mapa con las semillas 1..N y da la distribución de cada métrica (mín., p10, mediana, p90, máx. y % de semillas dentro del rango).
- Escribe `medidas.tsv` y `resumen.md` en la carpeta de salida.

**Qué mide:**
- Las métricas del §2–§3: mezcla de salas, camino principal, bucles, puertas, posiciones y tensión.
- La densidad:
  - Puntos de interés (PdI) por cada 100 casillas: enemigos, cofres, jarrones, braseros, piezas de puzle, salidas…
  - Duración de los pasillos.
  - Un paseo casilla a casilla con la vista de la cámara centrada en la jugadora, por dos recorridos:
    - de la entrada a la meta;
    - visitando todas las salas.

**De dónde salen los datos de la cámara y de la jugadora:**

| Dato | Valor | Origen |
|---|---|---|
| Zoom de serie | 6 | `prueba_test2.gd` |
| Inclinación | 45° | `prueba_test2.gd` |
| Lado de una casilla | 2,3 u | `generador_mazmorra.gd:3912` |
| **Vista sobre el suelo** | **4,64 × 3,69 casillas** | calculado; comprobado con una captura del juego |
| Velocidad corriendo | 3,0 u/s = 1,30 casillas/s | `jugador_3d.gd` |
| **Tiempo en cruzar la vista corriendo** | **3,6 s × 2,8 s** | calculado |

**Límites:**
- La visibilidad no tiene en cuenta que las paredes tapen la vista.
- Árboles, helechos y matas no cuentan como punto de interés. Se mide lo que se puede usar o combatir, no lo que adorna.
- `bucles` cuenta los «agujeros» del mapa que se pueden rodear andando. En la cueva cuenta cada columna de 4 o más casillas, así que sale alto (62). En cuevas sirve más `bucles_zonas` (el grafo de salas más zonas de paso), que da 10.
- En el modo `semillas`, los mapas que llevan los puzles puestos a mano (los bosques) se regeneran sin ellos.

### 11.2 Referencias de densidad [investigación]

- **Pantalla de Zelda:**
  - NES: 16 × 11 casillas; ALttP: 256 × 224 px; Link camina a 1,5 px por fotograma.
  - **Una pantalla se cruza en 2–3 s.** Nuestra vista se cruza en 3,6 × 2,8 s: a escala de tiempo, es como una pantalla de Zelda.
- **Contenido de las mazmorras de Zelda NES:**
  - **Entre el 88 % y el 93 % de las salas tienen algo** [medido en VGLC].
  - Las salas van puerta con puerta, **sin pasillos**.
- **Mundo abierto:** la «regla de los 40 s» de *The Witcher 3*: algo de interés cada 40 s. Hay medidas de aficionados (Skyrim 36 s, Witcher 3 32 s) que no explican el método. Es un techo exterior, no un objetivo para mazmorras.
- **Halo, «30 segundos de diversión»:** en realidad son bucles anidados de 3 s, 30 s y 3 min (Griesemer).
- **No se ha encontrado** ninguna cifra publicada de densidad de *Breath of the Wild* (la charla del CEDEC 2017 no da números), ni de Hades, Death's Door o Tunic.

**Rangos que se han puesto en el medidor** (`REF_DENSIDAD`):

| Métrica | Rango |
|---|---|
| % del recorrido sin nada en pantalla | 0–20 (objetivo ≤ 10) |
| Tramo ciego más largo | ≤ 6 s (unas 2 pantallas) |
| Segundos por cada PdI nuevo | 2–6 [estimación] |
| Pasillo medio | ≤ 3 s [estimación] |

### 11.3 Resultados (zoom 6, corriendo)

| | BosqueGen01 | BosqueGen02 | BosqueCabana | CuevaPrueba | RuinasPrueba | MazmorraGen | Rango |
|---|---|---|---|---|---|---|---|
| Salas | 9 | 12 | 10 | 26 | 13 | 6 | — |
| % mixtas | 0 | 0 | 0 | 0 | 0 | 0 | 20–33 (mazmorra) |
| % con enemigos | 22 | 25 | 20 | 12 | 15 | 33 | 14–20 exterior · 39–62 mazmorra |
| % de las salas en el camino principal | 56 | 33 | 40 | 12 | 46 | 33 | 35–50 |
| Bucles (agujeros que se rodean) | 3 | 8 | 2 | 62 | 0 | 0 | 2–5 |
| PdI por 100 casillas, **dentro** de las salas | 5,6 | 5,1 | 4,8 | 3,1 | 3,3 | 12,4 | — |
| PdI por 100 casillas, **fuera** de las salas | **0** | **0** | **0** | **0** | **0** | 0,8 | — |
| Pasillo medio / máximo (s) | 13,9 / 45 | 12,3 / 26 | 9,5 / 19 | 122 / 481 | 0,8 / 0,8 | 9,6 / 21 | ≤ 3 |
| Entrada → meta: % sin nada en pantalla | 83 | 92 | 80 | 93 | 80 | 80 | ≤ 20 |
| Entrada → meta: tramo ciego más largo, en s (pantallas) | 31 (9,6) | 47 (14,7) | 35 (10,8) | 77 (24) | 24 (7,5) | 9 (2,9) | ≤ 6 s |
| Visitar todo: % sin nada en pantalla | 72 | 92 | 93 | 93 | 85 | 65 | ≤ 20 |
| Visitar todo: tramo ciego más largo, en s (pantallas) | 25 (7,7) | 61 (19) | 51 (16) | 123 (38) | 42 (13) | 10 (3,1) | ≤ 6 s |
| Visitar todo: s por cada PdI nuevo | 6,5 | 17 | 20 | 40 | 24 | 9,4 | 2–6 |
| Visitar todo: duración (s) | 130 | 259 | 245 | 636 | 219 | 47 | — |

**MazmorraGen con 20 semillas** (lo que da el generador en general con esos parámetros):

| Métrica | Mediana | Rango p10–p90 | Semillas dentro del rango de referencia |
|---|---|---|---|
| % sin nada en pantalla (entrada → meta) | 74 | 61–89 | **0 %** |
| Tramo ciego más largo (s) | 12 | 9–22 | 5 % |
| Pasillo medio (s) | 6,1 | 4,5–12 | 0 % |
| % mixtas | 0 | — | 0 % |
| % con enemigos | 27 | 20–33 | 0 % (mazmorra) |

### 11.4 Lectura

1. **Lo que notaste jugando es real y tiene medida.** En los tres bosques, entre el **72 % y el 93 %** del recorrido va sin ningún punto de interés en pantalla. Hay tramos de **25 a 61 s seguidos sin ver nada**, que equivalen a 8–19 pantallas de Zelda vacías. En Zelda ese tramo sería de 2–3 s.
2. **El vacío está sobre todo en los caminos.** Fuera de los claros hay **0 puntos de interés** en todos los mapas del generador, y un camino medio dura 10–14 s corriendo (hasta 45 s). En Zelda no existen los pasillos.
3. **Dentro de los claros también es escaso.** Un claro mide unas 5 pantallas y tiene 3–7 puntos de interés: aproximadamente uno por pantalla, y casi todos agrupados en el puzle. Zelda tiene al menos uno en el 90 % de sus pantallas y los reparte por la sala.
4. **Lo que cambiaría las cifras** (propuesta, sin hacer):
   - Caminos más cortos: claros más juntos y menos `sinuosidad`.
   - Contenido en los caminos, como pequeños sucesos: jarrones, setas, un goblin suelto, una roca empujable, un rastro.
   - Claros más pequeños, o el contenido repartido por todo el claro y no solo en la plantilla del puzle.

   La regla **R14** del §8 lo recoge. Cada cambio se puede comprobar con el medidor antes de jugarlo.

---

## 10. Lo que no se ha encontrado

- La proporción entre puzle y combate en Tunic, Death's Door, Minish Cap, Ocarina of Time y Divinity: Original Sin 2.
- Tiempos medios de un jugador normal por puzle o por combate. HowLongToBeat no deja consultarse de forma automática.
- Enemigos por sala en los Zelda: VGLC dice si una sala tiene enemigos, pero no cuántos.
- Una regla publicada de superficie de arena por enemigo.
- Las estadísticas del artículo *Sampling Hyrule* (Summerville y Mateas): la página bloqueó la descarga.

---

## Fuentes

**Datos medidos por nosotros:**
- VGLC: https://github.com/TheVGLC/TheVGLC (carpetas *Graph Processed* de Zelda, ALttP y LA). Artículo: https://arxiv.org/pdf/1606.07487
- Scripts de Hades (copia de terceros de los Lua del juego publicado): https://github.com/zhang-wen-guang/Hades (`EncounterData.lua` líneas 3–10 y 33–34, `RunManager.lua`, `EnemyData.lua`, `RoomDataTartarus.lua`)
- Santuarios de BotW: https://thonky.com/zelda-breath-of-the-wild/shrine
- Santuarios de TotK: https://gamertagmythras.com/blog/zelda-tears-of-the-kingdom/totk-shrines-trial-types-by-region
- Récords de speedrun: https://www.speedrun.com/api/v1/leaderboards/botw/category/wkpqmw8d · https://www.speedrun.com/api/v1/leaderboards/totk/category/vdog9112

**Artículos y charlas:**
- Dormans 2010: https://pcgworkshop.com/archive/dormans2010adventures.pdf
- Unexplored: https://www.boristhebrave.com/2021/04/10/dungeon-generation-in-unexplored/
- Smith y Whitehead 2010: https://www.pcgworkshop.com/archive/smith2010analyzing.pdf
- Gutierrez y Schrum 2020: https://arxiv.org/pdf/2001.05065v2
- Liapis et al.: https://antoniosliapis.com/papers/multi-segment_evolution_of_dungeon_game_levels.pdf
- Sonancia: https://antoniosliapis.com/papers/framing_tension_for_game_generation.pdf
- Booth, Left 4 Dead (GDC 2009): https://cdn.fastly.steamstatic.com/apps/valve/2009/GDC2009_ReplayableCooperativeGameDesign_Left4Dead.pdf
- Jarušek y Pelánek 2010: https://www.fi.muni.cz/~xpelanek/publications/stairs2010-final.pdf
- Hoffstetter, ritmo de encuentros: https://www.gamedeveloper.com/design/the-art-and-science-of-pacing-and-sequencing-combat-encounters
- Nintendo en cuatro pasos: https://www.mcvuk.com/development/video-nintendos-level-design-secrets-in-four-steps

**Wikis y blogs:**
- Isaac: https://bindingofisaacrebirth.wiki.gg/wiki/Level_Generation · https://bindingofisaacrebirth.wiki.gg/wiki/Stage_HP
- Gungeon: https://www.boristhebrave.com/2019/07/28/dungeon-generation-in-enter-the-gungeon
- Dead Cells: https://deepnight.net/tutorial/the-level-design-of-dead-cells-a-hybrid-approach/
- Hades: https://kotaku.com/hades-level-design-is-less-random-than-it-seems-1845254545 · https://hades.fandom.com/wiki/Chambers_and_Encounters
- Death's Door: https://blog.unity.com/games/crafting-intricate-environments-deaths-door
- Genshin, escudos: https://library.keqingmains.com/combat-mechanics/enemy-mechanics/enemy-shields-armor
- Hyper Light Drifter: https://www.gamedeveloper.com/design/how-i-hyper-light-drifter-i-balances-difficulty-with-fairness

**Datos:** el script que cuenta VGLC y los grafos descargados están en la carpeta temporal de esta sesión (`stats2.py`), fuera del repositorio. Si se hace el medidor de §9, conviene rehacerlo dentro de `herramientas/`.
