# Activador de agua: embudo + flotador (7/12/2026)

Decisión de Pablo (chat, 7/12; DIARIO): el interruptor de agua es un **mecanismo** que se mueve con agua, no un botón ni una
pila. Sustituye al botón azul y a la pila de ofrenda de `pulsador modo=agua` y a MS-305 (pila, abrevadero y cuenco).
Propuesta de la que sale: `docs/PROPUESTA_REDISENO_OBJETOS_POCO_CLAROS_2026-12-07.md`.

## 1. Cómo funciona (lo que ve la jugadora)

```
  [embudo]  ~~~ canal a la vista ~~~>  [columna con flotador] ──engranaje──> reja / compuerta
  le disparo        el agua corre          el flotador sube         lo que se abre
```

1. **Embudo** (la casilla del pulsador, donde se dispara): una boca ancha, abierta hacia arriba y hacia la cámara. Seca en
   reposo. Dice «échame agua».
2. **Canal**: un canal abierto y bajo por el suelo, del embudo a la columna. Es el hilo que dice «esto mueve aquello», sin
   marcas ni colores. Se pisa (no bloquea) y no para hechizos.
3. **Columna con flotador**, pegada al marco de lo que abre, metida en el muro (no ocupa una casilla de paso). Lleva una
   **ranura vertical** delante por la que se ve el agua y el **flotador**. Encima del flotador, una **cremallera** que engrana
   con un **engranaje** en lo alto de la columna; el engranaje mueve la reja.

## 2. Estados

| Estado | Embudo | Canal | Columna | Reja |
|---|---|---|---|---|
| Reposo | seco, fondo oscuro | seco | flotador abajo, engranaje quieto | cerrada |
| Le cae agua | lámina de agua en la boca, salpicadura | corre un hilo de agua hacia la columna (≈0,5 s) | el nivel sube; flotador y cremallera suben; el engranaje gira | sube a la vez que el flotador |
| A medias (otra condición sin cumplir) | igual | igual | flotador arriba, engranaje gira **hasta el tope** y se queda | su **cerrojo** de agua se abre; la reja sigue cerrada por el otro cerrojo (punto 3) |
| Se acaba el tiempo (`rearme` > 0) | se seca | se seca | **gotea por la base** (fuga a la vista); el nivel y el flotador bajan durante los `rearme` segundos | baja con el flotador |
| Sin tiempo (`rearme=0`) | — | — | sin fuga: el flotador se queda arriba | abierta |

La altura del flotador es el **reloj**: no hace falta cuenta atrás. Cualquier agua vale (flecha, línea, ola, pilar, corriente
que caiga en el embudo), como decidió Pablo el 6/12 («solo entender que están mojadas»).

## 3. Reja con un cerrojo por condición

En muchas plantillas la pila no abre sola (`cuando=pila.pulsado si=placa.activo`). Para que se vea qué falta: la reja lleva
**un cerrojo por cada condición**, unido a su activador (el engranaje del flotador mueve el suyo; la losa, el brasero o el
receptor, el suyo). Cada cerrojo se abre cuando se cumple su condición; la reja sube cuando están todos abiertos. Esto da
también la «respuesta a medias» que faltó en «Todo con agua» y en «Cambia las llamas», y vale para otros activadores además
del agua. Es un cambio de la reja, no del activador. Diseño completo (surcos y cerrojos para todos los activadores):
`PROMPTS_CONEXIONES.md`.

## 4. Código (qué cambia y qué no)

- **No cambia:** `pulsador modo=agua` y sus parámetros (`rearme`), las reglas `; puzle`, las plantillas ni el comprobador. La
  señal `pulsado` / `soltado` sale igual.
- **Cambia el dibujo:** `_dibujar` de `objetos/pulsador_3d.gd` pone el embudo; un script nuevo (`objetos/flotador_agua_3d.gd`)
  dibuja canal, columna, flotador y engranaje y anima los estados con el tiempo de `rearme`.
- **Dónde va la columna:** junto a la pieza que la regla abre (`hace=rj.abrir`), en el lado del marco más cercano al embudo.
  El canal es el **surco** de `PROMPTS_CONEXIONES.md` con agua dentro, y se traza con sus reglas (también lejos o tras un muro).
- **Agua del canal:** solo dibujo; no entra en la simulación de agua (`AguaSim3D`).
- **Sin modelos todavía:** se puede montar primero con piezas simples (cajas y cilindros) para jugarlo, y cambiar a los GLB
  cuando lleguen.

## 5. Prompts para Meshy

Mismo método que `PROMPTS_ACTIVADORES.md`: una pieza por generación, el bloque de estilo del bioma al final (`[ESTILO RUINAS]`,
`[ESTILO BOSQUE]`, `[ESTILO CUEVA]` de ese documento), frente hacia +Z, origen en el centro de la base, casilla = 2,3 u. El agua
la pone el motor: ninguna pieza lleva agua. La piedra se tiñe luego al gris del suelo del bioma (como la campana y las losas).

**Prioridad:** ruinas primero (es donde están las salas combinadas con pila), después bosque (también vale para el pantano)
y cueva.

### 5.1 Ruinas

**`embudo_agua_ruinas`** (600–1 200 tris, 1024)
> A wide bronze funnel set on a short square carved stone pedestal, knee-high to a small character. The funnel mouth is large,
> round and open upward, tilted slightly toward the viewer (+Z), aged green-brown bronze with a thick rolled rim. A short stone
> spout at the base of the pedestal points sideways (+X) where a floor channel will connect. Empty and dry, no water.
> 1.0 units wide, 1.0 deep, 0.9 high. Origin at the center of the base.

**`canal_ruinas_recto`** y **`canal_ruinas_codo`** (200–500 tris cada uno, 512)
> A short straight section of an open stone water channel set into the floor: a shallow U-shaped carved stone gutter, its top
> edge 0.1 units above the floor, worn edges. Empty. 2.3 units long, 0.4 wide, 0.12 high. Origin at the center of the base.

(El codo: el mismo canal girando 90° en una casilla, «a 90 degree bend of the same channel, 2.3 by 2.3 units».)

**`columna_flotador_ruinas`** (800–1 500 tris, 1024)
> A tall square stone column built into a wall, beside a gate. On its front face, a long narrow vertical slot (window) from
> near the bottom to near the top, showing a hollow shaft inside. At the top of the column, a large iron cog wheel mounted on
> an axle, half sticking out of the side. A small stone inlet at the bottom where a floor channel enters. A thin crack at the
> base. Empty inside, no float, no water. 0.8 units wide, 0.8 deep, 2.6 high. Origin at the center of the base.

**`flotador_cremallera`** (300–600 tris, 512) — vale para los tres biomas, se recolorea
> A wooden float block with a vertical iron toothed rack bar rising from its top, like the moving part of a simple water
> lift. Amber-brown wood block with iron bands, the rack bar with clear square teeth on one side. Block 0.45 by 0.45 by 0.25
> units, rack bar 1.2 units tall. Origin at the center of the bottom of the block.

### 5.2 Bosque (y pantano)

**`embudo_agua_bosque`**
> A wooden hopper funnel made of planks with bark edges, square and wide at the top, narrowing down, standing on four short
> log legs, knee-high to a small character, tilted slightly toward the viewer (+Z). A short split-log spout at the bottom
> points sideways (+X). Empty and dry. 1.0 units wide, 1.0 deep, 0.9 high. Origin at the center of the base.

**`canal_bosque_recto`**
> A hollowed half-log water channel lying on the ground, bark outside, smooth wood inside, empty. 2.3 units long, 0.4 wide,
> 0.15 high. Origin at the center of the base.

**`columna_flotador_bosque`**
> A tall narrow wooden tower made of vertical planks held by rope lashings, with a long vertical gap between two planks on
> the front showing a hollow shaft inside. At the top, a big wooden cog wheel on a wooden axle. A small inlet at the bottom.
> Empty inside. 0.8 units wide, 0.8 deep, 2.6 high. Origin at the center of the base.

### 5.3 Cueva

**`embudo_agua_cueva`**
> A short thick stalagmite of dark basalt whose top is a wide natural funnel-shaped bowl, open upward and tilted slightly
> toward the viewer (+Z), with a natural groove running down one side to the floor (+X). Empty and dry. 0.9 units wide,
> 0.9 deep, 0.9 high. Origin at the center of the base.

**`canal_cueva_recto`**
> A shallow natural groove worn into a flat slab of dark basalt rock, like a dry stream bed. 2.3 units long, 0.45 wide,
> 0.1 high. Origin at the center of the base.

**`columna_flotador_cueva`**
> A tall hollow stalagmite column of dark basalt against a cave wall, with a long vertical natural crack on its front showing
> the hollow shaft inside, rimmed with tiny teal crystals. At the top, a cog wheel carved from pale stone on a stone axle.
> Empty inside. 0.8 units wide, 0.8 deep, 2.6 high. Origin at the center of the base.

(En la cueva, el flotador puede ser una **piedra pómez** clara, que flota de verdad: mismo modelo de flotador, recoloreado.)

## 6. Orden de trabajo propuesto

1. Montarlo con piezas simples en «Brasero y pila» y «Todo con agua» (las dos salas donde falló) para jugarlo ya.
2. Pablo genera en Meshy las cuatro piezas de ruinas; se arreglan y se cambian por las simples.
3. Cerrojo por condición en la reja (punto 3).
4. Bosque y cueva.
