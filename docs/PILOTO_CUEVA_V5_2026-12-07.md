# Piloto de arte de la cueva V5 (7/12/2026)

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

## Lo que no está hecho o no está comprobado

1. **Sin jugar a mano.** Solo hay capturas automáticas. Tampoco está mirada la cámara en movimiento, que la mejora 5 pedía revisar.
2. **Mina:** dos vagonetas sueltas del mapa (`lost_trolley_c` en 31,28 y 35,29) y un raíl roto (32,26) siguen fuera de la vía. Hay que quitarlas o moverlas en el mapa, no desde el piloto. En la vista de la mina la jugadora sale dentro de una de ellas (en la V4 también).
3. La banda del recorrido es sutil a propósito, para mantener el tono aprobado. Si se lee poco, se sube con `RUTA_FUERZA` (o con la claridad del centro, en el sombreador).
4. La trama de transparencia es la misma, solo más pequeña y suave. Para quitarla del todo habría que cambiar el sombreador común (`Ocluso3D`).
5. Las lenguas de la galería salen de la pared, pero el centro de la galería sigue bastante abierto (es el paso).
