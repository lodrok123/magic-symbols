# Piloto de arte V3 · bosque de tarde dorada con santuario castreño

5 de diciembre de 2026. Tercera versión del piloto de arte del entorno, pedida por Pablo como «un cambio significativo» sobre la [V2](PILOTO_BOSQUE_ANTIGUO_V2_2026-12-05.md). Referencias: **Kena: Bridge of Spirits** (bosque, ruinas, santuario y magia; profundidad) y **Tiny Glade** (encuentros entre hierba, camino, piedra y construcción).

[Galería de base frente a piloto](capturas/piloto_arte_v3_2026-12-05/index.html): 14 parejas con cortinilla desde la misma cámara A4, controles de lectura, la medida del agua y el coste. Copia para revisar en `C:\Users\pablo\Documents\magic-symbols\revision_piloto_arte_v3_2026-12-05\`.

## Abrir y comparar

`tools\probar_piloto_arte.cmd` abre la V3 (con `v2` o `v1` abre las anteriores). Escena: `laboratorios/piloto_v3/PilotoArteV3.tscn`.

| Tecla | Acción |
|---|---|
| Ctrl + F1 | Alternar el piloto y la base del laboratorio sin vestir |
| Ctrl + 1…7 | Entrada, bifurcación, puente, escalera, santuario, casa de castro, claro del brasero |
| Ins / Supr | Modo de cámara / preajuste |
| Esc | Soltar el cursor en la cámara A |

## Decisiones de Pablo (DIARIO, 5/12)

Luz libre con el agua igual · tarde dorada · mapa nuevo a mano · packs + piezas propias de Blender · santuario castreño · se compone para la cámara A4 · belleza antes que rendimiento · jugable.

## De dónde veníamos

La V2 mejoraba la base del laboratorio de cámara (LabCamaraA), pero desde la A4 seguía leyéndose como césped con piezas encima. Lo visto al ejecutarla desde 19 ángulos:

| Problema en la V2 | Qué hace la V3 |
|---|---|
| Montículos que salían como discos verde oscuro (malla con las caras al revés) | Una sola malla de relieve con normales correctas; los pies y la hierba suben por ella |
| Luz plana: ni la luz ni el posprocesado se tocaron para proteger el agua | Sol de tarde propio para la tierra, sombra fría, bruma cálida de profundidad, rayos y motas; el agua sigue con su sol |
| Bordes de sendero y de arena con dientes | Sendero pintado con un campo suave roto por ruido a tres escalas; la mezcla fina de la base, apagada |
| Pared de tierra naranja en la terraza | Muro de contención de sillares con musgo, esquinas, plantas en la coronación y bolos al pie |
| Puente y escalera apoyados sin transición | Estribos de sillares, losas de acceso, rellano y mojones |
| Terraza vacía con una estatua | Recinto circular de castro en ruinas con altar grabado, piedra fita y luciérnagas |
| Copas y troncos que tapaban a la jugadora | El follaje a menos de ~5 u de la cámara se deshace; los troncos pegados a cámara, con trama fina; la línea de árboles del sur, fuera del mapa |
| Río y terraza rectos | Mapa propio: poza, recodo, dos ramales de sendero y bolsas de bosque |

## Qué tiene

- **Mapa** `mundo/datos_nivel/mapas/PilotoArteV3.txt` (30 × 30). Sur: entrada y claro. Centro: río con poza y recodo, puente. Norte: terraza con el santuario y la escalera del pack. Sureste: casa de castro y claro del brasero.
- **Luz de tarde.** Un sol nuevo (`SolDeTarde`: bajo, desde el oeste-suroeste, cálido) alumbra la tierra. La sombra del suelo es fría solo en la copia del shader del suelo de esta escena. Bruma cálida de profundidad a partir de 24 u (apagada en ORTO). Los shaders propios llevan su luz de cielo y su bruma.
- **Suelo.** Manchas amplias cálidas y frías, humus bajo las copas, musgo junto a rocas y agua, ribera de limo pardo, sendero de tierra batida con guijarros y orla de hierba gastada. Va antes de quemado, mojado y hielo: los estados mandan.
- **Relieve.** Doce montículos jugables (hasta 0,6 u) en `Terreno3D.realces`, con su malla.
- **Hierba.** Hierba3D del juego (viento, pisado, quemado, crecimiento) con briznas en abanico, el doble de densa, apoyada sobre el relieve; rala bajo las copas y junto al agua.
- **Bosque.** 113 árboles de Pure Nature con shader de follaje propio (tres tonos, normal de copa, contraluz, algunas copas ocres), corteza con musgo al pie y raíces propias. Dos anillos más de árboles sobre un terreno que sube fuera del mapa.
- **Piedra.** Una sola familia de granito (`v3_piedra.gdshader`) para rocas del pack, muros, losas y peldaños: moteado, líquenes, musgo en lo que mira al cielo y humedad en el contacto con el suelo. Los petroglifos (cazoletas y círculos) los graba el shader.
- **Piezas propias.** 33 GLB generados por `herramientas/blender/piloto_v3_piezas.py` en `arte/piloto_v3/`: muros de castro en arco, muro de contención, sillares, losas, menhires, altar, petroglifos, puerta y raíces. Sin material ni UV; el color de vértice lleva la oclusión de junta y el tono de cada piedra.
- **Sotobosque y prado.** Corros al pie de cada árbol y cada roquedo, manchas de flores de una sola especie, matas de hierba alta por ruido, cantos en la orla del sendero, ribera con espadañas y madera de deriva (todo en tierra seca).
- **Atmósfera.** Rayos de sol (láminas aditivas que se funden con la profundidad), motas de polvo que siguen a la jugadora, luciérnagas y una luz verde azulada en el altar.

## El agua no se toca

No se edita ningún archivo del agua, su shader, su lecho ni su simulación, y el sol de siempre (`_sol`) queda intacto: el agua lee sus propiedades. Lo que cambia es **quién alumbra qué**:

- **Capa 2** (solo el sol de siempre): la lámina de agua, el lecho, sus adornos, las faldas del cauce y los cantos de la orilla. La simulación crea láminas nuevas mientras corre; se pasan a la capa según aparecen.
- **Capas 1 y 2**: lo que lleva el material del suelo, porque la orilla natural tiene una parte seca y otra sumergida. El shader del suelo decide por fragmento: bajo el nivel del agua no entra nada del piloto y alumbra el sol de siempre; en seco, el de la tarde.

Medida (misma cámara, sin sombras ni bruma, píxeles que son agua en las dos fotos): diferencia media de **[4,8 · 6,5 · 0,0]** y **[6,1 · 5,2 · 1,3]** sobre 255 en dos puntos del río. Con sombras, los árboles nuevos oscurecen el agua que tienen debajo, como cualquier objeto; esas sombras caen con la dirección del sol de siempre, no con la del sol de la tarde.

## Comprobaciones

`herramientas/captura_piloto_arte_v3.gd` juega la escena real y termina con **FALLOS: 0** (89 comprobaciones):

- Materiales del agua y todos sus parámetros idénticos antes y después de cada alternancia; mismo renderer; el sol de siempre sin cambios; rampas conservadas.
- El agua conserva su color (contrato: menos de 8 de 255 por canal).
- Recorrido andando: entrada → sendero → puente → pie de la escalera → peldaños → terraza a 3,105 u.
- Tronco y muro del santuario sólidos; relieve registrado y pies apoyados; el sendero no pasa por ninguna casilla cerrada por el vestido.
- Ins, Ctrl + F1 y las siete visitas.

Registros en `output/piloto_arte_v3_2026-12-05/`. Las fotos de la entrada conservan efectos del precalentado del laboratorio (hielo y humo abajo a la derecha): no son del piloto.

## Coste

`herramientas/medir_piloto_arte_v3.gd`: 1920 × 1080, RTX 3070, sin VSync ni límite, combate detenido.

| Vista | Base: mediana / p95 | Piloto: mediana / p95 | Llamadas de dibujo |
|---|---|---|---|
| Entrada | 5,0 / 9,9 ms | 12,4 / 13,7 ms | 547 → 1346 |
| Bifurcación | 5,7 / 9,7 ms | 13,7 / 14,8 ms | 676 → 1678 |
| Puente | 5,6 / 8,8 ms | 13,8 / 14,5 ms | 747 → 1698 |
| Escalera | 5,2 / 8,9 ms | 9,8 / 12,2 ms | 722 → 1558 |
| Santuario | 5,9 / 10,3 ms | 8,5 / 10,6 ms | 614 → 1256 |
| Casa de castro | 5,5 / 9,4 ms | 12,8 / 13,7 ms | 642 → 1692 |
| Claro del brasero | 5,2 / 9,0 ms | 10,9 / 11,9 ms | 591 → 1484 |

El piloto cuesta entre 1,5 y 2,5 veces la base y se queda por debajo de 16,7 ms en estas vistas. No está medido en combate, en recorrido largo ni en otro equipo. Antes de quitar las sombras de lo menudo y una cascada de sombra costaba 17–22 ms.

## Límites y lo que no está hecho

- **Solidez por casilla.** En este laboratorio cada cuerpo sólido cierra su casilla entera para goblins y hechizos (la jugadora sí rodea el círculo). Por eso solo son sólidos los árboles, las rocas grandes y los muros altos; estribos, mojones, sillares del brasero y los dos tramos bajos del santuario se atraviesan. El altar y el petroglifo de la entrada se pisan (son realces).
- **Sombras sobre el agua** con la dirección del sol de siempre (ver arriba).
- **Composición a mano.** Sendero, montículos, piezas con nombre y manchas de flores están escritos para este mapa. Llevarlo al generador exige reglas por sala y bioma.
- **Calidad del follaje.** Las copas y matas de los packs son tarjetas; el shader las unifica, pero de cerca se nota. Las piezas de granito son de bloques redondeados, sin esculpido fino.
- **No probado a mano:** ratón capturado, combate con los goblins dentro del vestido, hechizos sobre el relieve, el libro abierto.
- La ORTO es solo de control. Los VFX no se han tocado. Siguen los avisos de siete IDs de decorado sin pieza de la base.

## Archivos

- `laboratorios/piloto_v3/`: `PilotoArteV3.tscn`, `piloto_arte_v3.gd`, `v3_hierba.gd` y los shaders `v3_follaje`, `v3_corteza`, `v3_piedra`, `v3_fondo`, `v3_rayo`.
- `herramientas/blender/piloto_v3_piezas.py` → `arte/piloto_v3/*.glb`.
- `herramientas/captura_piloto_arte_v3.gd`, `herramientas/medir_piloto_arte_v3.gd`, `output/piloto_arte_v3_2026-12-05/generar_galeria.py`.
- `laboratorios/lab_camara_perspectiva_3d.gd`: dos líneas nuevas (`SENDEROS` y `ESCENARIOS` de `PilotoArteV3`). El resto del juego no cambia.

Referencias: [Kena: Bridge of Spirits, Ember Lab](https://emberlab.com/Kena/), [Tiny Glade, Pounce Light](https://pouncelight.games/tiny-glade/). [Diagnóstico y plan de arte del entorno](PLAN_ARTE_ENTORNO_2026-12-05.md).
