# Bosque 03: la senda del guardabosques (propuesta, 19/12/2026)

Propuesta de Claude, pendiente de Pablo. Plano esquemático: `docs/CONCEPTO_BOSQUE03_2026-12-19.html`. Puzles en el laboratorio de conceptos: tanda `docs/conceptos/bosque03_leonardo` (`tools\revisar_conceptos_bosque03.cmd`).

## Lo que pidió Pablo (chat, 19/12)

> «Vamos a diseñar el bosque 03. El acceso debería ser por un camino secundario desde Monte Sumicio. Dentro de ahí al norte estará la cabaña y habrá varios puzles para buscar unos papeles diciendo la historia del guardabosques. El final será dentro de la cabaña donde te dirán de ir a la cueva del canouro.»

> «Enemigos de esta zona jabalies con madera y limos elementales (no de fuego). Crea puzzles acordes a la zona evitan que se tengan que usar flecha.»

> «Vale elimina puzzles de tematica agua. Vamos a dar agua despues del canouro.»

## De qué parte (ya decidido)

- **Ruta** (16/12): Cueva de Terra Fina → Bosque 01 → Bosque 02 → Monte Sumicio → **Bosque 03 (el del Guardabosques, con la cabaña)** → Cueva del Canouro. El Bosque 03 sustituye a `BosqueCabana` en `Niveles.RUTA_DEMO`.
- **Hoja ZONAS del mapa conceptual** (fila BOSQUE_GUARDABOSQUES): lago al norte como muro natural; se gana **suelo**, que da ventaja contra el Canouro (suelo + fuego = trampa); 60 × 40; puzles con una nota cada uno; la última nota en la cabaña. Lo que ya no vale de esa fila: el puente que se alimenta con agua y los goblins asesinos (cambios del 19/12).
- **PUZLES NUEVOS** (28/11): `suelo_trampa_senda` aceptado; el suelo se da **al principio o a mitad del nivel, nunca al final**.
- **MS-16**: el glifo del Guardabosques es **suelo**.
- **La historia (guion de Monte Sumicio)**: el Guardabosques era **Leonardo**. Marimanta le advirtió que no volviera a la cabaña y él no le hizo caso. Desapareció poco antes de la Noche de la Fada. «El Canouro pudo alargar su agonía cuanto deseó.»
- **Concepto de notas del cuaderno** (20/11): las páginas de Leonardo tienen tinta propia (sepia `#4B2D1B`) y pueden «despertar» con brillo verde.
- **Canouros** (18/12): ninguno en los bosques; se reservan para el jefe.
- **Cambios del 19/12**: el bosque acaba **dentro de la cabaña** y la pelea es en la Cueva del Canouro; se entra por **un camino secundario** de Sumicio; enemigos = **jabalíes de madera y limos de agua y de tierra** (ninguno de fuego); **ningún puzle pide flecha**; **sin agua: el sello de agua se da después del Canouro**.

## Consecuencia del agua tras el Canouro (fuera de este bosque)

Hoy Marimanta da la runa de agua al entregar el encargo de la Fraga (`escenas/monte_sumicio_visita.gd`, `ENTREGA`: «Guarda una runa de agua»), y `Niveles.HECHIZOS_RUTA` da agua desde la cueva. Las dos cosas hay que cambiarlas: el cofre de Marimanta pasa a dar otra cosa y el agua se gana al caer el Canouro. Tarjeta en «Por hacer».

## Idea en una frase

**El Bosque 03 va de seguir los pasos de Leonardo.** Cada papel suyo cuenta un trozo de lo que le pasó y enseña algo que servirá contra el Canouro: que el fuego en el suelo lo para, que la luz le quita la niebla y dónde está su cueva. Es un bosque de **fuego y suelo**: la jugadora gana el suelo al principio y lo practica hasta llegar al jefe.

## El arco de los tres bosques (Pablo, 19/12)

> «Aqui podriamos cruzarlo con decisiones de transformación del escenario. De esta manera Bosque 01 - uso de los glifos, Bosque 02 - combinarlos, Bosque 03 y canouro transformacion elemental del escenario y dominio del fuego en un escenario.»

| Zona | Qué aprende la jugadora | Cómo se nota |
|---|---|---|
| Bosque 01 | **Usar** cada glifo | Kit corto (fuego, muro, rebote); un puzle por idea |
| Bosque 02 | **Combinarlos** | Ramales por claro; dos glifos en el mismo hechizo |
| Bosque 03 y Canouro | **Transformar el escenario** y dominar el fuego | Lo que se quema queda quemado y abre o cambia el mapa; la jugadora decide hasta dónde llega el fuego |

**Regla del Bosque 03: cada puzle deja el bosque cambiado, y el cambio se queda** (persistencia por banderas, como la colmena o el árbol talable). Al volver por el camino se ve lo que hizo la jugadora:

| Puzle | Qué cambia en el escenario |
|---|---|
| P1 La trampa | El espantajo queda quemado en su raíl; la senda, con su rastro negro |
| P2 El sequeiro | Una vez abierto, su hogar sigue humeando: se ve desde el cruce |
| P3 El arcón | La cera fundida queda en el suelo y las colmenas, abiertas |
| P4 La niebla | Los braseros quedan encendidos para siempre: la orilla, despejada |
| **P6 El contrafuego** | El zarzal ardido abre el paso a la cabaña; el prado se queda negro, con brotes |
| Canouro | Encender la cueva quita la niebla del jefe; la cueva acaba iluminada |

«Dominar» no es solo quemar: es **elegir qué arde y qué no**. Por eso entra un puzle nuevo, el contrafuego (P6), en el que lo difícil es que el fuego **no** llegue al castaño de Leonardo.

## Cómo se entra: la senda del guardabosques (Monte Sumicio)

- **Dónde**: en el camino de tierra que sube del Bosque 02, unas casillas antes de la empalizada, sale hacia el este **una senda estrecha** que se mete entre los árboles y baja. Sustituye a la salida de hoy (`a_guardabosques`, una losa con rótulo en mitad del claro).
- **Cómo se ve que es secundaria**: tierra más estrecha con hierba en medio, un poste caído con una tablilla («Posto do Garda») y marcas de hacha en los troncos, las que Leonardo hacía para no perderse. Las marcas siguen dentro del Bosque 03 por el camino bueno.
- **Cerrada hasta la misión principal 02**: un tronco atravesado y un centinela sumicio: «La senda del guardabosques está cerrada desde que él no volvió». Se abre cuando Marimanta da la misión.
- **La misión principal 02** (Marimanta, al entregar el encargo; texto provisional):
  - «Hay algo más. La cabaña de Leonardo sigue en el bosque del este. Nadie de los míos ha querido bajar.»
  - «Si queda algo de él, son sus papeles. Lo apuntaba todo. Tráeme lo que encuentres: quiero saber qué le pasó.»
  - «Ve por la senda vieja. El centinela te dejará pasar.»
- **Dentro del Bosque 03**, la llegada es un lugar a mano (`b3_senda_guardabosques`), como la subida del Bosque 02 (`salida` con `plantilla`, `; llegada`, `; salida_en`).

## El plano (60 × 44, el norte arriba)

```
 N  ~~~~~~~~~~~~~~~~ LAGO ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~ [9] boca de la cueva
    ~~~~~~~~~~~~~~~ ┌──────────┐ ~~~~~~~~~~~~~~~~ (huellas) ─────┘
    ~~~~~~~~~~~~~~~ │ CABAÑA 8 │ ─── senda de la orilla (cerrada)
                    │  patio   │
         castaño 7 ·└──cancela─┘
                         │
                  [P6] el contrafuego (zarzal y prado seco)
                         │
                  [P4] el paso de la niebla (orilla)
                         │
  [P2] el sequeiro ──── CRUCE ─────────── [P3] el arcón de las colmenas
                         │       \
                         │        [P5] la cuesta de los limos · [E] el jabalí y el suelo
                [P1] la trampa en la senda
                         │
              [2] cobertizo del espantajo: SUELO
                         │
              [1] la pontella sobre el arroyo (sin puzle)
                         │
  [0] llegada: la senda desde Monte Sumicio (SO)
```

## Recorrido

| Tramo | Qué pasa | Qué aprende la jugadora |
|---|---|---|
| **1. La entrada** | Baja la senda y cruza el arroyo por la pontella de Leonardo (una losa, del concepto de la cabaña). Cobertizo del espantajo: cofre legendario con **suelo**. Justo después, **la trampa en la senda** (P1). | Primer uso del suelo, sin enemigos. Es lo que luego se hace con el Canouro. |
| **2. Los claros de Leonardo** | Un cruce con dos ramales obligatorios en cualquier orden: **el sequeiro** (P2) y **el arcón de las colmenas** (P3). Dos desvíos opcionales: **la cuesta de los limos** (P5) y **el jabalí y el suelo** (E). Jabalíes de madera y limos por el camino. | El suelo como fuego que dura, el haz que calienta y el muro contra un grupo. |
| **3. La orilla y la cabaña** | **El paso de la niebla** (P4) por la orilla del lago. Con los cuatro papeles, la llave bajo el castaño. **El contrafuego** (P6): quemar el zarzal que cierra la cabaña sin que el fuego alcance el castaño. Huellas grandes junto al agua. Dentro de la **cabaña**, el último papel y el final. Al salir se abre la senda de la orilla hacia **la cueva**. | La luz abre la niebla (lo que pide el jefe). Calma antes del jefe; la cabaña es refugio. |

## Puzles (ninguno pide flecha ni agua)

| # | Puzle | Cómo se resuelve | Papel | Estado |
|---|---|---|---|---|
| P1 | La trampa en la senda | El espantajo lleva un capote mojado y un golpe de fuego no lo prende: fuego + suelo en su raíl, y arde al pisarlo | 1 | Concepto aceptado el 28/11; pieza y plantilla nuevas |
| P2 | El sequeiro de las castañas | La puerta del sequeiro solo se abre mientras arde su hogar: fuego + suelo en la boca del hogar y andar a la puerta mientras duran las brasas. Con el haz habría que quedarse quieta | 2 | Nuevo: hogar que cuenta como encendido y medir cuánto dura el fuego del suelo |
| P3 | El arcón de las colmenas | Fuego + haz sostenido funde la cera del arcón (la flecha golpea, el haz calienta) | 4 (la llave) | Nuevo, con pieza nueva (sello de cera) |
| P4 | El paso de la niebla | La orilla está tapada por niebla con pozas escondidas: fuego + haz (4 casillas) de brasero en brasero; cada uno despeja su alrededor | 3 | Nuevo: pieza de niebla que se aparta con la luz |
| P5 | La cuesta de los limos (opcional) | Limos de tierra bajan rodando en tandas por una cuesta de tres de ancho: un muro de fuego al pie los quema. El haz a lo largo también vale | — | Nuevo: boca que suelta limos en tandas |
| P6 | El contrafuego | Un zarzal cierra el paso a la cabaña y entre él y el castaño hay hierba seca: haz de fuego a lo ancho del paso estrecho (cortafuegos), luego fuego al zarzal y salir del prado. El incendio para en lo quemado | — (abre la cabaña) | Nuevo: zarzal, propagación por la hierba con tope propio, castaño que rebrota |
| E | El jabalí y el suelo (épico) | Fuego + suelo en el callejón por donde embiste: se le prende la barda | — | Nuevo |

Cada forma tiene su uso: el **suelo**, trampa para lo que se mueve (P1, E) y fuego que dura cuando te vas (P2); el **haz**, calor sostenido (P3) y alcance para encender sin acercarse (P4); el **muro**, tres de ancho contra un grupo (P5). Y el P6 junta todo: decidir por dónde va el fuego.

Quitados el 19/12: el puente de zarcillos, el muíño seco y la leñera que no se apaga (agua); «Los que no se ven» (goblins); el muíño de la ribera (flechas).

## Los papeles de Leonardo

La pieza `nota` que ya existe (Bosque 02), con la tinta de Leonardo. Textos provisionales:

| Papel | Dónde | Qué cuenta |
|---|---|---|
| **1** | Pinchado en el espantajo (P1) | «Fuego en el suelo, justo donde va a pisar. No lo mata, pero lo para en seco. El espantajo ha ardido tres veces esta semana: el Canouro no.» |
| **2** | En el canizo del sequeiro (P2) | «El Canouro bebe en el lago de noche. Trae la niebla pegada al lomo: donde pisa, no se ve nada.» |
| **3** | Junto al último brasero de la orilla (P4) | «Cuando encendí las antorchas, la niebla se abrió y le vi los ojos. Tiene miedo a la luz, no al fuego.» |
| **4** | En el arcón de las colmenas (P3) | «Marimanta me ha prohibido volver a la cabaña. Dice que el Canouro ya sabe dónde duermo. Volveré una vez más. La llave, donde siempre: bajo el castaño.» |
| **5** | Dentro de la cabaña, en la mesa, junto a un mapa del lago | «Me ha apagado las antorchas una a una. Sé de dónde sale la niebla: de la boca de la peña, al otro lado del lago. Si no vuelvo, que alguien lleve fuego hasta allí.» |

- La llave aparece bajo el castaño con los cuatro papeles leídos, en cualquier orden. Mid lo apunta en su cuaderno: «Ya sé dónde dejó la llave». Los desvíos (P5 y E) dan cofres, no papeles.
- Los textos siguen el guion de Sumicio (Leonardo desaparece **antes** de la Noche de la Fada). La nota del concepto del cuaderno que hablaba de esa noche habría que cambiarla.

## El final dentro de la cabaña

- La cabaña modular está en el juego como lugar (`lugar_cabana_guardabosques`), pero **no tiene interior**. Hace falta uno pequeño, como el de la Torre Verde (`escenas/interior_torre.gd`): el hogar apagado, la mesa con el papel 5 y el mapa del lago, la cama y el gato.
- Al leer el papel 5: escena corta (el papel «despierta» con el brillo verde), la misión pasa a «Ir a la Cueva del Canouro» y se abre la senda de la orilla.
- La cabaña es **refugio**: descanso y cura. Último sitio seguro antes del jefe.
- **Falta decidir quién te dice que vayas a la cueva** (pregunta en «Decide Pablo»). Mi recomendación: **nadie en persona**, lo dice el último papel.

## Recompensas

- **Obligatorias**: glifo **suelo** (legendario, primer tercio) y la **llave** de la cancela.
- **El legado de Leonardo (en la cabaña)**: un glifo libre. Con el arco del 19/12, mi recomendación pasa a ser **Crecer** (ᚷ, «crece mientras vive»): el fuego que se extiende es el que transforma el escenario, y contra el Canouro sirve para iluminar más cueva con un solo hechizo. La otra candidata es **Carga** (⧖, «espera y sale más fuerte»), más de combate que de escenario. Pregunta en «Decide Pablo».
- **Canouro**: el **agua** (decisión del 19/12).
- **Épicos**: el jabalí y el suelo (E) y la cuesta de los limos (P5). Qué da se decide con el mapa jugado («primero el mapa con los puzles, las recompensas después», 28/11). Una idea: el **cuarto hueco** de la página antes del jefe.
- **Básicos**: pociones, tinta, castañas y miel para vender en Sumicio.

## Enemigos (Pablo, 19/12)

- **Jabalíes de madera**: el enemigo principal. Se paran con el muro de fuego o con la trampa de suelo.
- **Limos elementales de agua y de tierra**, ninguno de fuego: de descanso entre puzles.
- **Ni goblins ni canouros.** Del Canouro solo el rastro: huellas en el barro de la orilla, niebla pegada al suelo y antorchas apagadas.

## Cómo se haría (cuando Pablo diga sí)

1. **Monte Sumicio**: la senda secundaria con el centinela, la misión 02 y quitar el agua del cofre de Marimanta.
2. **Kit `bosque03`**: se entra con fuego, flecha, haz, muro, rebote y buscar, 3 huecos; se gana el suelo.
3. **Tanda `bosque03_leonardo`** en el laboratorio (preparada: seis puzles y el orden).
4. **Prototipo `Bosque03Prototipo01`** con el generador de molde: la llegada, el lago y la cabaña a mano.
5. **Interior de la cabaña** y el final (papel 5, refugio, senda de la orilla hacia `PtCanouroJefe`).
6. **Playtest con métricas** y **horneado**.
