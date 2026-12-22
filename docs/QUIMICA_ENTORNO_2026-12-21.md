# Química del entorno: revisión y mejoras (21/12/2026)

Encargo de Pablo: revisar el sistema de química, detectar puntos de mejora e implementarlos, con ideas de otros juegos y pensando en bosque, ruinas y cueva.

**Verlo jugando:** `tools\probar_muestrario_reactivos.cmd quimica` (quince piezas con demostración automática; de la 9 a la 15, el agua).

## Qué fallaba

Las reglas de cada pieza funcionan. Lo que faltaba era que se hablaran entre ellas:

1. **La tabla de materiales existía, pero el seto, el tronco y el barril no la obedecían** en 13 casos. Pablo decidió el 17/12 que manda la tabla y estaba sin montar.
2. **El gas solo prendía con un hechizo.** Un brasero encendido dentro de la nube no hacía nada, y el gas ardiendo no quemaba nada.
3. **La explosión del barril rompía y hería, pero no prendía**: ni el tronco pegado, ni la hierba, ni el gas.
4. **El choque térmico solo existía en una piedra especial** (`termica=si`). El muro agrietado de siempre ignoraba el fuego.
5. **La previsión no enseñaba el calor ni el choque térmico**, y del barril solo decía «Activa».
6. Fallo encontrado de paso: al romperse una roca al rojo, su luz se quedaba encendida sobre la casilla vacía.

## De dónde salen las ideas

| Juego | Idea | Qué se ha tomado |
|---|---|---|
| Zelda: Breath of the Wild | Los elementos cambian el estado de los materiales, y también actúan unos sobre otros | La tabla por material manda y vale para lo que no lanza la jugadora (tinaja, explosión, gas) |
| Divinity: Original Sin 2 | Nubes de veneno que arden y explotan; el agua apaga y moja | El gas como mecha; el barril mojado corta la cadena |
| Zelda: Tears of the Kingdom | Reglas pocas y generales que se multiplican entre sí; el agua lleva cosas, el vapor y las esporas tapan la vista | El agua del mapa apaga y empapa, la resina flota ardiendo, el vapor corta la vista, el bejín revienta en esporas |
| Noita | Reacciones sencillas que se encadenan solas | Encadenar lo que ya hay, sin elementos ni estados nuevos |

Lo que **no** se ha copiado: superficies que cubren media pantalla. Sigue la regla del 6/11 (suelo legible, propagación con topes).

Fuentes de Tears of the Kingdom: la charla «multiplicative gameplay» de la GDC 2024 ([TechSpot](https://www.techspot.com/news/102483-nintendo-explains-philosophy-behind-zelda-physics-gdc.html), [Shacknews](https://shacknews.com/article/139210/zelda-totk-gdc-2024-panel-recap)) y la seta de humo ([samurai-gamers](https://samurai-gamers.com/zelda-tears-of-the-kingdom/puffshroom-location-and-effects/)). Las reglas concretas del agua son diseño propio, no una copia comprobada del juego.

Fuentes: [GDC 2017 en Engadget](https://www.engadget.com/2017/03/12/breath-of-the-wild-gdc-talk/), [GamesBeat](https://gamesbeat.com/the-legend-of-zelda-breath-of-the-wild-makes-chemistry-just-as-important-as-physics/), [Divinity: combinaciones](https://www.gamepressure.com/originalsinii/environmental-effects-and-combinations/zea274), [Divinity: nubes](https://www.gamepressure.com/originalsinii/clouds-and-combinations/zfa275), [Noita: reacciones](https://noita.wiki.gg/wiki/Documentation:_Reaction).

## Qué hay ahora

### Bosque: la madera y lo vegetal obedecen a su material

| | Agua | Hielo | Rayo | Viento | Tierra |
|---|---|---|---|---|---|
| **Seto** | se moja 12 s y reverdece si estaba chamuscado | congelado 6 s | nada | se mece y deja pasar el viento | nada |
| **Tronco** | se moja 12 s | escarcha 6 s | chamuscado, sin arder | nada | astillado: arde en la mitad de tiempo |
| **Barril** | se moja 12 s | escarcha 6 s | explota (es pólvora) | nada | media mecha |
| **Barril encendido** | se apaga | se apaga | — | media mecha | — |

- Mojado, congelado o con escarcha **no prende**: ni por contagio ni por una explosión. El primer fuego solo lo seca.
- Sirve de cortafuegos y para cortar una cadena de barriles.

### Cueva y bosque: el gas es una mecha y la explosión prende

- Una llama del mapa (arbusto ardiendo, brasero o fogata encendidos) o un enemigo que arde prende la nube que lo cubre. El fuego pasa a la nube que toque.
- El gas que arde prende arbustos, troncos, barriles y enemigos. **A la jugadora no la quema**: ya la envenena.
- La explosión prende lo inflamable, el gas y la hierba de su radio. **No enciende braseros**, para que no resuelva puzles de llama.
- Las nubes permanentes (aura del Mouro, gas fijo de un mapa) solo arden con un hechizo o una explosión.

### Bosque: el incendio alcanza a lo que tiene al lado (22/12)

- La hierba y los arbustos que arden **asan las setas**, hacen carbón de las ramas, prenden la resina, las cajas y las colmenas de al lado. Antes el fuego las rodeaba sin tocarlas.
- La hierba ardiendo también prende el gas que la cubre.
- Es lo que más se verá en la demo, que hasta el Canouro se juega solo con fuego: hay plantas que rebrotan en el Bosque 02 y en tres sitios del Bosque 03.

### Ruinas y cueva: choque térmico en cualquier muro agrietado

- El fuego lo pone al rojo 8 s. Con agua o frío en ese rato, se parte con vapor.
- Vale por dos golpes de tierra: rompe el muro normal; el de 3 golpes o más solo se agrieta.
- La tierra y la explosión lo rompen como siempre. Las columnas no cambian.
- El agua de una **tinaja o un jarrón rotos** también vale, así que se puede hacer sin el hechizo de agua.

### El agua (22/12)

Hasta ahora solo actuaba el agua **lanzada**. La que corre, inunda o se derrama no apagaba ni mojaba nada.

| Regla | Qué pasa | Límite |
|---|---|---|
| `agua_inunda` | el agua que cubre suelo normal apaga braseros y fogatas, y empapa setos, troncos y barriles | ríos, cauces, canales y puentes no cuentan: un brasero en la orilla sigue encendido |
| `agua_empapa` | quien arde y pisa agua se apaga, la jugadora también; el enemigo sale mojado y no prende | los que arden siempre no se apagan |
| `apagar_humea` | apagar un fuego con agua, o enfriar lava, levanta vapor 4 s en su casilla y las cuatro de al lado, y **corta la vista** | apagar a un enemigo no levanta pantalla |
| `llama_seca` | un brasero o una fogata secan el triple de rápido lo mojado que tienen al lado | 1,6 casillas |
| `resina_flota` | el jarrón de resina que cae al agua **flota ardiendo** 16 s: la lleva la corriente, el agua lanzada la empuja, la tierra la hunde. Prende la orilla y enciende braseros | tres a la vez |
| `agua_apaga_piezas` | el agua apaga ramas, resina y cajas que arden; la caja se salva chamuscada | las ramas dan carbón igual |
| `agua_lava_gas` | el agua se lleva la nube de veneno en 0,8 s | las nubes permanentes no |
| `agua_enfria_cera` | el agua cuaja de golpe un sello de cera a medio fundir | |

### Y tres más (22/12)

| Regla | Qué pasa |
|---|---|
| `tierra_sofoca` | la tierra apaga ramas, resina y cajas, sin vapor |
| `lava_prende` | la lava enciende barriles, ramas y lo que arda a su lado. Antes buscaba los barriles en el grupo equivocado |
| `bejin_estalla` | fuego o tierra al bejín: nube de esporas de 1,8 casillas y 3,5 s; los enemigos de dentro pierden de vista a la jugadora. El bejín se pierde |

**En la demo:** hasta el Canouro solo hay fuego, así que allí se notan el bejín (se siembra solo en bosque y cueva) y que quien arde se apaga al pisar agua. El resto del agua empieza después del Canouro y `tierra_sofoca`, después de Gondemunde. En la ruta de hoy no hay ni lava ni jarrones de resina: esas reglas esperan a que un nivel las use.

**Coste:** 0,5 ms cada cuarto de segundo en el Bosque 02 (la peor escena medida).

## Puzles

- Mapas de ruinas y cueva: los muros agrietados normales tapan cofres opcionales. Ninguno es la puerta que pide tierra, así que el choque térmico no salta la progresión.
- Plantillas jugadas con el comprobador automático: ver el resultado en `docs/DIARIO.md` (22/12).
- **Atajos en la ruta** (`python herramientas/atajos_quimica.py`): carga los seis niveles, explota sus barriles, quema su hierba y sus arbustos con y sin la química, y compara qué casillas, flags y braseros cambian. Con los enemigos parados y sin el agua ni la tierra, el estado final es el mismo en los seis: **ningún atajo nuevo**. En el Bosque 01 la explosión del contrafuego quema además sus propias zarzas; la puerta la abre la explosión igual que antes.

## Puzles que la usan (22/12)

Once plantillas `qe_*`, con dos o tres soluciones medidas cada una. Se juegan con `tools/probar_quimica_puzles.cmd` y se validan con `tools/revisar_conceptos_quimica.cmd`.

| Bioma | Puzle | Qué usa |
|---|---|---|
| Cueva | El aliento de la seta | la nube crece hasta la soga y la quema al arder |
| Cueva | La galería cortada | la nube une los dos tramos de una mecha |
| Cueva | Una sola chispa | el gas que arde prende el gas que toca |
| Cueva | El barril empapado | lo mojado hay que secarlo antes |
| Bosque | La mecha bajo la gotera | lo mojado es un cortafuegos |
| Bosque | Pólvora tras la ventana | seto, barril, soga: la explosión quema |
| Bosque | La resina a la otra orilla | el jarrón de resina o de brasas prende lo que toca |
| Bosque | Las zarzas que se tapan | la resina arde más que las zarzas y las une |
| Ruinas | El muro al rojo | choque térmico con tres aguas distintas |
| Ruinas | El polvorín | mojar un barril corta la cadena |
| Ruinas | La mecha de dos puntas | mojar la rama o el barril |

**El jarrón de fuego** (regla `jarron_prende`): el de resina y el de brasas prenden lo que tocan al romperse, a menos de una casilla, aunque revienten en lo alto de un seto. El agua no los apaga por el camino: es la forma de cruzarla con fuego.

**El pretil** (`decorado … modelo=ss_wall_half_04 pretil=si`): para a pie y a los hechizos, y deja pasar por encima lo que se lanza. Sirve para que un jarrón sea la única forma de llevar algo al otro lado. Es lo contrario del murete `bajo=si`.

**El cofre frágil** (`cofre … fragil=si`): una explosión que lo alcance cerrado lo revienta y se pierde el premio. Condición y señal `roto`. Se dibuja en `objetos/cofre_roto_3d.gd`. Sustituye a `abre_si=!barril.explotado`, que dejaba el cofre entero y cerrado sin explicación.

**El seto seco** lleva hojas ocres (`objetos/hojarasca_seto_3d.gd`) para que se distinga de lo verde, que no arde igual. `ACTIVA = false` las quita.

## Añadir una interacción

1. **Una pieza nueva:** `add_to_group(QUIMICA.GRUPO)` y un método `recibir_fuego(desde: Vector3, causa: String) -> bool`. Ya la alcanzan la explosión, el gas, la hierba y los arbustos. El agua derramada le llega por `on_spell_hit`.
2. **Una fuente nueva:** de fuego, llama a `QUIMICA.fuego_en(...)` (una zona) o a `QUIMICA.llama_vecina(...)` (lo de al lado). De agua, a `QUIMICA.mojar(...)`.
3. **Una regla nueva:** una fila en `REGLAS` y preguntar `vale("<regla>")`. Queda con interruptor propio.
4. **Quitar una regla en un solo nivel:** `SIN_EN_NIVEL = {"BosqueCabana": ["gas_prende"]}`.
5. **Ver qué pasa en un playtest:** cada reacción escribe una línea `quimica` (regla, casilla y a cuántas cosas alcanza) en `playtest_logs/run_*.jsonl`.

## Dónde está

- `mundo/quimica_agua_3d.gd` y `objetos/mancha_resina_3d.gd`: el agua. `mundo/quimica_entorno_3d.gd`: gas, explosión e interruptores. `activa = false` lo apaga todo y `apagadas["regla"] = true` una sola regla. Con la variable de entorno `MS_QUIMICA=0` el juego arranca sin ello.
- `objetos/objetos_3d.gd` (`_tabla_manda`), `objetos/barril_3d.gd` (`reaccion_a`), `objetos/muro_agrietado_3d.gd` (`sufre_choque`).
- Pruebas: `herramientas/prueba_quimica_entorno.gd`, `herramientas/prueba_quimica_agua.gd` y `herramientas/prueba_muestrario_quimica.gd`. Las pruebas que fijaban la regla vieja (`prueba_materia_reactivos_2`, `prueba_papeles`, `prueba_muro_agrietado`) exigen ahora la nueva.

## Ideas que no se han hecho

- Baba inflamable.
- Que el agua de los cauces apague las ascuas.
- Que la explosión deje ardiendo a los enemigos: hoy solo los hiere. Cambia el daño de los barriles, así que es una decisión de combate.
