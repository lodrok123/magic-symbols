# Inventario de los packs «Fantasy Environment» y «Stylescape HD» — 2/12/2026

Generado por `python tools/inventario_packs_ue.py` (se puede repetir). Una fila por pieza en [`docs/fab_ue/inventario_piezas_packs_2026-12-02.tsv`](fab_ue/inventario_piezas_packs_2026-12-02.tsv), con las mismas columnas que el inventario del 26/11 más `triangulos` y `foto`. La categoría, el bioma y el uso son reglas de Claude por nombre y tamaño, revisadas contra las hojas de contacto y, 55 de ellas, dentro de la mazmorra de prueba: Pablo decide.

Tamaños en **u de juego** (escala 0,575 u por metro, la de Pure Nature y Stylescape: Ruins; 1 casilla = 2,3 u; la jugadora mide 1 u). En cada foto, la cápsula roja mide 1 u y el cuadrado blanco es una casilla.

## Resumen

| Pack | Piezas | Prefijo | Aprovechables | `no_usar` | Bosque | Pantano | Cueva | Ruinas | Usadas por el juego | Peso en `arte/` |
|---|---:|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Fantasy Environment (East Gate of Stratholme) | 29 | `fe_` | 27 | 2 | 8 (+9) | 0 (+5) | 0 (+19) | 19 (+1) | 20 | 66 MB |
| Stylescape HD | 224 | `shd_` | 177 | 47 | 105 (+32) | 25 (+34) | 2 (+23) | 13 (+24) | 21 | 320 MB |

En las columnas de bioma: piezas con ese bioma como principal y, entre paréntesis, las que lo tienen de secundario.

### Por uso sugerido

| Pack | muro_arboles | decor_claro | adorno_borde | hierba_corta | flor_pequena | roca | tronco | ruina | atrezo | no_usar |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Fantasy Environment (East Gate of Stratholme) | 1 | 1 | 7 | 1 | 0 | 4 | 0 | 1 | 12 | 2 |
| Stylescape HD | 24 | 22 | 54 | 15 | 12 | 25 | 12 | 13 | 0 | 47 |

`atrezo` = objeto suelto para colocar con la línea `; atrezo` de los mapas (barriles, braseros, armas). El resto de usos son los del inventario del 26/11.

## Lo que más aporta, cruzado con lo que falta en el tablero

- **Pantano, «Piezas del pantano que hoy son postes con rótulo»** (árbol muerto, ciprés calvo, seta luminosa…): árboles secos `shd_dead_tree`, `shd_pine_dead_01`, `shd_pine_dead_02`, `shd_pine_dead_03`, `shd_pine_dead_04`; espadañas `shd_bulrush_01`, `shd_bulrush_02`, `shd_bulrush_03`, `shd_bulrush_04`, `shd_bulrush_05`; nenúfares `shd_waterlily_01`, `shd_waterlily_02`, `shd_waterlily_03`, `shd_waterlily_04`, `shd_waterlily_patch_01`, `shd_waterlily_patch_02`; tocones viejos `shd_stump_old_01`, `shd_stump_old_02`, `shd_stump_old_03`; seta `fe_mushroom_01a` (en el juego no brilla). Siguen sin pieza: pasarelas, ciprés calvo, raíces en arco, flor carnívora y farolillo.
- **Ruinas, «pulido visual pendiente»** (braseros del bosque en vez de antorchas): `fe_bigtorch_01b`, `fe_torch_01a` y el farol `fe_streetlight_01a`. Son de piedra gris, como el pack de ruinas.
- **Ruinas 01 (Gondemunde), «assets que faltan»**: el portón. `fe_tower_01a` es un frente de muralla con portón de rastrillo y torre redonda, pero es una sola malla de 12 × 9 u (cinco casillas de ancho) y gris oscuro, no adamantio negro: vale de silueta o de telón, no de puerta de puzle. Para el suelo exterior, el camino empedrado `shd_cobblestone_base_floor`, `shd_cobblestone_base_floor_broken_01`, `shd_cobblestone_base_floor_broken_02`, `shd_cobblestone_base_floor_broken_03`, `shd_cobblestone_base_floor_broken_04`, `shd_cobblestone_floor_01`, `shd_cobblestone_floor_02`, `shd_cobblestone_floor_03`, `shd_cobblestone_floor_broken_nottileable`; para lindes, el muro de piedra seca `shd_stone_fence_01`, `shd_stone_fence_02`, `shd_stone_fence_03`, `shd_stone_fence_04`.
- **Cueva, «Fuentes de luz»**: los mismos braseros. Huesos: `shd_animalskull_01` y `shd_animalskull_02`.
- **Bosque**: robles `shd_oak_00`, `shd_oak_01`, `shd_oak_02`, `shd_oak_03`, `shd_oak_04` y arces `shd_maple_01`, `shd_maple_02`, `shd_maple_03`, `shd_maple_04` con plantones (masa con edades distintas); pinos `shd_pine_01`, `shd_pine_02`, `shd_pine_03`, `shd_pine_04` para un pinar; peñascos de dos casillas `shd_cliff_01`, `shd_cliff_02`, `shd_cliff_03`; flores, tréboles y hojarasca de suelo. Rocas de granito `shd_granite_rocks_01`, `shd_granite_rocks_02`, `shd_granite_rocks_03`, `shd_granite_rocks_04` (pardas en el juego, no grises).
- **Árbol único**: `fe_herotree` (9 u, raíces al aire, hoja roja) es una pieza de lugar, no de masa: candidato a hito de un claro.

## Fantasy Environment (East Gate of Stratholme) (29 piezas `fe_*`)

Proyecto de Unreal 4.27 (`EastGateOfStratholme.uproject`), abierto con Unreal 5.8 sin convertir nada. Escena estilizada de fantasía: una puerta de muralla con su atrezo. La carpeta `Content/Demo` es el «Starter Content» de Epic (sillas, formas, paredes de prueba) y **no se ha traído**.

| Categoría | Piezas | Tamaño típico (ancho × alto, mediana; rango de alto) | Visible desde la cámara | Encaja en | Uso |
|---|---:|---|---|---|---|
| arma | 4 | 0.3 × 0.6 u (alto 0.4–0.9) | si 2/poco 2 | ruinas (4); sec.: cueva | atrezo (4) |
| roca | 4 | 0.2 × 0.1 u (alto 0.1–0.3) | poco 2/no 2 | bosque (4); sec.: cueva | roca (4) |
| cofre | 3 | 0.6 × 0.5 u (alto 0.3–0.5) | poco 3 | ruinas (3); sec.: bosque, cueva | atrezo (3) |
| luz | 3 | 1.0 × 1.0 u (alto 0.5–1.5) | si 2/poco 1 | ruinas (3); sec.: bosque, cueva | atrezo (3) |
| tabla | 3 | 0.9 × 0.0 u (alto 0.0–0.0) | si 3 | ruinas (3); sec.: bosque, pantano | adorno_borde (3) |
| tesoro | 3 | 0.1 × 0.0 u (alto 0.0–0.1) | poco 1/no 2 | ruinas (3); sec.: cueva | adorno_borde (3) |
| barril | 2 | 0.3 × 0.4 u (alto 0.4–0.5) | poco 2 | ruinas (2); sec.: bosque, cueva | atrezo (2) |
| arbol | 1 | 5.3 × 9.1 u (alto 9.1–9.1) | si 1 | bosque (1); sec.: pantano, ruinas | decor_claro (1) |
| arquitectura | 1 | 12.0 × 5.0 u (alto 5.0–5.0) | si 1 | ruinas (1) | ruina (1) |
| conifera | 1 | 1.9 × 6.1 u (alto 6.1–6.1) | si 1 | bosque (1) | muro_arboles (1) |
| escaparate | 1 | 0.6 × 0.0 u (alto 0.0–0.0) | poco 1 | ninguno (1) | no_usar (1) |
| fondo | 1 | 104.3 × 51.4 u (alto 51.4–51.4) | si 1 | ninguno (1) | no_usar (1) |
| hierba | 1 | 0.2 × 0.2 u (alto 0.2–0.2) | no 1 | bosque (1) | hierba_corta (1) |
| seta | 1 | 0.3 × 0.4 u (alto 0.4–0.4) | poco 1 | bosque (1); sec.: cueva, pantano | adorno_borde (1) |

| Pieza | Tamaño (ancho × alto × fondo) | Triángulos | Bioma | Uso | Nota |
|---|---|---:|---|---|---|
| `fe_barrel01` | 0.40 × 0.47 × 0.40 u | 900 | ruinas (+cueva, bosque) | atrezo | barril |
| `fe_barrel02` | 0.25 × 0.36 × 0.24 u | 540 | ruinas (+cueva, bosque) | atrezo | cubo de madera |
| `fe_bigtorch_01b` | 1.07 × 0.97 × 1.08 u | 1392 | ruinas (+cueva) | atrezo | brasero de piedra sobre pedestal (1 u): candidato a sustituir los braseros del bosque en las ruinas |
| `fe_chest01` | 0.55 × 0.34 × 0.38 u | 1012 | ruinas (+cueva, bosque) | atrezo | cofre cerrado; el juego ya tiene sus cofres |
| `fe_chest02` | 0.55 × 0.49 × 0.44 u | 1318 | ruinas (+cueva, bosque) | atrezo | cofre abierto vacío |
| `fe_chest03` | 0.55 × 0.49 × 0.44 u | 26590 | ruinas (+cueva, bosque) | atrezo | cofre abierto con monedas: 26.590 triángulos (20 veces los otros) |
| `fe_coin01` | 0.07 × 0.01 × 0.07 u | 108 | ruinas (+cueva) | adorno_borde | moneda suelta de 0,07 u: no se ve desde la cámara; a tamaño nativo no se ve desde la cámara: solo en grupo o reescalada |
| `fe_coin02` | 0.14 × 0.03 × 0.14 u | 540 | ruinas (+cueva) | adorno_borde | montoncito de monedas; a tamaño nativo no se ve desde la cámara: solo en grupo o reescalada |
| `fe_coin03` | 0.26 × 0.10 × 0.26 u | 4212 | ruinas (+cueva) | adorno_borde | montón de monedas |
| `fe_firtree_01a` | 1.85 × 6.12 × 1.91 u | 3022 | bosque | muro_arboles | abeto estilizado de 6 u, ramas rojizas |
| `fe_grass_01a` | 0.21 × 0.21 × 0.17 u | 156 | bosque | hierba_corta | mata de hierba seca de 0,2 u; a tamaño nativo no se ve desde la cámara: solo en grupo o reescalada |
| `fe_herotree` | 5.27 × 9.06 × 4.81 u | 71697 | bosque (+ruinas, pantano) | decor_claro | árbol retorcido de 9 u con raíces al aire y hoja roja: pieza única de lugar, no de masa. 71.697 triángulos |
| `fe_mountain_01a` | 104.28 × 51.36 × 33.18 u | 1946 | ninguno | no_usar | montaña de fondo de 104 u |
| `fe_mushroom_01a` | 0.30 × 0.35 × 0.30 u | 2294 | bosque (+cueva, pantano) | adorno_borde | seta de 0,35 u; el pack le da brillo, pero en el juego (PruebaMazmorraPacks) sale parda y sin brillar |
| `fe_planebasic` | 0.57 × 0.00 × 0.57 u | 32 | ninguno | no_usar | plano de 1 m del nivel de muestra |
| `fe_rock_01` | 0.38 × 0.30 × 0.38 u | 1438 | bosque (+cueva) | roca | piedra parda de 0,4 u (el tinte naranja es del pack) |
| `fe_rock_02` | 0.12 × 0.09 × 0.13 u | 758 | bosque (+cueva) | roca | guijarro de 0,1 u; a tamaño nativo no se ve desde la cámara: solo en grupo o reescalada |
| `fe_rock_03` | 0.28 × 0.18 × 0.32 u | 1604 | bosque (+cueva) | roca | piedra de 0,3 u |
| `fe_rock_04` | 0.13 × 0.05 × 0.14 u | 726 | bosque (+cueva) | roca | guijarro de 0,1 u; a tamaño nativo no se ve desde la cámara: solo en grupo o reescalada |
| `fe_shield01` | 0.35 × 0.35 × 0.04 u | 748 | ruinas (+cueva) | atrezo | escudo redondo |
| `fe_shield02` | 0.29 × 0.38 × 0.05 u | 486 | ruinas (+cueva) | atrezo | escudo de lágrima |
| `fe_streetlight_01a` | 1.02 × 1.55 × 0.23 u | 1650 | ruinas (+bosque) | atrezo | farol de brazo (1,5 u) con textura de emisión |
| `fe_sword01` | 0.23 × 0.73 × 0.07 u | 1168 | ruinas (+cueva) | atrezo | espada ancha |
| `fe_sword02` | 0.11 × 0.85 × 0.06 u | 1588 | ruinas (+cueva) | atrezo | espada fina |
| `fe_torch_01a` | 0.35 × 0.51 × 0.31 u | 1092 | ruinas (+cueva) | atrezo | brasero de pared o de poste, sin el pedestal |
| `fe_tower_01a` | 12.01 × 5.00 × 8.90 u | 4206 | ruinas | ruina | frente de muralla con portón de rastrillo y torre redonda, 12 × 9 u de planta y 5 u de alto: es UNA malla, no un kit |
| `fe_woodenplanks01` | 0.91 × 0.02 × 0.14 u | 116 | ruinas (+pantano, bosque) | adorno_borde | tabla suelta de 0,9 u |
| `fe_woodenplanks02` | 0.94 × 0.02 × 0.15 u | 96 | ruinas (+pantano, bosque) | adorno_borde | tabla suelta |
| `fe_woodenplanks03` | 0.91 × 0.02 × 0.15 u | 116 | ruinas (+pantano, bosque) | adorno_borde | tabla suelta |

`no_usar` (2):

- montaña de fondo de 104 u (1): `fe_mountain_01a`
- plano de 1 m del nivel de muestra (1): `fe_planebasic`

Las más pesadas: `fe_herotree` 71697 triángulos, `fe_chest03` 26590 triángulos.

### Fotos

- [`meshes__enormes.png`](capturas/packs_2026-12-02/fantasy_env/meshes__enormes.png) — 1 piezas
- [`meshes__grandes.png`](capturas/packs_2026-12-02/fantasy_env/meshes__grandes.png) — 3 piezas
- [`meshes__medianas.png`](capturas/packs_2026-12-02/fantasy_env/meshes__medianas.png) — 1 piezas
- [`meshes__pequenas.png`](capturas/packs_2026-12-02/fantasy_env/meshes__pequenas.png) — 24 piezas

### Qué había en Unreal y qué no se ha traído

- Traído: 29 mallas estáticas, 17 recetas de material, 56 texturas (a 1K). Errores de exportación: 0.
- Sin traer: el nivel `Scene` montado (20 MB) y `AssetsOverview`, la secuencia de cámara, las 4 capas de terreno con sus texturas de suelo, 2 tablas de color (LUT) y todo `Content/Demo` (Starter Content de Epic: 18 formas, 11 paredes, 19 muebles, 24 sonidos, 16 partículas).

## Stylescape HD (224 piezas `shd_*`)

Proyecto de Unreal 5.6 (`StylescapeHD_56.uproject`) con el complemento Nwiro, que no está instalado: se le quitó del `.uproject` de la copia de trabajo para poder abrirlo (el original queda como `.uproject.original`). Naturaleza estilizada en seis conjuntos (Forest, Grassland, Alpine, Alpine_Snow, Desert, Tropical) y varios (camino, muro, globo).

| Categoría | Piezas | Tamaño típico (ancho × alto, mediana; rango de alto) | Visible desde la cámara | Encaja en | Uso |
|---|---:|---|---|---|---|
| roca | 28 | 0.5 × 0.3 u (alto 0.1–0.9) | si 12/poco 14/no 2 | bosque (18), ninguno (10); sec.: cueva, ruinas | roca (22), no_usar (6) |
| hojarasca | 26 | 0.6 × 0.1 u (alto 0.0–0.1) | si 10/poco 10/no 6 | bosque (12), ninguno (12), pantano (2); sec.: bosque, pantano | adorno_borde (23), no_usar (3) |
| hierba | 19 | 0.5 × 0.3 u (alto 0.1–0.6) | si 6/poco 13 | bosque (15), ninguno (4) | hierba_corta (15), decor_claro (2), no_usar (2) |
| planta_baja | 17 | 0.3 × 0.3 u (alto 0.2–1.1) | si 4/poco 13 | bosque (7), pantano (6), ninguno (4); sec.: pantano | adorno_borde (14), decor_claro (3) |
| arbusto | 13 | 0.8 × 0.7 u (alto 0.3–1.5) | si 10/poco 3 | bosque (8), ninguno (5) | decor_claro (6), adorno_borde (5), no_usar (2) |
| flor | 12 | 0.4 × 0.4 u (alto 0.3–0.6) | poco 12 | bosque (12) | flor_pequena (12) |
| acantilado | 11 | 9.8 × 3.0 u (alto 1.6–6.8) | si 11 | ninguno (8), bosque (3); sec.: cueva | no_usar (8), roca (3) |
| arbol | 11 | 2.1 × 3.4 u (alto 1.3–5.6) | si 11 | bosque (9), ninguno (2) | muro_arboles (11) |
| arbol_muerto | 9 | 2.2 × 4.5 u (alto 1.2–6.0) | si 9 | pantano (5), ninguno (4); sec.: bosque | muro_arboles (5), no_usar (4) |
| camino_empedrado | 9 | 1.3 × 0.2 u (alto 0.1–0.2) | si 8/poco 1 | ruinas (9); sec.: bosque | ruina (9) |
| conifera | 8 | 1.9 × 3.7 u (alto 1.3–6.4) | si 8 | bosque (4), ninguno (4) | muro_arboles (4), no_usar (4) |
| tronco_caido | 8 | 1.7 × 0.3 u (alto 0.2–0.8) | si 8 | bosque (5), ninguno (2), pantano (1); sec.: bosque, pantano | tronco (6), no_usar (2) |
| globo | 6 | 8.4 × 8.4 u (alto 2.3–8.4) | si 6 | ninguno (6) | no_usar (6) |
| nenufar | 6 | 0.2 × 0.3 u (alto 0.2–0.4) | si 2/poco 1/no 3 | pantano (6); sec.: bosque | adorno_borde (6) |
| tocon | 6 | 0.4 × 0.6 u (alto 0.4–1.0) | si 4/poco 2 | bosque (6); sec.: pantano | tronco (6) |
| escaparate | 5 | 5.8 × 0.4 u (alto 0.0–47.1) | si 5 | ninguno (5) | no_usar (5) |
| espadana | 5 | 0.7 × 1.0 u (alto 0.9–1.0) | si 5 | pantano (5); sec.: bosque | decor_claro (5) |
| fondo | 5 | 437.5 × 31.7 u (alto 11.6–65.0) | si 5 | ninguno (5) | no_usar (5) |
| adoquin_suelto | 4 | 0.1 × 0.0 u (alto 0.0–0.1) | no 4 | ruinas (4); sec.: bosque | adorno_borde (4) |
| cactus | 4 | 0.7 × 2.1 u (alto 1.3–3.0) | si 4 | ninguno (4) | decor_claro (4) |
| muro_piedra | 4 | 0.8 × 0.7 u (alto 0.6–1.0) | si 4 | bosque (4); sec.: ruinas | ruina (4) |
| palmera | 4 | 2.0 × 3.9 u (alto 2.5–5.2) | si 4 | ninguno (4) | muro_arboles (4) |
| helecho | 2 | 1.3 × 0.4 u (alto 0.4–0.4) | si 2 | bosque (2); sec.: cueva, pantano | decor_claro (2) |
| hueso | 2 | 0.5 × 0.3 u (alto 0.1–0.4) | si 1/poco 1 | cueva (2); sec.: pantano, ruinas | adorno_borde (2) |

| Conjunto del pack | Piezas | Aprovechables | Bioma principal | Qué trae |
|---|---:|---:|---|---|
| Foliage/Alpine | 22 | 22 | bosque (18), pantano (4) | hierba 4, hojarasca 4, conifera 4, arbol_muerto 4, tronco_caido 2, helecho 2, arbusto 2 |
| Foliage/Alpine_Snow | 22 | 0 | ninguno (22) | roca 5, arbol_muerto 4, conifera 4, hojarasca 3, tronco_caido 2, hierba 2, arbusto 2 |
| Foliage/Desert | 26 | 18 | ninguno (23), cueva (2), pantano (1) | acantilado 8, cactus 4, roca 4, arbusto 3, hueso 2, hierba 2, planta_baja 2, arbol_muerto 1 |
| Foliage/Forest | 37 | 36 | bosque (36), ninguno (1) | roca 9, hojarasca 8, planta_baja 7, hierba 4, arbol 4, tronco_caido 3, arbusto 2 |
| Foliage/Grassland | 53 | 53 | bosque (42), pantano (11) | flor 12, hierba 7, tocon 6, nenufar 6, espadana 5, arbol 5, roca 5, arbusto 4, acantilado 3 |
| Foliage/Tropical | 31 | 31 | ninguno (17), pantano (9), bosque (5) | hojarasca 11, planta_baja 8, roca 5, palmera 4, arbol 2, tronco_caido 1 |
| Misc/Background | 5 | 0 | ninguno (5) | fondo 5 |
| Misc/Demo/Platform | 1 | 0 | ninguno (1) | escaparate 1 |
| Misc/HotAirBalloon | 6 | 0 | ninguno (6) | globo 6 |
| Misc/JumpPad | 1 | 0 | ninguno (1) | escaparate 1 |
| Misc/LogoUI/Mesh | 1 | 0 | ninguno (1) | escaparate 1 |
| Misc/Paths | 13 | 13 | ruinas (13) | camino_empedrado 9, adoquin_suelto 4 |
| Misc/Sky | 1 | 0 | ninguno (1) | escaparate 1 |
| Misc/StoneFence | 4 | 4 | bosque (4) | muro_piedra 4 |
| Water | 1 | 0 | ninguno (1) | escaparate 1 |

`no_usar` (47):

- variante nevada: no hay bioma de nieve (23): `shd_branches_snow_01`, `shd_branches_snow_02`, `shd_branches_snow_03`, `shd_fallen_pine_snow_01`, `shd_fallen_pine_snow_02`, `shd_forestrock_scatter_snow_01`, `shd_forestrock_snow_01`, `shd_forestrock_snow_02`, `shd_forestrock_snow_03`, `shd_forestrock_snow_04`, `shd_forestrock_snow_05`, `shd_mossy_grass_snow_01`, `shd_mossy_grass_snow_02`, `shd_pine_dead_snow_01`, `shd_pine_dead_snow_02`, `shd_pine_dead_snow_03`, `shd_pine_dead_snow_04`, `shd_pine_shrub_snow_01`, `shd_pine_shrub_snow_02`, `shd_pine_snow_01`, `shd_pine_snow_02`, `shd_pine_snow_03`, `shd_pine_snow_04`
- arenisca roja de cañón (4-15 u) (8): `shd_canyon_arch`, `shd_canyon_butte_01`, `shd_canyon_butte_02`, `shd_canyon_butte_mound`, `shd_canyon_cliff_01`, `shd_canyon_cliff_02`, `shd_canyon_mesa`, `shd_canyon_mesa_mound`
- globo aerostático: no encaja en el mundo (6): `shd_airballoon_01`, `shd_airballoon_02`, `shd_airballoon_03`, `shd_airballoon_04`, `shd_airballoon_05`, `shd_airballoon_basket`
- telón lejano de islas (150-500 u) (5): `shd_island_bg_01`, `shd_island_bg_02`, `shd_island_bg_03`, `shd_island_bg_04`, `shd_island_bg_05`
- pieza del nivel de demostración del pack (plataforma, logo, cielo, plano de agua) (5): `shd_jumppad`, `shd_platform_showcase`, `shd_sshd_logo`, `shd_sshd_skysphere`, `shd_waterplane`

Las más pesadas: `shd_pine_snow_03` 7438 triángulos, `shd_pine_snow_04` 6596 triángulos, `shd_cobblestone_floor_03` 6529 triángulos, `shd_oak_04` 6310 triángulos.

### Fotos

- [`foliage_alpine__grandes.png`](capturas/packs_2026-12-02/stylescape_hd/foliage_alpine__grandes.png) — 3 piezas
- [`foliage_alpine__medianas.png`](capturas/packs_2026-12-02/stylescape_hd/foliage_alpine__medianas.png) — 9 piezas
- [`foliage_alpine__pequenas.png`](capturas/packs_2026-12-02/stylescape_hd/foliage_alpine__pequenas.png) — 10 piezas
- [`foliage_alpine_snow__grandes.png`](capturas/packs_2026-12-02/stylescape_hd/foliage_alpine_snow__grandes.png) — 3 piezas
- [`foliage_alpine_snow__medianas.png`](capturas/packs_2026-12-02/stylescape_hd/foliage_alpine_snow__medianas.png) — 8 piezas
- [`foliage_alpine_snow__pequenas.png`](capturas/packs_2026-12-02/stylescape_hd/foliage_alpine_snow__pequenas.png) — 11 piezas
- [`foliage_desert__grandes.png`](capturas/packs_2026-12-02/stylescape_hd/foliage_desert__grandes.png) — 6 piezas
- [`foliage_desert__medianas.png`](capturas/packs_2026-12-02/stylescape_hd/foliage_desert__medianas.png) — 7 piezas
- [`foliage_desert__pequenas.png`](capturas/packs_2026-12-02/stylescape_hd/foliage_desert__pequenas.png) — 13 piezas
- [`foliage_forest__grandes.png`](capturas/packs_2026-12-02/stylescape_hd/foliage_forest__grandes.png) — 1 piezas
- [`foliage_forest__medianas.png`](capturas/packs_2026-12-02/stylescape_hd/foliage_forest__medianas.png) — 7 piezas
- [`foliage_forest__pequenas_1.png`](capturas/packs_2026-12-02/stylescape_hd/foliage_forest__pequenas_1.png) — 24 piezas
- [`foliage_forest__pequenas_2.png`](capturas/packs_2026-12-02/stylescape_hd/foliage_forest__pequenas_2.png) — 5 piezas
- [`foliage_grassland__grandes.png`](capturas/packs_2026-12-02/stylescape_hd/foliage_grassland__grandes.png) — 2 piezas
- [`foliage_grassland__medianas.png`](capturas/packs_2026-12-02/stylescape_hd/foliage_grassland__medianas.png) — 7 piezas
- [`foliage_grassland__pequenas_1.png`](capturas/packs_2026-12-02/stylescape_hd/foliage_grassland__pequenas_1.png) — 24 piezas
- [`foliage_grassland__pequenas_2.png`](capturas/packs_2026-12-02/stylescape_hd/foliage_grassland__pequenas_2.png) — 20 piezas
- [`foliage_tropical__grandes.png`](capturas/packs_2026-12-02/stylescape_hd/foliage_tropical__grandes.png) — 1 piezas
- [`foliage_tropical__medianas.png`](capturas/packs_2026-12-02/stylescape_hd/foliage_tropical__medianas.png) — 8 piezas
- [`foliage_tropical__pequenas.png`](capturas/packs_2026-12-02/stylescape_hd/foliage_tropical__pequenas.png) — 22 piezas
- [`misc_background__enormes.png`](capturas/packs_2026-12-02/stylescape_hd/misc_background__enormes.png) — 5 piezas
- [`misc_demo_platform__grandes.png`](capturas/packs_2026-12-02/stylescape_hd/misc_demo_platform__grandes.png) — 1 piezas
- [`misc_hotairballoon__grandes.png`](capturas/packs_2026-12-02/stylescape_hd/misc_hotairballoon__grandes.png) — 5 piezas
- [`misc_hotairballoon__medianas.png`](capturas/packs_2026-12-02/stylescape_hd/misc_hotairballoon__medianas.png) — 1 piezas
- [`misc_jumppad__pequenas.png`](capturas/packs_2026-12-02/stylescape_hd/misc_jumppad__pequenas.png) — 1 piezas
- [`misc_logoui_mesh__medianas.png`](capturas/packs_2026-12-02/stylescape_hd/misc_logoui_mesh__medianas.png) — 1 piezas
- [`misc_paths__medianas.png`](capturas/packs_2026-12-02/stylescape_hd/misc_paths__medianas.png) — 5 piezas
- [`misc_paths__pequenas.png`](capturas/packs_2026-12-02/stylescape_hd/misc_paths__pequenas.png) — 8 piezas
- [`misc_sky__enormes.png`](capturas/packs_2026-12-02/stylescape_hd/misc_sky__enormes.png) — 1 piezas
- [`misc_stonefence__pequenas.png`](capturas/packs_2026-12-02/stylescape_hd/misc_stonefence__pequenas.png) — 4 piezas
- [`water__grandes.png`](capturas/packs_2026-12-02/stylescape_hd/water__grandes.png) — 1 piezas

### Qué había en Unreal y qué no se ha traído

- Traído: 224 mallas estáticas, 117 recetas de material, 280 texturas (a 1K). Errores de exportación: 73 (72 son las texturas de los «impostores», los carteles con que Unreal pinta los árboles de lejos, que no se usan; el resto: T_SSHD_Sky_HDRI).
- **Sin traer, con posible interés**: sonido (71 ondas y 17 «cues»: 73 de pasos por superficie, 12 de naturaleza y 2 de música); 35 texturas de terreno (hierba, tierra, roca, arena, nieve) con sus 12 capas; el material de agua.
- Sin traer, sin interés: 133 ajustes de follaje y 19 sembradores procedurales (reglas de Unreal, no mallas), 12 partículas, el globo con esqueleto (3 mallas con huesos y 10 animaciones), los 3 niveles de muestra, la interfaz del logo.

## Límites de esta integración

- **Materiales simples.** Cada material es un `StandardMaterial3D` con color, relieve, oclusión, emisión, tinte y recorte (lo arma `tools/preparar_pack_ue.py` en `recetas.json`). No lleva el grafo del maestro de Unreal: sin viento, sin la translucidez de las hojas, sin el musgo que el pack pinta por vértices en rocas y acantilados (Fantasy) ni la capa de musgo y tierra de las rocas (Stylescape HD). Se eligió así porque es el material que el juego sabe convertir al suyo (quemarse, mojarse, helarse). Portar los maestros, como se hizo con `M_RuinsMaster`, es trabajo aparte.
- **Sin colisión y sin tabla.** Ninguna pieza está en `tabla_decorado_bioma.gd` ni en una plantilla del generador. La línea `; atrezo <id> x y` de los mapas ya busca en las dos carpetas nuevas (`RUTAS_ATREZO` de `prueba_test2.gd`), pero probada el 3/12 en `escenas/PruebaMazmorraPacks.tscn` con 55 piezas (fotos en `capturas/packs_2026-12-02/mazmorra/`).
- **Visto en el juego solo en la mazmorra de prueba** (3/12): las piezas de menos de 0,5 u (monedas, trébol, hojarasca, adoquines) no se distinguen sobre las losas; barriles y cofres piden escala 1,5; el brasero `fe_bigtorch_01b`, entre 1,5 y 2 para igualar al del juego; la antorcha de pared `fe_torch_01a`, 2,5. Bosque, cueva y pantano, sin ver. Las fotos de las hojas de contacto son sobre suelo gris con luz neutra.
- **Texturas a 1K** (el pack las trae a 2K y 4K). Si alguna malla es Nanite en Unreal, lo exportado sería su malla de respaldo, más pobre (no comprobado).
- **Licencia sin confirmar.** No sé de dónde salió «Fantasy Environment» ni con qué licencia; su proyecto se llama «East Gate of Stratholme», que es un lugar de Warcraft (Blizzard): conviene mirarlo antes de que algo suyo salga en una build pública. Los dos packs quedan fuera de git, como los demás.

## Cómo se regenera

Los pasos están en `arte/fantasy_env/LEEME.md` y `arte/stylescape_hd/LEEME.md`: `tools/ue_exportar_pack.py` (Unreal, sin abrir el editor), `tools/preparar_pack_ue.py`, importar en Godot, `herramientas/generar_piezas_pack_ue.gd`, `herramientas/captura_muestrario_pack_ue.gd` y este inventario.

