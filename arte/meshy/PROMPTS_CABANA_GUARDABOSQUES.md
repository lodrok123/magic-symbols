# Prompts: la cabaña del guardabosques (12/12/2026)

Pablo (chat, 12/12): dos conceptos de la cabaña (`docs/conceptos/cabana_guardabosques/concepto_1_camino.webp` y
`concepto_2_cabana.webp`) y «sí, prepáralos». Son las piezas que el inventario dio como **modelo nuevo** (tarjeta «Cabaña del
guardabosques: piezas que faltan del concepto»). Lo demás existe o se adapta y no se genera.

Método de siempre: **una pieza por generación** y el bloque [ESTILO CABAÑA] **al final** de cada prompt. Frente hacia +Z, origen en
el centro de la base, casilla = 2,3 u, jugadora ~1 u. Al bajar: `meshy\entrada\<id>.glb` → `INTEGRAR_PIEZAS.cmd`.

- **La casa (1) es un kit modular** de 9 módulos sobre la rejilla de casillas. Todo en *Text to 3D*.
- **Sin luz pintada**: la ventana, el farol y los charcos los pone el motor. Si la ventana sale amarilla encendida, se repite.
- **Sin deformar** al colocar: se pide ya con la proporción que va a tener (la huella de cada título).
- Nada de texto ni de suelo.

```
[ESTILO CABAÑA] Stylized hand-painted game asset with visible soft brush strokes, chunky rounded readable shapes, clean
silhouette that reads from a high three-quarter top-down camera. Rural Galician mountain feel, old, lived-in and cozy, never
scary. Warm grey granite with lichen, dark blue-grey slate, weathered warm brown wood, soft olive-green moss on the upper
faces. Matte, no baked shadows, no glow, no emissive, no painted light, no text. Single object, centered, no ground plane,
no grass, no background, no outline.
```

---

## 1. La casa, modular (Pablo, 12/12: «lo mejor no es generarla de una pieza sino de forma modular») · 9 módulos

La casa del concepto sale con 3 casillas de frente y 2 de fondo. Todos los módulos comparten la **rejilla**: 2,3 u de ancho
(una casilla), muro de 2,4 u de alto y 0,45 u de grueso. Se piden ya con esa proporción: **no se estiran** al montar.

Montaje de la cabaña (el guardabosques): frente = `muro_puerta` + `muro_ventana` + `muro_recto`; fondo = 3 × `muro_recto`;
cada lado = 2 × `muro_recto` + 1 `hastial`; 4 `esquinal` en las esquinas; tejado = 3 `tejado_tramo` por faldón (6, los de atrás
girados 180°) + 3 `cumbrera`; 1 `chimenea`; 1 `porche` sobre la puerta.

Las juntas se tapan solas: el `esquinal` cubre las esquinas, la `cumbrera` la unión de los dos faldones y el alero la cabeza
del muro. Para que la piedra de los nueve módulos sea la misma, al integrar se les pone el **material común de su familia**
(granito, pizarra, madera: `estilo común de packs`, MS-318) en vez de la textura de cada generación.

Con el mismo kit salen la leñera (pieza 2: se puede montar con `tejado_tramo`), un cobertizo, una casa más larga o una ruina
sin tejado.

### 1a. `casa_muro_recto` · 1 500-2 500 tris · 2,3 × 2,4 × 0,45 u

```
A straight modular wall segment of a rustic stone cottage, a flat rectangular slab of wall wider than tall. Built of large
irregular rough-cut granite ashlar blocks in four uneven courses with visible joints, slightly rounded block faces. The two
side ends, the top and the bottom are cut perfectly flat and straight so identical segments can be placed side by side.
Same stonework on front and back. A little moss at the foot. No door, no window, no roof.
[ESTILO CABAÑA]
```

### 1b. `casa_muro_puerta` · 2 500-4 000 tris · 2,3 × 2,4 × 0,45 u

```
The same modular granite ashlar cottage wall segment, with a doorway in the middle: two big upright jamb stones and one
long heavy stone lintel, and a closed sturdy door of five vertical weathered wooden planks with two iron strap hinges and an
iron ring knocker. One wide flat stone doorstep at the foot. Flat straight side ends and flat top. No porch, no roof.
[ESTILO CABAÑA]
```

### 1c. `casa_muro_ventana` · 2 500-4 000 tris · 2,3 × 2,4 × 0,45 u

```
The same modular granite ashlar cottage wall segment, with one small square window in the middle: stone sill, stone
lintel, a simple wooden frame with a cross bar and plain dark glass, deep set in the thick wall. A little ivy climbing one
side of the window. Flat straight side ends and flat top. No shutters, no roof.
[ESTILO CABAÑA]
```
Notas: el cristal **oscuro**; la luz cálida es una luz del motor detrás.

### 1d. `casa_esquinal` · 600-1 200 tris · 0,55 × 2,5 × 0,55 u

```
A square corner pillar for a stone cottage, made of six big granite quoin blocks stacked alternately long and short,
slightly bigger and more regular than normal wall stones, chipped rounded edges, moss at the foot. Tall and narrow, same
stonework on all four sides, flat top.
[ESTILO CABAÑA]
```

### 1e. `casa_hastial` · 1 500-2 500 tris · 4,6 u de base (2 casillas), 1,5 u de alto, 0,45 u de grueso

```
A triangular stone gable wall piece for the top of a cottage side wall: a low wide isosceles triangle of the same irregular
granite ashlar blocks, the two sloping edges cut straight to carry a roof, flat straight bottom edge. One tiny dark
ventilation slit near the peak. Only the triangle, no wall below, no roof.
[ESTILO CABAÑA]
```

### 1f. `casa_tejado_tramo` · 2 500-4 000 tris · 2,3 u de ancho, ~3,2 u de largo en pendiente (cubre 2,3 u de fondo más 0,5 u de alero), pendiente ~30°

```
One modular section of a rustic slate roof slope, a single tilted rectangular roof panel. Covered with big thick irregular
hand-cut slabs of dark blue-grey slate in five overlapping rows, uneven lower edges, a few slabs slightly crooked, patches
of olive-green moss between the rows. The lowest row overhangs as eaves. The underside shows three rough wooden rafters.
The left and right sides are cut straight so identical panels can be placed side by side. Only one slope, no ridge, no walls.
[ESTILO CABAÑA]
```
Notas: si salen tejas pequeñas y regulares, añadir *"very large stone slabs, only five rows"*. El faldón de atrás es el mismo
tramo girado.

### 1g. `casa_cumbrera` · 600-1 000 tris · 2,3 u de largo, ~0,7 u de ancho

```
A roof ridge cap piece for a slate roof: a straight row of six flat slate slabs laid like an upside-down V along the ridge,
overlapping each other, weighed down with three rounded stones, thick moss growing along the top. Straight and
horizontal, flat cut ends so identical pieces can be placed in a row.
[ESTILO CABAÑA]
```

### 1h. `casa_chimenea` · 800-1 500 tris · 0,8 × 0,8 u de planta, 1,6 u de alto

```
A short square stone chimney of stacked rough granite blocks, slightly tapering, with a flat slate cap resting on four
small corner stones leaving dark smoke openings on the sides. Moss on the cap. The base is cut at a slope so it can sit
on a tilted roof.
[ESTILO CABAÑA]
```
Notas: el humo es una partícula del motor. La base se hunde en el tejado al colocarla.

### 1i. `casa_porche` · 1 500-3 000 tris · 2,3 u de ancho, 1,6 u de vuelo, 2,6 u de alto

```
A small rustic lean-to porch to stand against a cottage wall over a door: two crooked forked tree-trunk posts holding a
rough wooden beam and four rafters, with a small sloping roof of big dark slate slabs with moss. One small iron hook
under the beam for hanging a lantern. Open on three sides, flat open back, no wall, no door, no floor.
[ESTILO CABAÑA]
```
Notas: el farol se cuelga del gancho (`sh_farol_pared` o `lost_lantern`).

### Riesgos del kit

- Meshy no garantiza medidas: al integrar, cada módulo se **recorta** a la rejilla (no se escala en un solo eje).
- Los cantos «planos» suelen salir redondeados: por eso existen el esquinal y la cumbrera.
- Son 9 generaciones en vez de 1. Si el kit no casa bien, el plan B es generar la casa entera en *Image to 3D* con el
  concepto 2 y trocearla en Blender con estas mismas medidas: la piedra sale idéntica en todos los módulos.

## 2. `lenera_pizarra` · leñera · 3 000-5 000 tris · ~2,2 u de ancho, ~1 u de fondo, ~1,5 u de alto

```
A small rustic firewood shelter: four short rough wooden posts and a single sloping roof made of three big dark slate
slabs with moss on top. Under the roof, a neat full stack of split firewood logs seen from their round cut ends, warm
orange-brown wood with visible rings, held between the posts. A few loose logs leaning on one side. Open front, meant
to stand against a wall.
[ESTILO CABAÑA]
```

## 3. `cancela_madera` · portilla del cierre · 1 500-3 000 tris · 1 casilla de luz (~2,3 u de ancho con los postes, ~1,3 u de alto)

```
An old rustic wooden field gate standing half open: a frame of rough hand-cut planks with three horizontal boards, one
diagonal brace and pointed picket tops, hung with two iron strap hinges from a thick weathered wooden post, and a second
matching post on the other side for the latch. Slightly crooked and sun-bleached, a bit of moss at the foot of the posts.
Only the gate and its two posts, no wall, no fence.
[ESTILO CABAÑA]
```
Notas: si se quiere abrir y cerrar, pedir aparte **la hoja sola** (*"only the gate leaf, closed, no posts"*) y los postes como
segunda pieza. Los muros de al lado son `shd_stone_fence_*`.

## 4. `castano_trasmocho` · castaño viejo podado · 8 000-14 000 tris · tronco ~1,6 u de grueso, ~6 u de alto, copa ~6 u

Referencia: el árbol de la derecha del concepto 1.

```
A very old pollarded sweet chestnut tree. A short, extremely thick, gnarled and twisted trunk with deep spiral bark
ridges, burls and a small dark hollow, covered in moss on one side. At about one third of the height the trunk ends in a
swollen knobbly head from which many thinner straight branches shoot upwards and outwards. A broad rounded canopy made
of a few big chunky leaf clumps, long serrated bright yellow-green chestnut leaves, with several round spiky green-brown
chestnut burrs hanging among them. Thick roots gripping the ground.
[ESTILO CABAÑA]
```
Notas: la copa en **masas grandes**, no hoja suelta (cámara alta). Si el follaje no se ve desde arriba, tronco y copa por separado
como en los robles de `arte/piloto_v7`.

## 5. `erizos_castana` · erizos y castañas del suelo · 600-1 200 tris · ~0,6 u de ancho

```
A small ground scatter of chestnuts: three round spiky chestnut burrs, golden-brown with soft short spines, one closed,
one half open showing two glossy dark brown chestnuts inside, one split in halves and empty, plus four loose shiny
reddish-brown chestnuts and two dry brown oak leaves lying next to them. Small flat pile, slightly oversized and toy-like.
[ESTILO CABAÑA]
```
Notas: puede servir también de recogible (castañas) si se quiere. Para variar, girarlo; no hace falta una segunda pieza.

## 6. `pontella_losa` · puente de una losa · 1 500-3 000 tris · ~3,2 u de largo, ~1,6 u de ancho, ~0,7 u de alto

```
A tiny ancient clapper bridge: one single long flat thick granite slab with rounded worn edges, resting on two low
piers of three stacked rough stones each, one pier at each end. The top of the slab is flat and walkable, slightly
worn in the middle, with moss and lichen along the edges and at the base of the piers. No railings, no water.
[ESTILO CABAÑA]
```
Notas: la cara de arriba **plana** y a una altura que se pise sin escalón (la losa se hunde en las orillas, no se estira). Cruza
un cauce de 1 casilla.

## 7a. `botas_guardabosques` · 400-800 tris · ~0,35 u de ancho, ~0,3 u de alto

```
A pair of worn brown leather ankle boots standing side by side, thick soles, loose untied laces, soft creases, a little
dried mud on the toes, slightly oversized and toy-like.
[ESTILO CABAÑA]
```

## 7b. `manta_cuadros` · 400-800 tris · ~0,6 u de ancho, ~0,45 u de alto

```
A thick woollen plaid blanket draped over an invisible horizontal rail, hanging down on both sides in soft heavy folds,
big checks in warm orange, cream and grey, short tassel fringe on the two ends. Only the blanket, no bench, no chair.
[ESTILO CABAÑA]
```
Notas: va sobre el respaldo de `prov_bench` o `lost_bench`. Si sale con mueble debajo, repetir con *"floating cloth only"*.

## 8. `berrocal_lejano` · telón del horizonte · 2 000-4 000 tris · ~20 u de ancho, ~8 u de alto (se coloca lejos, fuera del mapa)

Referencia: el cerro del fondo del concepto 1.

```
A distant rocky hilltop: a broad soft rounded hill with a crown of big weathered granite tors on its summit, a cluster of
tall stacked rounded boulders and blocky outcrops like a natural ruined castle, pale warm grey-pink rock. The slopes
below are smooth simple heather and grass in muted blue-green. Very simple large shapes, low detail, meant to be seen
far away as a silhouette. Flat base.
[ESTILO CABAÑA]
```
Notas: es fondo, no se pisa ni lleva choque. Antes de generarlo, probar si basta con `prov_rock_cliff_*` o `pn_savanna_bigboulders_0`
apilados y teñidos de azul por la niebla.

---

## 9. `banco_guardabosques` · 1 500–2 500 tris · 1,8 × 0,58 × 0,95 u

Mejora opcional para el patio ya montado. Referencia en el concepto 2, bajo la ventana. Sustituye a `prov_bench`, su respaldo y la manta 7b. Conservar las botas separadas.

```
One rustic chestnut wood garden bench, two wide uneven honey-brown planks for the backrest,
a thick worn seat and four short splayed legs. A heavy woven wool blanket hangs over the
right third of the backrest, folds across the seat and drapes over the front edge with a
short chunky fringe. Large muted rust red, oatmeal and slate blue checks, readable from
above. Leave the space under the seat open for a separate pair of boots. No armrests,
no boots, no ground, no wall. Flat feet, front facing forward.
[ESTILO CABAÑA]
```

## Prioridad tras el montaje del patio

Para el arroyo, generar primero la pontella del apartado 6. El modelo provisional es liso y el vado del mapa ocupa dos casillas (4,6 u). Para ese cruce concreto, usar una losa de 5,2 u de largo, con los apoyos cerca de los extremos y 1,8 u de ancho. Mantener el granito irregular y el musgo de la primera referencia.

## Orden inicial del kit

1. La casa (1): primero `casa_muro_recto` y `casa_tejado_tramo` para ver si casan; si casan, el resto del kit.
2. Leñera (2) y cancela (3): cierran el patio.
3. Castaño (4) y erizos (5): dan la identidad «souto» frente a los robles de los demás bosques.
4. Pontella (6): solo si el arroyo entra en el lugar.
5. Botas y manta (7a, 7b) y berrocal (8): detalle; pueden esperar.
