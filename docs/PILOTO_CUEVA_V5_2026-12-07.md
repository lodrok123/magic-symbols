# Piloto de arte de la cueva V5 (7/12/2026)

> **HISTÓRICO (27/12/2026).** Documento de su fecha: describe el proyecto como era entonces y puede contradecir lo de hoy. Lo que vale está en `docs/DECISIONES_VIGENTES.md` y en el código. Se conserva porque queda algo suyo sin cerrar o sin recoger en otro sitio.

Pablo (chat, 7/12), tras la V4: «prueba lo siguiente», con seis mejoras por orden de prioridad (recorrido en el suelo, masas mayores, un hito por sala, musgo y raíces, oclusiones y apoyos, lógica del atrezo de la mina).

- Escena: `laboratorios/piloto_cueva/PilotoCuevaV5.tscn` (guion `piloto_cueva_v5.gd`, hereda de la V4). Mismo mapa (`CuevaTerrafinaLuzV3`).
- Lanzador: `tools\probar_piloto_cueva_v5.cmd`. **Ctrl+F2 alterna V5 y V3**; la V4 sigue en `tools\probar_piloto_cueva_v4.cmd`.
- Galería V4 / V5 con cortinilla: `Documents\magic-symbols\revision_piloto_cueva_v5_2026-12-07\index.html` (`herramientas/galeria_piloto_cueva_v5.py`).
- Capturas: `docs/capturas/piloto_cueva_v5_2026-12-07/` (`herramientas/captura_piloto_cueva_v5.gd -- escena=v5 medir`, y luego `escena=v4`). Son 14 vistas fijas y 5 delante de los hitos.

## Qué cambia respecto a la V4

| # | Mejora | Cómo |
|---|---|---|
| 1 | **Suelo que describe el recorrido** (galería y mina) | Para cada sala se busca el camino más cómodo desde cada acceso (cada tramo de frontera con otra sala) hasta el hito, lejos de las paredes y de las piezas, y se suaviza. Ese camino se pinta en una máscara que lee el sombreador del suelo (`mascara_paso`, `recorrido`): una banda de unos 3 u, más clara y lisa, con depósitos de tierra y grava a los lados y a tramos. Donde llega a una sala sin recorrido, la banda se estrecha hasta desaparecer. Junto a los lados se ponen piedras sueltas. El paso queda limpio de decorado y de musgo. El tono del suelo no cambia (MS-298): `zona_paso` baja de 0,7 a 0,3, porque ahora el paso lo marca el recorrido. |
| 2 | **Masas en la galería** | Las viñetas sueltas de la galería se quitan y en su lugar van «lenguas» que nacen de la pared. Hay una desde la pared hacia cada afloramiento (y otra más corta desde el afloramiento), más hasta 7 por sala hacia dentro. Cada lengua lleva una alfombra de musgo, rocas grandes al arrancar y menudas al final, raíces a lo largo, matas y alguna seta, con huecos, y se corta donde cruza el paso. |
| 3 | **Un hito por sala** | Cada hito va contra una pared del norte (mira a la cámara), con sitio delante, cerca del centro de la sala, y lleva su propia luz sin sombra. **Galería** (oeste y este): raíz gruesa que sube por la pared, un abanico de 7 raíces planas por el suelo, plantas luminosas, flores y musgo, con luz verdosa. **Mina**: boca de galería (`lost_minearch`) justo donde acaba la vía del mapa, con escombro, explosor, dinamita, farol sobre una caja, y pico y pala tumbados apuntando al frente; luz cálida. **Santuario**: tótem con dos piedras talladas, peldaño con velas y flores; luz cálida. **Este**: formación de cristales grandes sobre una roca, con cristales menores y musgo; luz azul. |
| 4 | **Musgo y raíces** | El musgo usa una malla propia: una mancha plana de borde lobulado (antes, una cúpula). Al solaparse, las manchas forman alfombras continuas, con cojines sueltos alrededor. El 45 % de las rocas lleva musgo encima. Las raíces pequeñas van pegadas a la pared y saliendo de ella, enterradas un 35 % de su alto (un 50 % en lo abierto). |
| 5 | **Oclusiones y apoyos** | Para excluir una pieza se mira toda su planta (8 puntos alrededor), no solo la casilla del punto: agua, puzles, piezas del nivel, atrezo del mapa (por su posición real), hitos y paso. Así se apartaron unas 550 piezas. El círculo de transparencia baja de 1,9 a 1,45 u y su opacidad mínima sube de 0,12 a 0,4, así que la trama se nota menos. La vista del santuario ya no pone a la jugadora detrás del cofre. |
| 6 | **Mina con lógica** | El frente se pone al final de la vía del mapa, que ya va recta hasta él. Si no hubiera vía, se tenderían raíles seguidos por el recorrido. Hay un almacén en un rincón: tres cajas contra la pared, una encima, barriles delante y caja de herramientas. Se quitan los aperos sueltos y los raíles rotos de la V4. |

Todo se afina en las constantes del principio de `piloto_cueva_v5.gd`.

## Coste (GPU, 1600 × 900, mismas vistas; las dos escenas en pasadas seguidas, con otros Godot abiertos)

| Vista | V4 | V5 |
|---|---|---|
| Galería | 16,5 ms | 16,7 ms |
| Charca | 11,4 ms | 11,8 ms |
| Mina | 16,6 ms | 16,8 ms |
| Panorámica de la charca | 11,7 ms | 11,8 ms |

La V5 cuesta lo mismo que la V4 (entre 0,1 y 0,4 ms más). Hay 5 luces nuevas, sin sombra, y menos piezas sueltas.

## Trampas (nuevas)

- La raíz grande de Pure Nature (`pn_fantasyforest_bigroots_*`) está casi entera bajo su origen: puesta en el suelo, no se ve. El hito de la galería se hace con piezas de Lost Cave.
- `lost_root_c` es un arco de 1,7 u de alto: de pie, en el suelo, parece un palo. En lo abierto, solo raíces planas (`lost_root_d`).
- En la lista de atrezo del mapa, el nodo guardado no siempre es la pieza que se dibuja: esconder ese nodo no esconde la vagoneta (probado y retirado).
- El sombreador del suelo tiene tres parámetros nuevos (`mascara_paso`, `recorrido`, `color_deposito`). Con `recorrido` = 0, que es su valor por defecto, no cambia nada en las demás escenas.

## Segunda tanda (revisión de Pablo, 7/12)

La galería es ahora **V5 primera / V5 segunda**, con el acercamiento y la comparación de recorridos arriba (la primera V5 se lee del commit 3b325573).

| # | Lo que vio Pablo | Qué se ha hecho |
|---|---|---|
| 1 | **Oclusión**: en el hito oeste la jugadora queda tras roca punteada y pierde color | El círculo ya no está siempre abierto: cada 0,05 s se lanzan tres rayos de la cámara a los pies, el pecho y la cabeza (`OCLUSION_PUNTOS`). Si alguno choca con algo con cuerpo antes de llegar, el círculo crece hasta 1,45 u; si no, se cierra (a 7 u/s, sin saltos). La opacidad mínima vuelve a 0. Acercamiento probado en 3 casillas × 3 giros (−35°, 0°, +35°): solo se abre en la posición que de verdad queda detrás de la roca. |
| 2 | **Raíces**: los dos hitos repiten un abanico y se ven cortes rectos en las puntas | Cada hito tiene su silueta: oeste «barrido» (un tronco y tres raíces de largos muy distintos hacia un lado, la larga casi pegada a la pared); este «nudo» (dos troncos que se cruzan sobre un montón de piedras y cuatro raíces cortas pegadas a la pared). Las raíces se inclinan 8–12° para que la punta se meta en el suelo, y llevan roca en la punta (70 %) y en la unión (50 %), con musgo. |
| 3 | **Musgo**: en la charca parece una alfombra recortada | Máscara de humedad nueva (`mascara_veg` del suelo, que ya existía): alrededor de cada pieza de musgo del suelo (12 304, también las del piloto) la tierra se oscurece y verdea, y el borde de la mancha se funde (`VEG_BORDE` 0,6 u, `VEG_FUERZA` 0,9). El borde de la malla de musgo es menos oscuro y más plano. Trampa: la máscara es L8 y guarda luminancia; hay que escribir gris, no solo rojo. |
| 4 | **Recorrido** poco legible; los depósitos destacan más que el centro | El sombreador separa `recorrido_claro`, `recorrido_liso` y `recorrido_deposito`. Hay dos intensidades: «suave» (la de la primera V5) y «marcada» (centro más claro y liso, depósitos más bajos), que es la que va por defecto (`RUTA_INICIAL`; `poner_ruta()`). Ramales nuevos hasta los mecanismos reales del nivel (19) y desde el almacén y el apartadero de la mina. La diferencia entre las dos es pequeña: conservar el tono aprobado no deja ir mucho más lejos. |
| 5 | **Mina**: vagonetas fuera de la vía, una donde sale la jugadora | Quitadas del mapa `CuevaTerrafinaLuzV3` las dos vagonetas sueltas y el raíl roto, también en el generador (`QUITAR_ATREZO` en `herramientas/mapa_piloto_cueva_v3.py`, para que no vuelvan al regenerar; afecta igual a V3 y V4). El piloto pone un **apartadero**: un tramo de vía paralelo a la del mapa con dos vagonetas, un tope de tablón y una caja rota. El desgaste del suelo llega del almacén y del apartadero al camino. |

Coste igual que antes (GPU 16,9 / 11,8 / 16,8 / 11,9 ms en galería, charca, mina y panorámica).

Capturas nuevas: `aprox_g<giro>_p<casillas>_v5.png` y `acercamiento_v5.json`, `*_suave_v5.png`, `mascara_humedad_v5.png`.

## Lo que no está hecho o no está comprobado

1. **Sin jugar a mano.** Solo hay capturas automáticas; el acercamiento es por saltos de casilla, no caminando de verdad. Falta ver en juego que el círculo no parpadee al rozar rocas.
2. ~~Mina: vagonetas sueltas~~ (segunda tanda: quitadas del mapa; el piloto pone un apartadero).
3. Las dos intensidades del recorrido se distinguen poco desde la cámara habitual. Si «marcada» se lee poco, el siguiente paso es estrechar la banda, no aclararla más.
4. Cuando el círculo se abre, la trama de transparencia es la de siempre (`Ocluso3D`); ahora solo aparece cuando algo tapa de verdad.
5. La máscara de humedad oscurece bastante la charca: es lo que funde el musgo, pero conviene mirarla con Pablo.
5. Las lenguas de la galería salen de la pared, pero el centro de la galería sigue bastante abierto (es el paso).
