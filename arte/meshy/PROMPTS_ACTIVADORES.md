# Activadores de puzle: inventario y assets legibles (3 de diciembre de 2026)

Pablo, 3/12: «no nos debería valer un botón que sea CUALQUIER MAGIA porque debe ser legible sin un cartel. Inventaria todos los
activadores que tenemos específicos y diseña assets coherentes con el puzle. Es posible que para el mismo activador necesitemos
assets distintos».

**Regla de diseño.** Un activador dice con su FORMA qué herramienta pide y qué mueve, sin rótulo:
- **qué pide** → el material o el gesto: algo que arde (mecha, aceite, cuerda), algo que se llena (pila, cuenco), algo que se hunde (losa), algo que se golpea (campana);
- **qué mueve** → está UNIDO a lo que mueve (la cuerda sale del torno de la prensa; el caño de la pila va hacia la compuerta; la cadena de la losa va a la reja);
- **dónde está** → el bioma cambia el material, no el gesto (una pila de piedra en las ruinas es un abrevadero de tronco en el bosque).

Por eso un mismo activador del código (p. ej. `pulsador modo=agua`) necesita **varios assets**: uno por bioma y, a veces, uno por lo que mueve.

## 1. Inventario (lo que hay en el juego)

Salen de `escenas/puzle.gd` (`SENALES`: unas 60 piezas pueden disparar una regla). Aquí, las que la jugadora ACTIVA con sus herramientas
en la demo (fuego, agua, tierra y los glifos de trayectoria). «Plantillas» = cuántas del catálogo lo usan hoy.

| Activador (código) | Se activa con | Dibujo hoy | ¿Se lee sin cartel? | Plantillas |
|---|---|---|---|---|
| `brasero` | fuego | brasero por bioma (`$MODELO`) | **Sí** | muchas |
| `contador` (varios braseros) | fuego en todos | braseros + tótem contador | Sí (los braseros); el tótem no dice cuántos faltan | braseros_puerta… |
| `secuencia` (braseros en orden) | fuego en orden | braseros iguales | **No**: nada dice el orden | lab de fuego |
| `cuerda` | fuego (se quema) | cuerda colgada | Sí si está **atada a lo que sostiene**; suelta, no | puente_cuerda, rv22, t3_prensa/t3_mazo/tr_prensa_paso (3/12) |
| `seto` | fuego | seto | Sí | rv27, roca_tras_seto |
| `barril` | fuego (explota) | barril | Sí | barril_muro… |
| `pulsador modo=magia` | **cualquier** hechizo | botón rojo + «CUALQUIER MAGIA» | **No** | 10: dragon_agua_reja, placa_y_boton, rg_galeria_partida, rv20, rv23, vagoneta_aguja, vagoneta_boton (t3_prensa, t3_mazo, tr_prensa_paso ya cambiados a cuerda) |
| `pulsador modo=agua` | agua | botón azul + «SOLO AGUA» | **No** | 14: cofre_balsa, dos_riegos, fuga_reja_reloj, puente_cuerda, retener_cuenca, rg_cisterna, rg_pila_esquina, riega_pulsador, rv11, rv17, rv22, rv25, lab_vaso_ancho(×2) |
| `pulsador modo=presencia` (placa) | pisar / peso | losa + «PÍSAME» / «PESO 2» | **A medias**: la losa se lee, el peso no | 26 (placa_y_boton, balanza_rocas, rv16, tr_mazo_paso…) |
| `molino` | corriente de agua | rueda | Sí | molino_paso_bajo… |
| `nivel` | el agua llega a la marca | poste de nivel | En curso (MS-275: banda y testigo) | lab de agua |
| `compuerta abre_con=` | fuego / agua / hielo / explosión | por material | Sí (madera arde, hielo funde) | varias |
| `muro` agrietado | tierra (golpes) / explosión | piedra con grietas | Sí | barril_muro, rv19… |
| `mecanismo` (atascar) | algo con peso en su casilla (losa de tierra, roca, bloque) | prensa / mazo / pinchos | **A medias**: nada dice «aquí cabe una losa» | rg_*, tr_*, t3_* |
| `mural` | agua (lava el barro) | losa con barro | A medias | lab de fuego |
| `bancal` | agua (germina) | tierra | A medias: no se ve que espera agua | demo |
| `lava` | agua (enfría) | lava | Sí | rv25, lava_roca_peso |
| `mamoa` | tapar (bloque, tierra) | brocal | Sí | cueva |
| `receptor` / `estatuas` / `pared_hueca` / `geoda` / `estalagmita` | pulso (raido) de un elemento | cristales, estatuas | Hay que teñirlos del elemento que piden | cueva |

**Conclusión.** Los tres modos del `pulsador` son los que dependen de un cartel. El resto se lee por su forma, salvo la **secuencia**
(no dice el orden), el **mecanismo** (no dice que se atasca) y la **cuerda suelta** (no dice qué mueve).

## 2. Diseño: qué asset pide cada activador

### 2.1 «Cualquier magia» → se QUITA como concepto
No hay un objeto que pida «cualquier hechizo» y se entienda. Cada botón de magia se sustituye por el activador del elemento que pide
el puzle, o por uno de estos dos gestos legibles:
- **Golpe a distancia** (lo que de verdad hacía el botón: dar con un hechizo lejos, a veces tras una esquina con *rebote* o *buscar*):
  una **campana** que suena al darle. Ruinas: campana de bronce verdoso en un pórtico bajo de piedra. Bosque: un carillón de tablas
  colgadas de una rama. Cueva: un cristal resonante en su pedestal (ya existe: `geoda`).
- **Cortar lo que mueve** (prensa, mazo, compuerta colgada, puente): la **cuerda** con su torno o polea, unida al mecanismo (ya hecho en t3_prensa, t3_mazo, tr_prensa_paso; falta el asset del torno).

### 2.2 Agua («SOLO AGUA») → algo que se LLENA
El gesto es llenar un recipiente que está seco; el estado lleno se ve (agua dentro).
- **Ruinas: pila de piedra** con un caño que sale hacia lo que abre (la compuerta, la reja). Vacía: fondo seco y agrietado. Llena: agua.
- **Bosque: abrevadero de tronco hueco** con una canaleta de madera.
- **Cueva: cuenco en lo alto de una estalagmita** (agua que gotea).
- Si lo que mueve es un mecanismo de agua (noria, molino), mejor el propio **molino** (ya legible).

### 2.3 Pisar / peso («PÍSAME», «PESO 2») → la losa dice cuánto pide
- **Pisar (peso 1): losa pequeña** hundible, con **huellas de pies talladas**. Ruinas: piedra; bosque: trampilla de tablas; cueva: basalto.
- **Peso 2 (roca o bloque): losa GRANDE** con una **argolla** y la **huella cuadrada de un bloque** tallada encima (dice «aquí va algo pesado»), y el marco hundido.
- La que ya hay (`placa_peso.tscn`, `PiezaPuzle placa`) vale para peso 1; la de peso 2 es nueva.

### 2.4 Atascar un mecanismo → la ranura se ve
Junto a la prensa, el mazo o los pinchos, una **guía con hueco**: la ranura o la base donde se ve que encaja una losa. Es un detalle
del asset de la trampa (no un objeto aparte): en el pilar-guía de la prensa, un **tope de hierro roto**; bajo los pinchos, la losa
ya lleva los agujeros.

### 2.5 Secuencia de braseros → el orden se ve
Pies de brasero con **una, dos y tres muescas** (o tres alturas de pie). Es una variante del brasero de ruinas, no un objeto nuevo.

## 3. Prompts para Meshy

Mismo método que `PROMPTS_RUINAS_TRAMPAS.md`: una pieza por generación, bloque de estilo del bioma al final, escala uniforme, frente
hacia +Z, origen en el centro de la base. Casilla = 2,3 u.

```
[ESTILO RUINAS] Stylized hand-painted game asset, chunky rounded readable shapes, clean silhouette that reads from a high
top-down camera. Cool desaturated pale grey stone with a faint lavender undertone, small patches of dull dark olive moss only
on lower edges, near-black charcoal forged iron with soft grey highlights, aged grey-brown wood, muted grey-tan rope.
Matte, no baked shadows, no glow, no text, no symbols, no runes. Single object, centered, no base, no ground plane,
no water, no background, no outline.
```
```
[ESTILO BOSQUE] Stylized hand-painted game asset, chunky rounded readable shapes, clean silhouette that reads from a high
top-down camera. Warm brown weathered wood with visible bark, soft fresh green moss patches, small ferns at the foot only if
natural, muted tan rope. Matte, no baked shadows, no glow, no text, no symbols, no runes. Single object, centered, no base,
no ground plane, no water, no background, no outline.
```
```
[ESTILO CUEVA] Stylized hand-painted game asset, chunky rounded readable shapes, clean silhouette that reads from a high
top-down camera. Dark cool blue-grey basalt with soft rounded edges, faint pale mineral streaks, tiny teal crystal accents
only where natural. Matte, no baked shadows, no glow, no text, no symbols, no runes. Single object, centered, no base,
no ground plane, no water, no background, no outline.
```
(3/12: escritos para este documento; en Meshy, siempre al final del prompt.)

**Prioridad:** 1) pila de agua de ruinas, 2) losa de peso 2, 3) torno con cuerda, 4) campana, 5) abrevadero de tronco, 6) cuenco de estalagmita, 7) pies de brasero con muescas.

### 3.1 `pila_agua_ruinas` (800–1 500 tris, 1024)
> A small square stone water basin standing on the floor, waist-high to a small character, thick rim with worn edges, a short
> carved stone spout on one side pointing outward (+X), the inside EMPTY and dry with a cracked bottom. 1.2 units wide,
> 1.2 deep, 0.8 high. No water, no runes. Origin at the center of the base.

(El agua de «llena» la pone el motor: un plano de agua dentro. Así un mismo modelo da los dos estados.)

### 3.2 `losa_peso_grande` (600–1 200 tris, 1024)
> A large square stone pressure plate set into the floor, its top 0.08 units above the floor, sunk in a slightly wider square
> stone frame. On the plate, a shallow carved square outline the size of a heavy block (0.9 by 0.9 units) and a forged iron
> ring lying flat at one edge. 1.8 units wide, 1.8 deep. Origin at the center of the top face.

### 3.3 `torno_cuerda` (600–1 200 tris, 1024)
> A small wooden winch for a stone trap: a horizontal grey-brown wooden drum between two short stone posts, a thick rope wound
> on the drum with one end going up and out (+Y, then +Z) as if pulling a heavy weight, iron brackets. 0.9 units wide,
> 0.6 deep, 0.9 high. Origin at the center of the base.

(La cuerda que sube la pone el juego, `Cuerda3D`, desde el tambor hasta el mecanismo: así se ve qué mueve.)

### 3.4 `campana_portico` (800–1 500 tris, 1024)
> A low stone gateway with a bronze bell hanging under its lintel: two short square stone posts, a flat stone lintel on top,
> a medium bell of dull green-brown bronze hanging from an iron hook, a clapper visible. 1.4 units wide, 0.6 deep, 1.6 high.
> Origin at the center of the base.

### 3.5 `abrevadero_tronco` (bosque) (600–1 200 tris, 1024)
> A hollowed log water trough lying on two small wooden trestles, bark on the outside, empty and dry inside, a short wooden
> chute at one end (+X). 1.6 units long, 0.6 wide, 0.6 high. Origin at the center of the base.

### 3.6 `cuenco_estalagmita` (cueva) (600–1 200 tris, 1024)
> A short thick stalagmite of dark basalt with a natural shallow stone bowl worn into its top, empty, a thin groove running
> down one side. 0.7 units wide, 0.7 deep, 1.0 high. Origin at the center of the base.

### 3.7 `brasero_pie_muescas_1/2/3` (ruinas)
Variante del brasero de ruinas: mismo cuenco, pie con **una, dos o tres muescas** horizontales anchas talladas (sin números ni runas).
Tres generaciones o una y se tallan las muescas en Blender.

## 4. Qué está hecho ya (3/12)
- `t3_prensa`, `t3_mazo` y `tr_prensa_paso`: el botón «cualquier magia» pasa a ser la **cuerda** que mueve el mecanismo (fuego la corta). Comprobado jugando.
- Dos **salas combinadas** de 3 × 3 (`t3c_prensa_reja`, `t3c_pinchos_braseros`): atascar con tierra + encender con fuego, las dos obligatorias. Comprobado jugando (6 de 6).
- Pendiente de los assets: cambiar los 7 botones de magia que quedan en otras plantillas y los 14 de agua y 26 de placa, plantilla a plantilla, al llegar los modelos.

## Estado (3/12, noche)
Pablo generó la campana, las dos losas, el torno y los tres braseros con muescas: arreglados y montados en el juego (`activadores/LEEME.md`).
Falta generar la pila de agua de las ruinas y sus versiones de bosque y cueva (`pila_agua_ruinas`, `abrevadero_tronco`, `cuenco_estalagmita`).
