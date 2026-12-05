# Análisis de cámara: ¿mejora el juego si la cambiamos? (04/12/2026)

## 0. Resumen

- **La cámara actual está demasiado cerca, pero el ángulo y la proyección están bien.** Ortográfica, 45°, zoom 6 y giros de 90°. Con ella se ven **4,6 × 3,7 casillas**. El **alcance de tus propios hechizos (3 casillas, 6,9 u) no cabe en pantalla**: la media vista mide 5,35 u de ancho y 4,2 u de fondo.
- **Cámara por detrás: no como cámara principal.** No cambiaría solo la cámara: obligaría a rehacer el apuntado con ratón, la lectura de los puzles por casilla y el arte de diorama. Como mucho, para momentos concretos.
- **Mismo ángulo con más zoom (más cerca): no.** Empeora justo lo que ya falla: el vacío en pantalla y el alcance que no se ve.
- **Muy alejada (zoom 12 o más): a medias.** Reduce el vacío a la mitad, pero la chibi y los VFX pierden protagonismo y hay que medir el rendimiento.
- **Lo que más promete es una cámara por contexto.** Por defecto, un poco más lejos (zoom 9–10, 45°). En una sala de puzle o de combate se abre hasta que la sala cabe entera. Con el libro abierto, en un cofre o en un diálogo, se acerca.
- **Sí merece la pena un playtest pequeño.** Cuesta poco: el zoom y la inclinación ya son variables (`_tam_camara`, `_incl`) y el medidor ya acepta `zoom=`.

## 1. Cámara actual (medido en el código)

| Dato | Valor | Dónde |
|---|---|---|
| Proyección | ortográfica | `presentacion/prueba_test2.gd:1393` |
| Inclinación | 45° desde la vertical (antes 60°; cambió en 620846e5) | `INCLINACION`, `prueba_test2.gd:40` |
| Zoom de serie / mínimo / máximo manual | 6 / 2 / 60 | `ZOOM_INICIAL`, `ZOOM_MINIMO`, `prueba_test2.gd:6646` |
| Giro | pasos de 90° (Q/E o Z/C) | `_giro_cam` |
| Cámara por sala | **solo acerca** (mínimo 3,5), nunca aleja | `presentacion/camara_salas.gd:17` |
| Vista sobre el suelo a zoom 6 | 4,64 × 3,69 casillas (10,7 × 8,5 u) | `REFERENCIAS_PUZLE_COMBATE_2026-12-04.md` §11 |
| Alcance de apuntado y de flecha | 3 casillas = 6,9 u | `magia/lanzador_3d.gd:49,74` |
| Chibi | ~1 u de alto = 1/6 del alto de la pantalla | `S = 2.3` |

## 2. Medida nueva: cuánto vacío hay según el zoom

`herramientas/medir_mapas.gd` (inclinación de 45°, corriendo, recorrido de la entrada a la meta). No tiene en cuenta que las paredes tapen la vista. Objetivo del medidor: **≤ 20 %** del recorrido sin nada en pantalla y un tramo ciego de **≤ 6 s**.

| Mapa | % sin nada · z6 | z9 | z12 | Tramo ciego máx. (s) · z6 | z9 | z12 |
|---|---|---|---|---|---|---|
| BosqueGen01 | 83 | 62 | 40 | 31 | 15 | 11 |
| BosqueGen02 | 92 | 73 | 58 | 47 | 21 | 19 |
| BosqueCabana | 80 | 73 | 44 | 35 | 33 | 10 |
| RuinasPrueba | 80 | 59 | 37 | 24 | 12 | 8 |
| CuevaPrueba | 93 | 84 | 74 | 77 | 46 | 45 |

La vista mide 4,6 × 3,7 casillas a z6, 7,0 × 5,5 a z9 y 9,3 × 7,4 a z12.

**Lectura:**
- Alejar la cámara **reduce el vacío a la mitad**, pero ni a zoom 12 se llega al objetivo.
- El vacío viene sobre todo de **los mapas**: pasillos largos y nada fuera de las salas. La cámara lo disimula; no lo arregla.
- Por eso la cámara y la regla R14 (contenido en los caminos) deben ir juntas.

## 3. Qué hacen otros juegos (investigación)

[v] = con fuente; [e] = estimado a ojo.

| Juego | Cámara | Por qué / lección |
|---|---|---|
| Tunic | orto, ~45–50° [e], fija; cambia al fijar enemigo | La orto sin escorzo permite esconder secretos tras el ángulo [v]. Coste: los paisajes lejanos se leen mal. |
| Death's Door | iso fijo ~45° [e]; otro ángulo en el Hall of Doors | Cambian de ángulo por zona [v]. El primer plano a veces tapa la vista. |
| Hades / Hades II | perspectiva leve, ~10+ personajes de alto en pantalla [e] | Sin rotación ni zoom. Quejas de que, centrada en el jugador, desperdicia pantalla en las esquinas. |
| Link's Awakening (Switch) / Echoes of Wisdom | picado alto con tilt-shift, «diorama» | Link como figurita de ~10 cm [v]: personaje pequeño y mucho nivel a la vista. |
| Captain Toad | diorama que el jugador orbita [v] | Sirve porque el personaje no salta y el nivel cabe entero. |
| Diablo IV | casi iso | Probaron la tercera persona y la descartaron porque no se sentía Diablo [v]. Tras quejas, **alejaron la vista** [v]. |
| Fez / Monument Valley | orto; Fez gira en pasos de 90° | Los puzles dependen del ángulo canónico [v]. |
| Sea of Stars | ángulo «no del todo iso» | Les costó que los niveles se leyeran [v]: mejor ángulos canónicos y constantes. |
| Kena, BotW/TotK | tercera persona libre | Mundo vertical, sin cuadrícula. Otro tipo de juego. |

Fuentes: blog de Unity sobre Tunic; Game Developer (entrevista a Tunic, Eastward, problemas de cámara en tercera persona); Press Start y Game Informer (Death's Door); blog del director de Link's Awakening; Nintendo Life (Captain Toad); GamingBolt y Dot Esports (Diablo IV); MobileSyrup (Sea of Stars); PocketGamer.biz (Monument Valley).

**Patrón:** los juegos más cercanos al nuestro (Tunic, Death's Door, Link's Awakening, Hades) usan un iso u orto fijo **bastante más alejado**: unos 8–10 o más personajes de alto en pantalla. Nosotros enseñamos unos 6. Cuando cambian la cámara, lo hacen **por zona o por modo**, no dando control libre.

## 4. Cada opción frente a nuestros sistemas

| | Apuntado con ratón | Puzles por casilla (estados del suelo) | Combate (arqueros, avisos) | Arte de diorama, bordes de nivel | Coste |
|---|---|---|---|---|---|
| **A. Detrás, a media distancia** | ✗ hay que pasar a retícula y fijar objetivo | ✗ el suelo se ve rasante y el mojado o helado no se lee | ✗ no se ve lo que hay detrás | ✗ hacen falta horizonte, cielo, LOD y bordes cerrados | muy alto |
| **B. 45° con más zoom** | ✗ el alcance ya no cabe | = | ✗ menos aviso | = | nulo |
| **C. Muy alejada (z12+)** | ✓ | ✓ salas enteras | ✓ | ~ se ven más bordes; más hierba y piezas en pantalla | bajo, más medir la GPU |
| **D. Por contexto** (z9–10 al explorar, la sala entera en puzle y combate, cerca con el libro) | ✓ | ✓ | ✓ | ~ | bajo-medio: `CamaraSalas` ya existe, solo hay que dejar que aleje |
| **E. Más picado (55–60° de elevación)** | ✓ mejor | ✓ cuadrícula más clara | ✓ | ~ menos fachada y menos cara de la chibi | nulo de probar |
| **F. Adelanto hacia el ratón** (estilo Hades o Gungeon) | ✓ ves hacia donde apuntas | = | ✓ | = | bajo: ya existe `adelanto_actual`; habría que ampliarlo |
| **G. Botón de «otear»** (mantener para alejar a z15–20) | = | ✓ planear un puzle | = | = | muy bajo |

Notas:
- **A:** la cámara por detrás tiene sentido como plano puntual: la ceremonia del cofre, el titán (que a zoom 6 no se ve, DIARIO), entradas a zonas. Ese tipo de planos ya los hay.
- **B:** el acercamiento ya existe como respuesta de gamefeel (zoom del 2,5 % al golpear, cámara lenta al morir). Debe quedarse como algo momentáneo, no como el encuadre de base.
- **D** junta el plan de la cámara de jefe con `zoom=` (PLAN_COMBATE C15) y quita el límite de `camara_salas.gd`, que hoy solo acerca.

## 5. Playtest propuesto (pequeño, de 1–2 sesiones)

**Por qué sí:** los parámetros ya son variables, así que el riesgo es nulo. Lo medido (alcance que no cabe, vacío del 80–93 %) indica un problema real, pero «cómo se siente» solo se sabe jugando.

**Qué haría falta** (unas pocas líneas en `prueba_test2.gd`):
- Teclas F7–F10 para cambiar entre preajustes, que ya se propusieron en el DIARIO para la cámara.
- Una línea en el registro de partida con el preajuste activo.

| Preajuste | Inclinación | Zoom |
|---|---|---|
| P0 | 45° | 6 (el actual) |
| P1 | 45° | 9 |
| P2 | 35° desde la vertical (55° de elevación) | 10 |
| P3 | 45° | 12 |

**Recorrido:** el mismo con cada preajuste, cambiando el orden entre sesiones:
- BosqueGen01 (exploración);
- una sala de puzle de RuinasPrueba;
- un combate con arqueros.

**Qué anotar:**
- Tiempo.
- Daño recibido desde fuera de pantalla.
- Veces que se toca +/- a mano.
- Hechizos lanzados al borde del alcance.
- Nota de 1 a 5 en tres cosas: se lee el puzle, se lee el combate, me gusta ver a la chibi.

**Rendimiento:** P3 en la máquina de la 3070.

**Cámara cenital (añadido):** mirando recto hacia abajo (90°) o casi.

- **Lo que gana:**
  - La cuadrícula y los estados del suelo se leen perfectos.
  - El ratón cae justo donde apunta.
  - Nada tapa nada, así que los giros de 90° sobran.
- **Lo que pierde:**
  - La chibi se reduce a un sombrero.
  - Las animaciones y la cara dejan de leerse.
  - Los árboles se vuelven copas que tapan el suelo.
  - Los muros y desniveles se aplanan.
  - El eje vertical desaparece: el glifo de altura ⊥, el viento vertical y las elevaciones de los hechizos.
  - Los modelos están pensados para verse de 3/4.
  - A igual zoom se ve **menos** suelo: el fondo visible es zoom / sen(elevación). Por ejemplo, a zoom 6 se ven 8,5 u de fondo a 45° y 6 u a 90°.
- **Propuesta:** el punto bueno está en 60–65° de elevación, como Link's Awakening o el «3/4» de ALttP. Se añade al playtest como **P4: 65° de elevación (25° desde la vertical), zoom 10**. El cenital puro solo como modo «otear» o vista de planear un puzle.

**Cámara al hombro y elevada, tipo Kena (añadido):** en perspectiva, detrás de la jugadora y girando con ella.

- **Rompe:**
  - El ratón no puede a la vez girar la cámara y apuntar: hay que pasar a retícula y modo de apuntado.
  - Lo que hay detrás o a los lados no se ve, y en combate hace falta fijar objetivo.
  - El suelo lejano se escorza y los estados por casilla dejan de leerse.
  - Se ve el horizonte. Los niveles generados son salas abiertas sobre cuadrícula con una banda de 4 u en el borde: haría falta cerrar cada borde con decorado alto, poner fondos y LOD. En la imagen de Kena el camino es un pasillo con paredes de decorado altas y una montaña al fondo: es otra forma de construir niveles.
  - Más geometría y hierba en pantalla: medirlo en la 3070.
- **Gana:**
  - Inmersión y escala: el titán.
  - Ver hitos a lo lejos, que ataca de otra forma el problema de «no hay nada a la vista».
- **Variante intermedia: perspectiva elevada con el giro fijo**, como Super Mario 3D World, Captain Toad o los Lego.
  - La cámara sigue a la jugadora, pero no gira con ella. Mantiene los pasos de 90°, con un picado de 35–40° y un FOV estrecho de 35–45°.
  - Conserva WASD, el apuntado con ratón y la lectura de la cuadrícula.
  - Añade profundidad y deja ver algo del fondo.
  - Coste medio: el zoom pasa de `size` a distancia o FOV (`camara_salas.gd`, gamefeel). También hay que revisar lo que supone una cámara ortográfica: `agua_metaballs_3d.gd`, `logros_3d.gd`, el tilt-shift y el diorama.
  - Candidata a **P5** del playtest si P1–P4 no convencen.

**Corrección de Pablo y nuevo análisis (añadido):** cámara por detrás pero **por encima de la cabeza y alejada, como Mario**. El ratón queda fijo y gira a la jugadora.

**Apuntado: Pablo tiene razón.** Medido en `magia/lanzador_3d.gd:1281`, regla 5.1: el ratón solo da la DIRECCIÓN y todo nace en la jugadora. La distancia la pone la receta. Con la cámara detrás, la dirección es hacia donde mira la cámara y no se pierde nada.

Hay tres excepciones:
- `en_punto` (la barrera): nace en el punto apuntado, como mucho a 3 casillas.
- El glifo `posicion`: punto libre, a 1 casilla como mínimo.
- El modo de arrastre (`_fijado`): el clic fija el origen y el arrastre da la dirección.

Las dos primeras necesitan un punto en el suelo. Se resuelven con una retícula en el centro de la pantalla: el ratón vertical regula a qué distancia cae (de 1 a 3 casillas). El arrastre pasa a ser «clic fija y giras».

**Otros puntos:**
- **El libro se dibuja con el ratón.** Con el libro abierto hay que soltar el cursor. El tiempo va al 30 %, así que no molesta.
- **Movimiento.** `jugador_3d.gd:1023` ya gira la entrada por `_giro_cam` con cualquier ángulo, no solo de 90° en 90°. W pasa a ser «hacia donde mira la cámara» sin tocar la jugadora.
- **Puzles.** Con la cámara a unos 40° y a 8–12 u, se leen las casillas de delante; las de detrás no. Más adelante se podría pasar a una vista fija de la sala al entrar en una sala de puzle, porque `CamaraSalas` ya sabe en qué sala está la jugadora.
- **Combate.** Lo que queda detrás no se ve; se compensa girando el ratón. Si molesta, harían falta indicadores fuera de pantalla o fijar objetivo.
- **Escenario.**
  - Con poco picado se ve el horizonte. Hoy el fondo es un color liso (`prueba_test2.gd:1302`) y no hay cielo.
  - La hierba se siembra en un radio según `_tam_camara`.
  - El borde del mapa generado es una banda de 4 u, que se verá.
- **Lo que da por hecho una cámara ortográfica,** y habría que revisar si se adopta: `_tam_camara` y `size` (zoom, `camara_salas.gd`, radio de la hierba, adelanto del foco), `agua_metaballs_3d.gd:417`, `logros_3d.gd:275`, diorama y tilt-shift. `Ocluso3D` recorta un círculo de pantalla y en principio vale para perspectiva.

**Dos POC.** Un solo laboratorio en el que F7 cambia entre la cámara de ahora (de referencia) y las dos POC, sin salir del nivel:

- **POC A · Persecución elevada** (la propuesta de Pablo):
  - Perspectiva, FOV unos 55°.
  - La cámara mira a un punto del suelo por delante de la jugadora, que queda en el tercio de abajo, como en Mario.
  - Elevación de unos 40°, a unos 10 u de distancia.
  - Ratón capturado: el horizontal gira la cámara y la jugadora; el vertical, la distancia del punto apuntado.
  - Retícula en el centro. La cámara se acerca si un muro se interpone.
  - Con el libro abierto, el cursor se suelta.
- **POC B · Perspectiva elevada con el giro fijo** (estilo 3D World):
  - FOV unos 40°, elevación de unos 50°, a unos 18 u.
  - Se mantiene Z/C para girar de 90° en 90°.
  - Ratón libre y apuntado como hoy.

**Qué no entra en el playtest:** la cámara por detrás. Si se quiere verla, basta con 2–3 capturas en estilo `captura_camara_45.gd` para ver los bordes del nivel. Jugarla exige antes rehacer el apuntado.

**Siguiente paso, si gana P1 o P2:** implementar D (cámara por contexto) y repetir el medidor con el zoom elegido.

## 6. POC hechas (04/12/2026)

**Archivos:**
- `laboratorios/lab_camara_perspectiva_3d.gd`
- `laboratorios/LabCamaraPerspectiva3D.tscn` (BosqueGen01) y `LabCamaraPerspectivaCueva3D.tscn` (CuevaPrueba)
- `tools/probar_camara_perspectiva.cmd [cueva]`
- Capturas: `herramientas/captura_camara_perspectiva.gd`, que deja los PNG en `docs/capturas/camara_perspectiva_2026-12-04/`.
- Prueba sin ventana: `herramientas/prueba_camara_perspectiva.gd`, 0 fallos.

No se ha tocado ningún archivo del juego.

**Teclas:** F7, F8 y F9 estaban ocupadas; F9 hornea el nivel a disco.

| Tecla | Qué hace |
|---|---|
| Ins | modo (ORTO → A → B) |
| Supr | preajuste |
| Fin | cielo y niebla |
| Tab | bosque ↔ cueva |
| Rueda | distancia |
| Esc / clic | en A: soltar el cursor / recapturarlo |

**Preajustes:**

| Preajuste | FOV | Elevación | Distancia |
|---|---|---|---|
| A1 | 55° | 40° | 10 u |
| A2 | 50° | 50° | 12 u |
| A3 | 60° | 32° | 8 u |
| B1 | 40° | 50° | 18 u |
| B2 | 30° | 55° | 24 u |
| B3 | 50° | 45° | 14 u |

**Hallazgos:**
- **En A, el punto apuntado no llega a 3 casillas.** Con la jugadora en pantalla, el máximo es de unas 1,9 casillas: A1 1,88, A2 1,94, A3 1,74. Hoy no importa para casi nada (5.1), pero sí para el glifo `posicion` y la barrera. Hay dos salidas posibles:
  - Que la retícula baje de la mitad de la pantalla al alargar el punto.
  - Que la cámara suba al apuntar con esos glifos.
- **El cielo** en el bosque no llega a verse con A1; en la cueva lo vuelve todo azul.
- **En CuevaPrueba, el punto de «puzle»** de la captura cae en el muestrario de piezas.
- **fps sin medir:** esta máquina tiene una Intel UHD 620 y da de 2 a 8 fps en todos los modos. El rendimiento se mide en la 3070.
- **Sin probar a mano:** el ratón capturado de verdad, el libro abierto en A, la rueda y Tab.

**Arreglo tras el primer vistazo de Pablo (04/12/2026, tarde):** «no es una comparación justa».
- En A el encuadre ya no depende del apunte: los pies quedan siempre al 65 % del alto (ENCUADRE = 0,3), por encima de la barra de hechizos. El punto apuntado se mueve aparte (1-3 casillas, ahora sí llega a 3) y la retícula va a donde cae en pantalla.
- En A y B se apagan el desenfoque del diorama y la banda tilt-shift, pensados para la ortográfica; en ORTO siguen como en el juego.
- En A, Z/C mantenidas giran la cámara de forma continua, además del ratón.
- Tab ya no da error al cambiar de escena.
- Prueba sin ventana: 13 de 13; capturas rehechas en la misma carpeta.
