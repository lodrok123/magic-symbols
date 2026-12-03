# El agua de Magic Symbols frente a las mejores aguas de la industria (3/12/2026)

Pablo: «contrasta el agua con aguas que son las mejores de la industria, por ejemplo la del remake de Ocarina of Time. Busca referencias y mira si podríamos acercarnos».

Análisis de Claude. Las imágenes de los juegos NO se copian al repo (son de Nintendo y otros): van enlazadas. Las nuestras sí, con su ruta.

## 1. Resumen en cinco líneas

1. El juego más parecido al nuestro no es el Ocarina nuevo, es **Echoes of Wisdom** (misma cámara alta, diorama, agua poco honda). Ocarina 2026 es **realista** (y por eso divide a los fans); de él sirve la **interacción** (mojarse, salpicaduras, fondo nítido), no el estilo.
2. Lo que más nos separa de Echoes es la **superficie**: allí el agua **centellea** entera con muchos brillos diminutos y un rizado fino; la nuestra es lisa con pocas estrellas grandes. Eso es justo lo que hace el **agua B** del laboratorio de referencia de hoy (otra sesión): por eso se ve mejor.
3. Lo segundo es el **color**: Echoes y Link's Awakening usan un azul **saturado** y, en la orilla, **bandas** de color por profundidad (espuma → turquesa claro → azul). Nosotros: un filtro turquesa suave sobre un lecho gris.
4. **Cáusticas**: ninguno de los dos Zelda de diorama las pone. Las nuestras, ya como luz, pueden quedarse muy suaves o apagarse; no son lo que da calidad.
5. Lo que ya tenemos y está a la altura: agua que se llena y corre de verdad (nadie la tiene así), estela, ondas que reaccionan, espuma de orilla, destellos, flotación.

## 2. Qué se ve en las referencias

### 2.1 Echoes of Wisdom (2024) — la referencia de estilo
Lago Hylia: <https://cdn.wikimg.net/en/zeldawiki/images/8/80/EoW_Lake_Hylia.png> (Zelda Wiki).
- **El fondo se ve entero**: cantos redondos **ya azules** y saturados, con matas de algas verdes. El agua no los tiñe por encima: el lecho está pintado del color del agua.
- **Centelleo**: decenas de brillos blancos muy pequeños repartidos por toda la superficie, más un rizado fino que hace temblar el fondo.
- **Lo sumergido se ve**: las paredes de los islotes bajan bajo el agua y se apagan hacia el azul con la profundidad (vetas verticales claras).
- **Orilla**: sin franja de espuma gorda; una línea fina y clara en el corte con la roca.
- **Sin cáusticas** visibles.
- Nintendo dice que el estilo viene de Link's Awakening ([entrevista](https://nintendo.com/sg/interview/bdge/index.html)); no hay ninguna charla técnica del agua.

### 2.2 Link's Awakening (2019)
Playa de Toronbo: <https://cdn.wikimg.net/en/zeldawiki/images/4/47/LANS_Toronbo_Shores_Marin.png>.
- **Bandas por profundidad** muy marcadas: espuma blanca en la orilla, turquesa claro, azul medio, azul hondo. Muy saturado.
- El mar «brilla como un mar tropical al sol» ([GamesRadar](https://www.gamesradar.com/uk/legend-of-zelda-links-awakening-switch-review/)).
- El aspecto de juguete lo hace sobre todo el **desenfoque de diorama** (tilt-shift); el director describe a Link como una figurita de unos 10 cm ([Nintendo Everything](https://nintendoeverything.com/graphic-refining-director-yoshiki-haruhana-on-reimagining-the-visuals-of-zelda-links-awakening/)).

### 2.3 Ocarina of Time (Switch 2, noviembre de 2026)
Lago Hylia: <https://cdn.wikimg.net/en/zeldawiki/images/d/d0/OoTNS2_Lake_Hylia.png>. Poza del desierto y Morpha: reseña de [Gamemeca](https://www.gamemeca.com/en/view.php?gid=1783253).
- Las reseñas coinciden en que el agua es lo mejor: Gamemeca dice que fue lo que más le impresionó; [MMORPG.com](https://www.mmorpg.com/reviews/the-legend-of-zelda-ocarina-of-time-2026-review-2000139343) la llama «la mejor mejora».
- **Poza poco honda** (la más parecida a nuestra piscina): el agua casi no se ve; el fondo de arena se ve nítido, solo algo más oscuro y deformado por el rizado. **No hay turquesa**: el agua toma el color del fondo. Reflejo del cielo blanquecino al fondo. **Sin línea de espuma**: la orilla es un **anillo de arena mojada** más oscura.
- **Lago**: turquesa en lo somero sobre la roca sumergida, verde azulado en lo hondo, reflejo del cielo y **neblina** sobre el agua.
- **Interacción**: con lluvia, la ropa y la piel de Link **brillan mojadas** y se secan al salir; el monstruo de agua (Morpha) es un volumen con luz interior, borde claro y salpicaduras.
- **El estilo divide**: hay quien lo ve demasiado realista, «como pasado por DLSS 5» ([TechRadar](https://www.techradar.com/gaming/why-does-this-look-like-it-was-run-through-dlss-5-the-legend-of-zelda-ocarina-of-time-remakes-new-graphics-and-modernized-controls-are-dividing-fans)). Para nosotros: copiar su interacción, no su aspecto.

### 2.4 Otros con técnica documentada
- **Wind Waker**: agua plana sin reflejos; espuma como **líneas blancas** que rodean orillas y rocas ([80.lv](https://80.lv/articles/how-to-build-stylized-water-shader-design-implementation-for-nimue)).
- **Sea of Thieves** (Rare): olas FFT y una **base realista estilizada encima**; color hondo mezclado con un color de «subsuperficie» según el sol y las crestas; espuma donde algo corta el agua ([SIGGRAPH 2018](https://history.siggraph.org/?p=84316)).
- **Croakwood** (isométrico, muy parecido a nuestra cámara): una cámara cenital capta lo que corta el agua y un **campo de distancias** mueve olas de orilla que rodean cualquier forma. Descartaron la espuma por diferencia de profundidad porque parece pintada sobre los objetos ([devlog](http://www.texelraptor.com/blog/croakwood-devlog-5)).
- **Dredge**: se pasaron de olas Gerstner a senos suaves; por debajo de una profundidad el detalle se difumina ([Unity](https://unity.com/resources/crafting-dredge-cozy-atmospheric-horror)).
- **RiME**: imita el Fresnel sin reflejar nada; las cascadas son geometría con texturas que corren ([80.lv](https://80.lv/articles/rime-breaking-down-the-stylized-water/)).
- Ninguno de los de estilo usa **reflejos planos de verdad**.

## 3. Nosotros frente a ellos

Nuestra agua hoy: `revision_agua_2026-12-03/piscina_luz/` (PruebaPiscina) y `docs/capturas/agua_jugable_2026-12-03/` (A actual frente a B de referencia, de la otra sesión).

| Rasgo | Echoes / Link's Awakening | Ocarina 2026 | Nuestra agua (A) | Agua B del lab |
|---|---|---|---|---|
| Fondo visible | Sí, nítido, lecho pintado de azul | Sí, nítido | Sí (refracción + filtro) | Sí |
| Color | Azul saturado; bandas en la orilla | Toma el color del fondo; turquesa en lo somero | Turquesa suave sobre lecho gris | Azul más oscuro |
| Centelleo de la superficie | Muchos brillos diminutos + rizado fino | Reflejo del cielo, brillos | Pocas estrellas grandes; superficie lisa | Muchos brillos finos (lo más parecido a Echoes) |
| Orilla | Línea fina clara | Anillo de arena mojada | Franja de espuma + menisco | Igual que A |
| Lo sumergido | Se ve y se apaga hacia azul | Se ve | Se ve; la pared del foso queda oscura | Igual |
| Cáusticas | No | No en las fotos | Sí, como luz (suaves) | Suaves |
| Interacción | Ondas | Mojarse, salpicar, volumen | Ondas, estela, flotación, llenado real | Estela, espuma temporal |
| Agua que se mueve de verdad | No (decorado) | No (decorado) | **Sí** (simulación) | Sí (sobre la misma simulación) |

## 4. Cómo acercarnos (de más a menos impacto, con coste)

1. **Centelleo de Echoes = llevar el acabado B al agua oficial.** Micro-normales que se cruzan y reflejo del sol fragmentado. Ya existe en el laboratorio (`laboratorios/agua_efecto_referencia/`) y Pablo lo ve mejor. Falta adaptarlo a orillas dinámicas, cascadas y corrientes (lo dice el diario de la otra sesión). Coste medio. **Es lo primero.** Con él, nuestros destellos de estrella deberían ser más pequeños y muchos más (o quitarse).
2. **Color de diorama.** (a) Bandas por profundidad en la orilla (espuma → turquesa claro → azul), estilo Link's Awakening; (b) un azul más saturado y un lecho que ya sea azulado en vez de gris. Coste bajo: son colores y una rampa en el shader.
3. **Orilla mojada (Ocarina).** Un anillo oscuro de suelo húmedo alrededor del agua que avanza y se seca con el nivel. Encaja con el estado «mojado» del suelo que ya existe. Coste bajo-medio.
4. **Lo sumergido que se apaga hacia azul.** Las paredes del foso y los islotes bajo el agua, más claras arriba y fundiéndose en azul abajo, en vez de oscuras. Coste bajo (el agua ya sabe a qué profundidad está lo que ve).
5. **La jugadora mojada (Ocarina).** Brillo húmedo en ropa y piel al salir del agua o bajo la lluvia, que se seca en unos segundos. Coste medio (material de la jugadora).
6. **Olas de orilla que rodean objetos (Croakwood).** Sustituir la franja de espuma por pulsos que avanzan hacia la orilla con un campo de distancias. Coste alto; esperar a lo anterior.
7. **Desenfoque de diorama.** Link's Awakening lo usa mucho; nosotros ya tenemos tilt-shift en la cámara (Av.Pág/«tilt-shift» del HUD): probarlo junto al agua. Coste nulo.

Lo que NO conviene: reflejos planos o de pantalla (nadie de estilo los usa y cuestan), olas grandes de mar, y perseguir el aspecto realista del Ocarina nuevo.

## 5. Límites de este análisis

- Nintendo no ha publicado cómo hace el agua de ningún Zelda: lo de los Zelda es **observación de capturas**, no técnica confirmada.
- Las capturas de referencia son de la Zelda Wiki y de Gamemeca, en estático: no he visto el movimiento.
- No he medido rendimiento. No he jugado el agua B: solo sus capturas y su diario.
- En la foto «A» de la otra sesión la piscina honda sale con manchas blancas grandes; repetido en PruebaPiscina a 0,8 u, con y sin cáusticas, **no salen**, así que probablemente vienen de su sol de ensayo orientado al reflejo. No comprobado en su nivel.
