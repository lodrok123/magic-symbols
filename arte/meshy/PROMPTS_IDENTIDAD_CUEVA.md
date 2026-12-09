# Prompts: identidad de la Cueva de Terra Fina, el pasadizo enterrado (7/12/2026)

Pablo (chat, 7/12): «dame prompt de generación de los assets». Son las piezas nuevas de `docs/IDENTIDAD_CUEVA_TERRAFINA_2026-12-07.md`.
Lo primero que se monta es la sala de muestra, la del cofre de la línea: piezas 1 a 4.

Método de siempre: **una pieza por generación** en *Text to 3D* (o *Image to 3D* con la lámina del PPTX que se cita) y el bloque
[ESTILO TERRA FINA] **al final** de cada prompt. Frente hacia +Z, origen en el centro de la base, casilla = 2,3 u, jugadora ~1 u. Al
bajar: `meshy\entrada\<id>.glb` → `INTEGRAR_PIEZAS.cmd`.

Reglas de `PROMPTS_CUEVA.md` que se mantienen: **sin brillo pintado** (la savia, el agua y las velas las pone el motor), poly count de
cada título y nada de texto. Solo cambia una cosa: aquí sí se piden runas, **talladas en la piedra y del mismo color**, sin pintar.

```
[ESTILO TERRA FINA] Stylized hand-painted game asset, chunky rounded readable shapes, clean silhouette that reads from a high
three-quarter top-down camera. Old weathered light grey granite with soft rounded edges, patches of soft green moss on the
upper faces, dark earth in the cracks. Celtic-Galician feel, ancient and calm, never scary. Matte, no baked shadows, no glow,
no emissive, no painted light, no text. Single object, centered, no ground plane, no water, no background, no outline.
```

---

## 1. Rostro dormido de Giamonios (hito de la sala del cofre) · 15 000-25 000 tris · ~7 u de ancho, ~4,5 u de alto, ~2 u de fondo

Referencia: diap. 15 del PPTX (`Documents\magic-symbols\revision_identidad_cueva_2026-12-07\03_rostro_dormido_cascada_d15.jpg`).

```
A giant sleeping face carved in a natural cave rock wall, seen from the front, only the face and the rock around it,
like a relief emerging from the wall. Old calm man with closed eyes and heavy eyelids, broad nose, long moustache,
lips slightly parted with a small dark open mouth gap where a thin stream of water could come out. The hair and the
top of the head are thick moss that blends into the rock. A beard made of thick twisting tree roots that grows down
from the chin and spreads over the floor to both sides. Flat back so it can be placed against a wall. Ancient, peaceful,
majestic, a titan dreaming inside the mountain.
[ESTILO TERRA FINA]
```
Notas: que la boca quede **abierta** (hueco de ~0,4 u): de ahí sale la cascada. Si las raíces vienen fundidas con la cara, mejor
pedirlas aparte (pieza 5) para ponerles las vetas de savia.

## 2. Arco de sillería del pasadizo · 3 000-6 000 tris · 1 casilla de luz (2,9 u de ancho total, ~3 u de alto, 1 u de fondo)

Referencia: diap. 45 (`01_boca_arco_sillería_d45.jpg`).

```
A round stone archway made of large rough-cut granite ashlar blocks: two jambs of four stacked irregular blocks each
and a semicircular arch of nine wedge-shaped voussoirs with a slightly bigger keystone. Visible joints between the
blocks, some chipped corners, moss on the top of the arch and a few strands of hanging ivy. Free-standing arch only,
no wall around it, no door. Old abandoned underground passage of an ancient people.
[ESTILO TERRA FINA]
```

## 3. Arco enterrado (el pasadizo que se tragó la cueva) · 5 000-8 000 tris · mismo ancho que el 2, ~2,2 u de alto visible

```
The same round granite ashlar archway but half buried: the ground covers the lower part of the jambs, and the
opening of the arch is completely blocked by a mound of dark earth and small stones that spills forward out of the
arch onto the floor. Two thin tree roots come out of the top of the earth plug and run down over it. Moss on the
arch. It must read as an old tunnel entrance swallowed by the cave.
[ESTILO TERRA FINA]
```

## 4. Pila de la cascada · 1 500-3 000 tris · ~1,6 u de ancho, ~0,6 u de alto

```
A low round stone basin carved from a single granite block, wide and shallow, with a thick rim and a small notch
on the front edge where water overflows. Moss around the base, a few small stones next to it. Empty, dry inside.
[ESTILO TERRA FINA]
```
Notas: va vacía; el agua es la aprobada del juego (`RecursosElementales.liquido`).

## 5. Raíz-vena de Giamonios · 3 000-6 000 tris · 3-4 u de largo, ~0,6 u de grueso

Referencia: diap. 14 (`04_raiz_vena_savia_d14.jpg`).

```
A thick old tree root that comes out of a rock wall, bends down and runs along the floor, splitting into two thinner
roots at the end. Twisted bark with deep grooves running along its length. Inside the grooves the wood is a muted dark
red colour, like dried sap, with a few small dull gold flecks. Matte, no glow.
[ESTILO TERRA FINA]
```
Notas: el rojo apagado (`#A3242E` con oro `#D9A55B`, los colores de la savia del 24/11) va solo en los surcos. El juego les pone un
latido de luz encima. Esto depende de la pregunta del tablero «¿la savia de Giamonios brilla en rojo?».

## 6. Tramo de bóveda enterrada (para los pasillos del camino) · 4 000-8 000 tris · 1 casilla de planta (2,3 × 2,3), ~2,6 u de alto

```
A short section of an old underground barrel-vaulted tunnel made of granite ashlar blocks, one block deep, sunk into
the ground so that only the upper half of the vault shows above the floor. Some blocks have fallen out of the vault
and lie on the ground; roots and moss come through the gaps. Open on both ends.
[ESTILO TERRA FINA]
```

## 7. Puerta tapiada de vivienda-cueva · 3 000-5 000 tris · 1 casilla de ancho, ~2,6 u de alto, ~0,6 u de fondo

Referencia: diap. 19 (`07_puerta_vivienda_cueva_d19.jpg`).

```
A rounded doorway cut into natural rock and closed with a neat wall of small warm-grey bricks laid in courses, a
bit of the brickwork collapsed at one corner. A simple carved stone lintel above with three small carved runes.
Moss at the bottom. The rock frame is irregular, the brick infill is regular.
[ESTILO TERRA FINA]
```
Notas: sirve para el ramal del muro hueco (la hoja del grimorio está detrás) y como adorno de puertas tapiadas en el camino.

## 8. Tablillas rúnicas · 300-800 tris cada una · ~0,4 u

```
A small set of three flat rounded stone tablets of different sizes, leaning against each other, each with a few
simple runes carved into the surface. Worn edges, a bit of moss.
[ESTILO TERRA FINA]
```

## 9. Nicho de velas · 1 500-3 000 tris · ~0,9 u de ancho, ~1,2 u de alto

```
A small arched niche carved into a rock wall, with a stone shelf holding a cluster of old melted candle stubs of
different heights, unlit. Wax drips over the shelf edge. Flat back to place against a wall.
[ESTILO TERRA FINA]
```

## 10. Banco de orfebre abandonado · 2 000-4 000 tris · ~1,6 u de ancho

Referencia: diap. 16 (`05_taller_orfebres_d16.jpg`).

```
A heavy stone workbench of an abandoned goldsmith workshop: a thick granite slab on two stone blocks, with a few
small metal bowls, tongs, a little hammer and a couple of tarnished gold rings left on top, all covered in dust.
[ESTILO TERRA FINA]
```

---

**Prioridad:** 1) rostro, 2) arco, 3) arco enterrado, 4) pila (con estas cuatro se monta la sala de muestra), luego 5) raíz-vena, 6) bóveda
enterrada, 7) puerta tapiada; 8-10 son atrezo menor.

**Lo que no se genera** (lo hace el motor): la cascada y el agua de la pila, el latido de la savia, las huellas oníricas de los
gatopedros (calca con brillo) y las motas doradas.
