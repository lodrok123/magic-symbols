# Piloto de arte de la cueva V4 (7/12/2026)

Pablo (chat, 7/12), tras jugar la V3: «Revisa el suelo y revisa las referencias. Aumenta la densidad de componentes en la composición».

- Escena: `laboratorios/piloto_cueva/PilotoCuevaV4.tscn` (guion `piloto_cueva_v4.gd`, hereda de la V3). Mismo mapa que la V3 (`CuevaTerrafinaLuzV3`).
- Lanzador: `tools\probar_piloto_cueva_v4.cmd`. **Ctrl+F2 alterna V4 y V3** (las dos con el piloto encendido); Ctrl+F1 piloto / base; Ctrl+1…7 salas.
- Galería V3 / V4 con cortinilla: `Documents\magic-symbols\revision_piloto_cueva_v4_2026-12-07\index.html` (`herramientas/galeria_piloto_cueva_v4.py`).
- Capturas: `docs/capturas/piloto_cueva_v4_2026-12-07/` (`herramientas/captura_piloto_cueva_v4.gd`, 13 vistas, pareja `_v3` / `_v4`, `-- medir` para el coste).

## Revisión del suelo frente a las referencias

Referencias: las de cueva de `referencias_arte/tablero_referencias.html` (Tunic, Trine 2 y 4, Ori, Hob) y las que diste para la cueva (Fae Farm y la cueva de Free Taro de Kena; estas dos no están en disco).

1. **En las referencias el suelo nunca es un llano.** En Tunic, el suelo está partido en losas y escalones, y cada borde tiene algo encima. En Fae Farm, el suelo es claro y liso, pero las plantas y las piedras se agrupan contra todo lo que sobresale. En la V3, en la galería y en la mina, más de la mitad de la imagen era suelo liso de un solo tono.
2. **El pie de las paredes era una línea limpia**: la pared se posaba sobre el suelo sin transición. En las referencias hay un zócalo de piedras, raíces y plantas.
3. **El pozo de la mina dejaba una mancha casi blanca.**
4. **Las piedras al pie de los afloramientos desentonaban**: una placa (`pn_mountains_pebble1`) y un trozo que parecía un ladrillo (`lost_brokenparts`).
5. El tono y el valor del suelo (gris claro, poco contraste) siguen como decidiste en MS-298 (prueba 59). La V4 no cambia la textura: la estructura la ponen los objetos y las zonas.

## Qué cambia respecto a la V3

| # | Cambio | Cómo |
|---|---|---|
| 1 | **Zócalo al pie de las paredes** | Por cada casilla de suelo que toca la pared, de 2 a 7 piezas pegadas a ella (más en los rincones, con huecos según un ruido): rocas grandes y medianas, raíces cortas y largas, matas de pared, helechos, ramitas y musgo. Las rocas son copias pequeñas de la misma roca de los muros (`lost_stonearray_*`, a escala uniforme), así que se leen como derrubio caído de la pared. |
| 2 | **Grupos pequeños en lo abierto** | Unos 100 grupos con al menos 1,15 casillas de separación, según el tema de cada sala: lajas hundidas que asoman poco (con piedras y musgo en el borde), rocas, raíces cortas, setas, aperos de mina. Todo es bajo y sin cuerpo: se pisa. No van junto al agua, ni junto a las piezas de puzle, ni a menos de 2 casillas de la pared. |
| 3 | **Mina vestida** | Grupos de barriles, cajas, cajas rotas, pala, caja de herramientas y dinamita contra el 45 % de las casillas de pared de la mina; tablones y raíles rotos en lo abierto. |
| 4 | **Suelo con zonas** | Parámetros del sombreador del suelo: tierra al pie de todas las paredes y más ancha (`pie_pared` de 0,9 a 1,3, sin tramos), paso más claro (`zona_paso` 0,7) y grietas grandes más marcadas (`grietas` de 0,4 a 0,7). |
| 5 | **Pozos más suaves** | El pozo de la mina, a 0,22 de la energía de la V3; el haz de todos los pozos, a 0,4. |
| 6 | **Derrubio de los afloramientos** | Copias pequeñas de la roca de los muros en lugar de la placa y el ladrillo (solo en la V4; la V3 sigue con los suyos). |

Todo se afina en las constantes del principio de `piloto_cueva_v4.gd`.

## Coste (GPU, 1600 × 900, misma pasada, con otros tres Godot abiertos; con cristales y sombras de contacto)

| Vista | V3 | V4 |
|---|---|---|
| Galería | 12,9 ms | 14,0 ms |
| Charca | 9,6 ms | 10,5 ms |
| Mina | 13,1 ms | 14,1 ms |
| Panorámica de la charca | 10,0 ms | 10,9 ms |

La V4 cuesta en torno a 1 ms más que la V3 en la misma pasada (la máquina estaba más cargada que en la primera medida). Todo va en lotes (MultiMesh) sin sombra, salvo las setas y los cristales.

## Trampas (nuevas)

- En lote (`MultiMesh`), varias piezas del pack salen blancas: las losas hexagonales y los cristales (`lost_hex_*`, `lost_smallcrystals`, `lost_singlecrystal_*`), porque llevan emisión; los sacos (`lost_bag_*`), porque tienen el color a 1; y las setas pequeñas. Las setas van como atrezo de verdad (`_atrezo_del_mapa`); el resto se queda fuera.
- Las piedras de Pure Nature (`pn_mountains_stone*`, `pn_mountains_pebble*`, `pn_asianvalley_rock*`, `pn_fantasyforest_mossyrock*`) llevan la cara de arriba verde: se leen como losas de césped.
- La mancha blanca del pozo de la mina es la luz del foco sobre un suelo claro (brillo 2,0): bajar el haz no la quita.
- La mitad del suelo de esta cueva (503 de 971 casillas) toca una pared: el zócalo es lo que más cambia la imagen.

## Lo que no está hecho o no está comprobado

1. **Sin jugar a mano**: solo capturas automáticas. Los grupos no tienen cuerpo, así que no deberían estorbar, pero nadie ha cruzado las salas.
2. La sala de los cristales del este (vista 08) apenas cambia: casi todo su suelo está junto a piezas de puzle, donde no se pone nada.
3. Las rocas grandes del zócalo (copias de `lost_stonearray_a`) se leen como bloques oscuros; si parecen sillares, se puede bajar su escala o su número (`ZOCALO_GRANDES`).
4. El suelo sigue liso en el centro de la galería: no hay grupos a menos de 2 casillas de la pared, para dejar paso.

## Segunda tanda (Pablo, 7/12: «pon los cristales sueltos como atrezo, revisa como estan asentados los objetos pon una sombra sutil debajo como en el bosque»)

- **Cristales sueltos:** grupos de una roca, de 1 a 3 cristales azules pequeños y musgo, como atrezo de verdad (`_atrezo_del_mapa`), así conservan su material y su brillo. Van en la charca, el este, los santuarios y la sala de los cristales: 8 grupos y 14 cristales. Pocos, porque el azul ya pasa de la carta de color en la charca.
- **Asiento:** al inclinar una pieza, uno de sus bordes subía y quedaba aire debajo. Ahora se hunde lo que sube ese borde (media planta × seno del ángulo). Las lajas se inclinan como mucho 3° (antes 7°): alguna asomaba como un tablón. Las piezas del mapa ya llevaban su sombra de la prueba de suelo 52 y no se tocan.
- **Sombra de contacto:** la misma del bosque (`SombraContacto3D`, la mancha de degradado suave de la maqueta, opacidad 0,34) bajo los 1726 objetos que ponen la V3 y la V4: rocas, lajas, raíces, setas, cristales, aperos y antorchas de sala. Su tamaño es el de la planta del objeto × 1,3. No va bajo el musgo (ya lleva el pie oscuro), ni bajo las gradas de los muros, ni bajo lo plano (menos de 0,05 u de alto), ni sobre el agua. Un solo MultiMesh. Se afina en `SOMBRA_ALFA_V4`, `SOMBRA_MARGEN` y `SOMBRA_COLOR_V4`.
