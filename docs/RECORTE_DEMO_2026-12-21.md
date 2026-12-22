# Recorte de la build de la demo (21/12/2026)

Qué usa de verdad la ruta y qué se puede dejar fuera de la build. Lo genera `python herramientas/recursos_ruta.py` (no exporta nada). El peso que cuenta es el del archivo **importado** (`.godot/imported`, lo que entra en el `.pck`), no el del original. Ante la duda, no se excluye.

## Resumen

- Niveles de la ruta (de `Niveles.RUTA_DEMO`): Cueva_Terrafina, Bosque01Prototipo01, BosqueProto02, MonteSumicio, BosqueCabana, PtCanouroJefe, Ruinas_01, TransitoPantano.
- Hoy el preset exporta 13457 archivos con peso, **5.22 GB** importados (el `.pck` medido el 18/12 fue de 4.98 GB; los tamaños previstos se escalan a esa medida).
- Usado por la ruta: **1.91 GB** (37%).
- Se propone excluir con seguridad (firme): **2.61 GB**. Tamaño previsto: **2.49 GB**.
- Exclusiones dudosas (no se aplican salvo `--con-dudosas`): **0.61 GB** más. Tamaño previsto con todas: **1.91 GB**.
- **La build ligera no se ha exportado ni probado.** El tamaño previsto es una cuenta, no una medida.

## Cómo se ha decidido

Un archivo se da por **usado** si lo nombra alguna de las tres fuentes:

1. Dependencias estáticas (`ResourceLoader.get_dependencies`, recursivo) desde las escenas de la ruta, el menú y los autoloads: 939 recursos (con las rutas escritas en los scripts y las clases que nombran: 2058 en total).
2. Lo que queda cargado al montar cada nivel y lanzar los hechizos de la ruta (`ResourceLoader.has_cached`): 2483 recursos distintos entre todos los niveles.
3. Rutas `res://` escritas en los `.gd` alcanzables y carpetas que se cargan componiendo el nombre (64 patrones). Una pieza de una carpeta cargada por nombre cuenta como usada si su nombre sale en los mapas de la ruta, en las tablas de datos o en los textos de los scripts alcanzables («por nombre»); si no, es **dudosa**.

- **firme**: ninguna fuente la nombra y ninguna carga por nombre puede llegar a ella.
- **dudosa**: una carga por nombre podría llegar a ella y nada la nombra. Es el caso de las piezas que el juego saca por un dado o una tabla de bioma que la ruta no pisa; no se excluye por defecto.

## Tabla por carpeta (MB importados)

| Carpeta | Exportado | Usado | Sobra | Se excluye (firme) | Dudosa |
|---|---:|---:|---:|---:|---:|
| art | 20.9 | 20.9 | 0.0 | 0.0 | 0.0 |
| arte | 5016.6 | 1812.9 | 3203.7 | 2583.1 | 546.1 |
| &nbsp;&nbsp;arte/pure_nature | 2022.5 | 380.2 | 1642.3 | 1618.4 | 0.0 |
| &nbsp;&nbsp;arte/meshy | 1175.9 | 827.0 | 348.9 | 160.8 | 175.8 |
| &nbsp;&nbsp;arte/modelos | 445.0 | 209.3 | 235.7 | 0.0 | 234.2 |
| &nbsp;&nbsp;arte/stylescape_hd | 284.3 | 25.9 | 258.4 | 247.1 | 0.0 |
| &nbsp;&nbsp;arte/lostcave | 257.7 | 130.8 | 126.9 | 56.8 | 59.6 |
| &nbsp;&nbsp;arte/vfx_curso | 199.1 | 0.0 | 199.1 | 199.1 | 0.0 |
| &nbsp;&nbsp;arte/sh_assets | 185.8 | 38.8 | 146.9 | 128.1 | 15.9 |
| &nbsp;&nbsp;arte/fantasy_env | 76.7 | 4.4 | 72.3 | 70.8 | 0.0 |
| &nbsp;&nbsp;arte/cabana_guardabosques | 76.3 | 58.6 | 17.6 | 16.6 | 0.0 |
| &nbsp;&nbsp;arte/stylescape | 60.4 | 25.7 | 34.7 | 2.2 | 28.0 |
| &nbsp;&nbsp;arte/equipo | 47.6 | 30.5 | 17.1 | 0.0 | 17.1 |
| &nbsp;&nbsp;arte/provencal | 30.2 | 12.5 | 17.7 | 14.0 | 0.0 |
| &nbsp;&nbsp;arte/blender | 27.1 | 0.0 | 27.1 | 27.1 | 0.0 |
| &nbsp;&nbsp;arte/piezas | 20.8 | 18.5 | 2.3 | 0.0 | 2.1 |
| &nbsp;&nbsp;&nbsp;&nbsp;arte/pure_nature/texturas | 1739.5 | 347.4 | 1392.0 | 1391.1 | 0.0 |
| &nbsp;&nbsp;&nbsp;&nbsp;arte/meshy/piezas | 500.6 | 395.8 | 104.9 | 0.0 | 94.4 |
| &nbsp;&nbsp;&nbsp;&nbsp;arte/stylescape_hd/texturas | 252.8 | 25.2 | 227.6 | 227.2 | 0.0 |
| &nbsp;&nbsp;&nbsp;&nbsp;arte/pure_nature/mallas_res | 174.7 | 27.6 | 147.1 | 125.3 | 0.0 |
| &nbsp;&nbsp;&nbsp;&nbsp;arte/lostcave/texturas | 164.4 | 104.7 | 59.7 | 0.0 | 59.6 |
| &nbsp;&nbsp;&nbsp;&nbsp;arte/meshy/activador_agua | 109.5 | 68.9 | 40.7 | 0.0 | 40.5 |
| &nbsp;&nbsp;&nbsp;&nbsp;arte/vfx_curso/ruidos | 109.5 | 0.0 | 109.5 | 0.0 | 0.0 |
| &nbsp;&nbsp;&nbsp;&nbsp;arte/pure_nature/mallas | 101.4 | 0.0 | 101.4 | 101.4 | 0.0 |
| assets | 8.7 | 3.7 | 5.0 | 0.0 | 3.4 |
| audio | 17.8 | 13.2 | 4.6 | 0.0 | 2.7 |
| enemigos | 1.3 | 1.3 | 0.0 | 0.0 | 0.0 |
| escenas | 3.6 | 3.2 | 0.5 | 0.0 | 0.0 |
| herramientas | 36.1 | 0.2 | 36.0 | 22.4 | 0.0 |
| jugador | 1.0 | 1.0 | 0.0 | 0.0 | 0.0 |
| laboratorios | 8.4 | 4.7 | 3.7 | 2.6 | 0.0 |
| magia | 0.8 | 0.8 | 0.0 | 0.0 | 0.0 |
| mundo | 30.3 | 2.8 | 27.5 | 0.0 | 23.4 |
| &nbsp;&nbsp;mundo/datos_nivel | 29.8 | 2.3 | 27.5 | 0.0 | 23.4 |
| nucleo | 1.0 | 0.9 | 0.0 | 0.0 | 0.0 |
| objetos | 1.8 | 1.7 | 0.1 | 0.0 | 0.0 |
| presentacion | 73.1 | 40.2 | 32.9 | 0.0 | 30.6 |
| &nbsp;&nbsp;presentacion/vfx | 38.7 | 34.8 | 3.9 | 0.0 | 2.7 |

(Se listan las carpetas de primer nivel con más de 0,5 MB, las de segundo con más de 20 MB y las de tercero con más de 100 MB.)

## Qué se propone excluir

Los patrones están en `docs/recorte_demo/exclusiones.txt` y `preparar_demo.py --ligera` los suma al `exclude_filter` de una COPIA del preset (el normal no se toca). Antes de exportar comprueba que ningún archivo de `docs/recorte_demo/usados.txt` caiga en un patrón.

### Firmes

| Patrón | MB | Por qué |
|---|---:|---|
| `arte/vfx_curso/*` | 199.1 | carpeta entera sin nada usado |
| `arte/pure_nature/mallas/*` | 101.4 | carpeta entera sin nada usado |
| `arte/sh_assets/casa_sh_sin_optimizar.glb` | 51.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/sh_assets/casa_sh_d50_unida.glb` | 43.9 | archivo suelto en una carpeta con cosas usadas |
| `arte/sh_assets/casa_sh_d50.glb` | 32.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/lostcave/capturas/*` | 30.3 | carpeta entera sin nada usado |
| `arte/blender/*` | 27.1 | carpeta entera sin nada usado |
| `arte/lostcave/mallas/*` | 17.1 | carpeta entera sin nada usado |
| `herramientas/golden_hechizos.json` | 16.1 | archivo suelto en una carpeta con cosas usadas |
| `arte/meshy/activadores/originales/*` | 14.6 | carpeta entera sin nada usado |
| `arte/laminas/*` | 12.8 | carpeta entera sin nada usado |
| `arte/stylescape_hd/mallas/*` | 12.7 | carpeta entera sin nada usado |
| `arte/pure_nature/mallas_res/pn_asianvalley_asianhill_1_0.res` | 11.5 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_asianvalley_asianhill_3_0.res` | 11.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_asianvalley_asianhill_0_0.res` | 11.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_asianvalley_asianhill_4_0.res` | 11.2 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_asianvalley_asianhill_5_0.res` | 11.2 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_asianvalley_asianhill_2_0.res` | 11.1 | archivo suelto en una carpeta con cosas usadas |
| `arte/meshy/trampas/originales/*` | 11.1 | carpeta entera sin nada usado |
| `arte/meshy/comparar/*` | 8.4 | carpeta entera sin nada usado |
| `arte/meshy/jugadora_intermedia_vestuario_v1/*` | 7.9 | carpeta entera sin nada usado |
| `arte/meshy/jugadora_intermedia_campana_v1/*` | 6.2 | carpeta entera sin nada usado |
| `arte/fantasy_env/mallas_res/fe_herotree_0.res` | 6.1 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/mallas/*` | 5.7 | carpeta entera sin nada usado |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_AsianHill_0_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_AsianHill_0_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_AsianHill_1_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_AsianHill_1_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_AsianHill_2_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_AsianHill_2_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_AsianHill_3_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_AsianHill_3_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_AsianHill_4_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_AsianHill_4_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_AsianHill_5_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_AsianHill_5_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_Cliff_4_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_Cliff_4_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_Cliff_5_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_Cliff_5_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_Cliff_detail_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_Grass_a.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_Grass_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_Grass_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_Money_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_RockDetail_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_Rock_0_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_Rock_0_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_Rock_1_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_Rock_1_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_Rock_2_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_Rock_2_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_Rock_3_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_Rock_3_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_Rock_4_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_Rock_4_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_Rock_5_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_Rock_5_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_Rubble_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_Rubble_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_ThinCliff_3_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_ThinCliff_3_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_FantasyForest__T_BigMushroom_1_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_FantasyForest__T_BigMushroom_1_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_FantasyForest__T_BigMushroom_2_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_FantasyForest__T_BigMushroom_3_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_FantasyForest__T_BigMushroom_3_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_FantasyForest__T_Cliff1_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_FantasyForest__T_Cliff1_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_FantasyForest__T_Cliff2_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_FantasyForest__T_Cliff2_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_FantasyForest__T_Devtex_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_FantasyForest__T_Grass01_m.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_FantasyForest__T_Grass01_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_FantasyForest__T_Moss01_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_FantasyForest__T_Mushroom_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_FantasyForest__T_Mushroom_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Boulders1_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Boulders1_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Cordyline_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Devtex_m.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Devtex_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Grass01_m.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Grass01_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_IslandCliff1_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_IslandCliff1_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_IslandCliff2_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_IslandCliff2_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Kelp2_a.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Kelp2_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Seashells_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Seashells_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T__RockDetail_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Jungle__T_Asplenium_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Jungle__T_Block_1_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Jungle__T_Block_1_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Jungle__T_Block_2_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Jungle__T_Block_2_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Jungle__T_Block_3_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Jungle__T_Block_3_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Jungle__T_Devtex_m.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Jungle__T_JungleBoulder_0_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Jungle__T_JungleBoulder_0_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Jungle__T_JungleBoulder_1_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Jungle__T_JungleBoulder_1_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Jungle__T_JungleBoulder_2_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Jungle__T_JungleBoulder_2_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Jungle__T_JungleBoulder_3_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Jungle__T_JungleCliff_0_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Jungle__T_JungleCliff_0_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Jungle__T_JungleCliff_1_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Jungle__T_JungleCliff_1_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Jungle__T_JungleCliff_2_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Jungle__T_JungleCliff_2_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Jungle__T_JungleCliff_3_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Jungle__T_JungleCliff_3_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Jungle__T_JungleCliff_4_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Jungle__T_JungleCliff_4_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Jungle__T_Moss_a.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Jungle__T_Moss_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Jungle__T_Moss_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Jungle__T__RockDetail_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Meadows__T_Cliff1_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Meadows__T_Cliff1_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Meadows__T_Grass01_m.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Meadows__T_Grass01_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Meadows__T_ManMadeWood_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Meadows__T_ManMadeWood_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Meadows__T_Mushroom_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Meadows__T__RockDetail_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Mountains__Grass01_m.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Mountains__T_Boulders_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Mountains__T_Cliff1_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Mountains__T_Cliff1_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Mountains__T_Cliff2_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Mountains__T_Cliff2_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Mountains__T_Cliff8_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Mountains__T_Cliff8_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Mountains__T_Devtex_m.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_Bank_0_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_Bank_0_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_Bank_1_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_Bank_1_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_Bank_2_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_Bank_2_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_Bank_3_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_Bank_3_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_Bank_4_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_Bank_4_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_Bank_5_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_Bank_5_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_BigBoulders_0_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_BigBoulders_1_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_BigBoulders_1_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_BigBoulders_2_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_BigBoulders_2_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_BigBoulders_3_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_BigBoulders_3_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_BigBoulders_4_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_BigBoulders_4_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_BigBoulders_5_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_BigBoulders_5_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_BoulderSavanna_1_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_BoulderSavanna_1_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_BoulderSavanna_2_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_BoulderSavanna_2_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_BoulderSavanna_3_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_BoulderSavanna_3_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_BoulderSavanna_4_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_BoulderSavanna_4_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_BoulderSavanna_5_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_BoulderSavanna_5_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_BoulderSavanna_6_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_BoulderSavanna_6_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_Cliff_detail_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_Devtex_m.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_Devtex_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_Grass01_m.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_Grass01_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_RedDirt_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_RedDirt_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_RockDetail_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_RockSavanna_10_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_RockSavanna_10_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_RockSavanna_1_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_RockSavanna_1_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_RockSavanna_2_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_RockSavanna_2_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_RockSavanna_3_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_RockSavanna_3_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_RockSavanna_4_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_RockSavanna_4_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_RockSavanna_5_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_RockSavanna_5_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_RockSavanna_6_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_RockSavanna_6_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_RockSavanna_7_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_RockSavanna_7_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_RockSavanna_8_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_RockSavanna_8_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_RockSavanna_9_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_RockSavanna_9_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_Rocks_mask.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_Rocks_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_WaterMoss_n.png` | 5.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/cabana_guardabosques/godot/patio/piedra0.jpg` | 4.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/meshy/jugadora_intermedia_capa_roja_7c_v2/*` | 4.6 | carpeta entera sin nada usado |
| `arte/meshy/coca_piezas/*` | 4.2 | carpeta entera sin nada usado |
| `arte/meshy/goblin_asesino_meshy_Image_0.png` | 4.0 | archivo suelto en una carpeta con cosas usadas |
| `arte/meshy/jabali_bardas/*` | 3.9 | carpeta entera sin nada usado |
| `arte/meshy/uniforme_sumicio_pptx_d39.jpeg` | 3.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/cabana_guardabosques/godot/patio/piedra2.png` | 3.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/meshy/trampas/polipasto_piedra_0.png` | 3.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/meshy/uniforme_sumicio_pptx_d41_ficha.jpeg` | 3.5 | archivo suelto en una carpeta con cosas usadas |
| `arte/meshy/packs/pack_pantano_4.png` | 3.5 | archivo suelto en una carpeta con cosas usadas |
| `arte/meshy/cabana_guardabosques/*` | 3.4 | carpeta entera sin nada usado |
| `arte/meshy/jugadora_intermedia_skin_chaleco_capa_v1/*` | 3.3 | carpeta entera sin nada usado |
| `arte/meshy/trampas/reliquias_piedra_Image_0.png` | 3.2 | archivo suelto en una carpeta con cosas usadas |
| `arte/meshy/trampas/trampas_set_Ancient_Stone_Relics_textura.png` | 3.2 | archivo suelto en una carpeta con cosas usadas |
| `herramientas/acabado_v15_antes_ahora.jpg` | 3.2 | archivo suelto en una carpeta con cosas usadas |
| `arte/meshy/trampas/trampas_set_Image_0.png` | 3.1 | archivo suelto en una carpeta con cosas usadas |
| `arte/meshy/packs/pack_ruinas_1.png` | 3.0 | archivo suelto en una carpeta con cosas usadas |
| `arte/meshy/packs/pack_ruinas_2.png` | 3.0 | archivo suelto en una carpeta con cosas usadas |
| `arte/meshy/packs/pack_ruinas_3.png` | 3.0 | archivo suelto en una carpeta con cosas usadas |
| `arte/meshy/jugadora_intermedia_aventurera_roja_v1/*` | 2.9 | carpeta entera sin nada usado |
| `arte/pure_nature/texturas/PureNature_Jungle__T_BananaTrunk_m.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Jungle__T_BananaTrunk_n.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Jungle__T_KapokierTrunk_m.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Meadows__T_CypresTrunk_mask.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_AsianHill_0_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_AsianHill_1_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_AsianHill_2_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_AsianHill_3_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_AsianHill_4_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_AsianHill_5_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_Cliff_4_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_Cliff_5_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_Cliff_detail_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_NoiseClouds02.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_RockDetail_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_Rock_0_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_Rock_1_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_Rock_2_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_Rock_3_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_Rock_4_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_Rock_5_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_Rubble_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_ThinCliff_3_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_FantasyForest__T_BigMushroom_1_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_FantasyForest__T_BigMushroom_1_e.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_FantasyForest__T_BigMushroom_2_e.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_FantasyForest__T_BigMushroom_3_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_FantasyForest__T_BigMushroom_3_e.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_FantasyForest__T_Cliff1_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_FantasyForest__T_Cliff2_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_FantasyForest__T_Grass01_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_FantasyForest__T_Mushroom_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Boulders1_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Devtex_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Grass01_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_IslandCliff1_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_IslandCliff2_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Seashells_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T__NoiseGrass.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T__RockDetail_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Jungle__T_Block_1_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Jungle__T_Block_2_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Jungle__T_Block_3_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Jungle__T_JungleBoulder_0_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Jungle__T_JungleBoulder_1_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Jungle__T_JungleBoulder_2_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Jungle__T_JungleCliff_0_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Jungle__T_JungleCliff_1_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Jungle__T_JungleCliff_2_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Jungle__T_JungleCliff_3_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Jungle__T_JungleCliff_4_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Jungle__T__NoiseGrass.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Jungle__T__RockDetail_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Meadows__T_Cliff1_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Meadows__T_ManMadeWood_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Mountains__T_Cliff1_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Mountains__T_Cliff2_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Mountains__T_Cliff8_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Mountains__T_Devtex_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_Bank_0_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_Bank_1_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_Bank_2_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_Bank_3_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_Bank_4_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_Bank_5_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_BigBoulders_1_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_BigBoulders_2_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_BigBoulders_3_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_BigBoulders_4_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_BigBoulders_5_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_BoulderSavanna_1_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_BoulderSavanna_2_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_BoulderSavanna_3_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_BoulderSavanna_4_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_BoulderSavanna_5_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_BoulderSavanna_6_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_Cliff_detail_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_GrassGreener_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_RedDirt_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_RockDetail_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_RockSavanna_10_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_RockSavanna_1_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_RockSavanna_2_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_RockSavanna_3_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_RockSavanna_4_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_RockSavanna_5_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_RockSavanna_6_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_RockSavanna_7_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_RockSavanna_8_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_RockSavanna_9_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_Rocks_a.png` | 2.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/meshy/activadores/conceptos/*` | 2.6 | carpeta entera sin nada usado |
| `arte/meshy/activadores/piezas/brasero_muescas_1_Image_0.jpg` | 2.5 | archivo suelto en una carpeta con cosas usadas |
| `arte/meshy/activadores/piezas/brasero_muescas_2_Image_0.jpg` | 2.5 | archivo suelto en una carpeta con cosas usadas |
| `arte/meshy/activadores/piezas/brasero_muescas_3_Image_0.jpg` | 2.5 | archivo suelto en una carpeta con cosas usadas |
| `arte/meshy/jugadora_intermedia_paleta_teja_v1/*` | 2.5 | carpeta entera sin nada usado |
| `arte/meshy/activadores/piezas/losa_pisar_Image_0.jpg` | 2.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/cabana_guardabosques/godot/castano_trasmocho.gltf` | 2.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape/mallas/*` | 2.2 | carpeta entera sin nada usado |
| `arte/meshy/coca_concepto_v5.png` | 2.1 | archivo suelto en una carpeta con cosas usadas |
| `arte/concepto_cast_libro.png` | 2.0 | archivo suelto en una carpeta con cosas usadas |
| `arte/concepto_cast_libro_jugadora_intermedia.png` | 2.0 | archivo suelto en una carpeta con cosas usadas |
| `arte/meshy/jugadora_intermedia_loberno_v1/*` | 2.0 | carpeta entera sin nada usado |
| `arte/concepto_cast_libro_jugadora_base.png` | 1.9 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_meadows_cliff1_0.res` | 1.9 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/mallas_res/fe_chest03_0.res` | 1.9 | archivo suelto en una carpeta con cosas usadas |
| `arte/meshy/coca_concepto_v4.png` | 1.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/meshy/jugadora_intermedia_caperuza_roja_v1/*` | 1.8 | carpeta entera sin nada usado |
| `laboratorios/reliquia_pulso.png` | 1.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_savanna_acacia8_0.res` | 1.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/rocas_lelu/T_rocks_C_normal_3.png` | 1.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/meshy/trampas/conceptos/*` | 1.7 | carpeta entera sin nada usado |
| `arte/pure_nature/mallas_res/pn_asianvalley_cliff_4_0.res` | 1.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/lostcave/mallas_res/lost_platform_a.res` | 1.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/provencal/obj/SM_House_01.obj` | 1.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/lostcave/mallas_res/lost_sidesupport_a.res` | 1.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/animaciones/kimodo_candidatos.glb` | 1.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_savanna_acacia7_0.res` | 1.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_fantasyforest_cliff1_0.res` | 1.5 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_savanna_acacia6_0.res` | 1.5 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_fantasyforest_bigtree2_0.res` | 1.5 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_asianvalley_cliff_5_0.res` | 1.5 | archivo suelto en una carpeta con cosas usadas |
| `arte/provencal/obj/SM_WindMill_SM_WindMill.obj` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/provencal/obj/SM_House_02.obj` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/calcas/espiral_D.res` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/calcas/hexapetala_D.res` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/calcas/rueda_D.res` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/calcas/triquetra_D.res` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/calcas/trisquel_D.res` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_BambooTrunk_mask.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_BigBushTrunk_n.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_OsmanthusTrunk_mask.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_CoconutLeaves_m.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_CoconutTrunk_n.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_AcaciaTrunk_mask.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_AcaciaTrunk_n.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_BaobabTrunk_mask.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_BaobabTrunk_n.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/EastGateOfStratholme__T_BarrelsandCoin_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/EastGateOfStratholme__T_Chests_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/EastGateOfStratholme__T_Fir_tree_branches_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/EastGateOfStratholme__T_Fir_tree_trunk_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/EastGateOfStratholme__T_Grass_mesh_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/EastGateOfStratholme__T_Grass_mesh_OHMR.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/EastGateOfStratholme__T_HeroTree_leave_Stratholme_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/EastGateOfStratholme__T_Mountain_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/EastGateOfStratholme__T_Mushroom_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/EastGateOfStratholme__T_Rocks_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/EastGateOfStratholme__T_Street_light_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/EastGateOfStratholme__T_Stylized_moss_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/EastGateOfStratholme__T_SW_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/EastGateOfStratholme__T_Tower_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/EastGateOfStratholme__T_TreeBark_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/EastGateOfStratholme__T_WoodPlanks_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/rec__EastGateOfStratholme__MI_FirTreeBranch02.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/rec__EastGateOfStratholme__MI_GrassMesh02.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/rec__EastGateOfStratholme__MI_HeroTreeLeaves02.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/meshy/puente/pilar_runico_material_0_normal.jpg` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_Astilb_n.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_BambooLeaves_a.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_BambooLeaves_n.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_Bamboo_a.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_Bamboo_n.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_BigBushLeaves_a.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_BigBushLeaves_n.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_BushLeaves_a.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_BushLeaves_n.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_Cabbage_a.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_Cabbage_n.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_Cyrtomium_a.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_Cyrtomium_n.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_Jenny_a.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_Jenny_n.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_Lotus_n.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_Money_a.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_OsmanthusLeaves_n.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_Pakchoi_a.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_Pakchoi_n.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_Radish_a.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_Radish_n.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_Rice_a.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_Rice_green_a.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_Rice_n.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_FantasyForest__T_Mushmush_a.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_FantasyForest__T_Mushmush_n.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Aloe_a.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Aloe_n.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Blindweed_a.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Blindweed_n.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_BushLeaves_a.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_CoconutLeaves_a.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Cordyline_a.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Jungle__T_Anthurium_n.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Jungle__T_BigFern_n.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Jungle__T_Elephant_n.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Jungle__T_thinfern_n.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Meadows__T_BushLeaves_n.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Meadows__T_CypresLeaves_n.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_AcaciaLeaves_a.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_AcaciaLeaves_n.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_Andropogon.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_Andropogon_n.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_BaobabLeaves_a.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_BaobabLeaves_n.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_BushLeaves_a.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_BushLeaves_n.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_TallGrass.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_TallGrassDry.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_TallGrassDry_n.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/rec__StylescapeHD__MI_Banana_Plant.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/rec__StylescapeHD__MI_Branch_Scatter_01.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/rec__StylescapeHD__MI_Branch_Scatter_02.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/rec__StylescapeHD__MI_Bush.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/rec__StylescapeHD__MI_Clover.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/rec__StylescapeHD__MI_DeadBranches.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/rec__StylescapeHD__MI_Desert_Bush.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/rec__StylescapeHD__MI_ForestBush.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/rec__StylescapeHD__MI_ForestPlant.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/rec__StylescapeHD__MI_InlandTree_Branch.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/rec__StylescapeHD__MI_Leaf_Scatter_01.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/rec__StylescapeHD__MI_Leaf_Scatter_02.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/rec__StylescapeHD__MI_Leaf_Scatter_03.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/rec__StylescapeHD__MI_Maple_Branch.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/rec__StylescapeHD__MI_Needle_Pile.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/rec__StylescapeHD__MI_OakBranches.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/rec__StylescapeHD__MI_Palm_Leaves.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/rec__StylescapeHD__MI_Palm_Plant.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/rec__StylescapeHD__MI_PineBranches.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/rec__StylescapeHD__MI_PineBranches_Dead.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/rec__StylescapeHD__MI_PineBranches_Snow.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/rec__StylescapeHD__MI_PineBranches_Snow_Dead.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/rec__StylescapeHD__MI_ShrubBranches_Snow.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/rec__StylescapeHD__MI_Underbrush_Patch.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_AirBalloon_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Banana_Plant_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Banana_Plant_R_SS_AO_OM.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Bark_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Branch_Scatter_01_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Branch_Scatter_01_R_AO_OM.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Branch_Scatter_02_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Branch_Scatter_02_R_AO_OM.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Bucket_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Bush_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Bush_R_SS_AO_OM.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Cactus_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Canyon_Arch_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Canyon_Butte_01_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Canyon_Butte_02_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Canyon_Butte_Mound_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Canyon_Cliffs_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Canyon_Mesa_Mound_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Canyon_Mesa_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Canyon_Rock_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Cliffs_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Clover_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Clover_R_SS_AO_OM.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Cobblestone_Path_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Coconut_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_DeadBranch_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_DeadBranch_R_SS_AO_OM.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Dead_Tree_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Desert_Bush_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Desert_Bush_R_SS_AO_OM.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Driftwood_Branches_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Driftwood_Log_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_FallenLog_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Fallen_Pine_Log_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Fallen_Pine_Log_Snow_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_ForestBush_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_ForestBush_R_SS_AO_OM.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_ForestPlant_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_ForestPlant_R_SS_AO_OM.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_ForestRock_Snow_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Granite_Rocks_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Granite_Rocks_Rep_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_InlandTree_Bark_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_InlandTree_Branch_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_InlandTree_Branch_R_SS_AO_OM.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Island_Background_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Leaf_Scatter_01_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Leaf_Scatter_01_R_AO_OM.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Leaf_Scatter_02_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Leaf_Scatter_02_R_AO_OM.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Leaf_Scatter_03_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Leaf_Scatter_03_R_AO_OM.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Lily_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Maple_Bark_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Maple_Branch_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Maple_Branch_R_SS_AO_OM.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Moss_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Needle_Pile_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Needle_Pile_R_SS_AO_OM.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_OakBranchAtlas_R_SS_AO_OM.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_OakBranch_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Palm_Leaves_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Palm_Leaves_R_SS_AO_OM.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Palm_Plant_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Palm_Plant_R_SS_AO_OM.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Pine_Bark_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Pine_Branch_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Pine_Branch_R_SS_AO_OM.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Pine_Snow_Bark_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Pine_Snow_Branch_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Pine_Snow_Branch_R_SS_AO_OM.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Snow_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Stone_Fence_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Stump_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Underbrush_Patch_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Underbrush_Patch_R_SS_AO_OM.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Jungle__T_BananaTrunk_a.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/meshy/coca_concepto_v3.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/meshy/jabali_acorazado_concepto_v2.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/meshy/jabali_acorazado_concepto_v3.png` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_savanna_acacia4_0.res` | 1.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_asianvalley_bamboo11_0.res` | 1.3 | archivo suelto en una carpeta con cosas usadas |
| `herramientas/viento_troncos_antes_ahora.png` | 1.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/meshy/texturas/*` | 1.3 | carpeta entera sin nada usado |
| `arte/piloto_v7/*` | 1.3 | carpeta entera sin nada usado |
| `arte/meshy/coca_concepto_v6.png` | 1.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/meshy/coca_concepto.png` | 1.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/meshy/coca_concepto_v2.png` | 1.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/meshy/jabali_acorazado_concepto.png` | 1.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_fantasyforest_bigroots_2_0.res` | 1.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_fantasyforest_cliff2_0.res` | 1.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_islands_islandcliff1_0.res` | 1.2 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_asianvalley_osmanthus7_0.res` | 1.2 | archivo suelto en una carpeta con cosas usadas |
| `arte/meshy/goblin_asesino_concepto.png` | 1.2 | archivo suelto en una carpeta con cosas usadas |
| `arte/meshy/coca_concepto_v7.png` | 1.2 | archivo suelto en una carpeta con cosas usadas |
| `arte/meshy/coca_concepto_v8.png` | 1.2 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_savanna_bouldersavanna_6_0.res` | 1.2 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_asianvalley_bamboo10_0.res` | 1.2 | archivo suelto en una carpeta con cosas usadas |
| `arte/provencal/obj/SM_House_Passage.obj` | 1.2 | archivo suelto en una carpeta con cosas usadas |
| `arte/cabana_guardabosques/godot/patio/piedra1.png` | 1.2 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_islands_islandcliff2_0.res` | 1.1 | archivo suelto en una carpeta con cosas usadas |
| `arte/meshy/goblin_asesino_sombrero_marron_concepto_v2.png` | 1.1 | archivo suelto en una carpeta con cosas usadas |
| `arte/meshy/jugadora_intermedia_ropa_roja_verde_v1.png` | 1.1 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_meadows_oak6_0.res` | 1.1 | archivo suelto en una carpeta con cosas usadas |
| `arte/meshy/jabali_acorazado_concepto_v4.png` | 1.1 | archivo suelto en una carpeta con cosas usadas |
| `arte/meshy/goblin_asesino_pose_a_frente_espalda_v1.png` | 1.1 | archivo suelto en una carpeta con cosas usadas |
| `arte/meshy/jabali_sin_armadura_vistas_v1.png` | 1.1 | archivo suelto en una carpeta con cosas usadas |
| `arte/provencal/obj/SM_House_Tower.obj` | 1.1 | archivo suelto en una carpeta con cosas usadas |
| `arte/provencal/detalle/T_WoodTrunk_N.png` | 1.1 | archivo suelto en una carpeta con cosas usadas |
| `arte/calcas/espiral_N.res` | 1.0 | archivo suelto en una carpeta con cosas usadas |
| `arte/calcas/hexapetala_N.res` | 1.0 | archivo suelto en una carpeta con cosas usadas |
| `arte/calcas/rueda_N.res` | 1.0 | archivo suelto en una carpeta con cosas usadas |
| `arte/calcas/triquetra_N.res` | 1.0 | archivo suelto en una carpeta con cosas usadas |
| `arte/calcas/trisquel_N.res` | 1.0 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_mountains_cliff2_0.res` | 1.0 | archivo suelto en una carpeta con cosas usadas |
| `arte/rocas_lelu/T_rocks_B_colors_1.png` | 1.0 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_jungle_junglecliff_0_0.res` | 1.0 | archivo suelto en una carpeta con cosas usadas |
| `arte/calcas/fuente/*` | 1.0 | carpeta entera sin nada usado |
| `arte/pure_nature/mallas_res/pn_jungle_junglecliff_2_0.res` | 1.0 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_meadows_elm4_0.res` | 1.0 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_savanna_acacia5_0.res` | 0.9 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_mountains_cliff1_0.res` | 0.9 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_meadows_elm6_0.res` | 0.9 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_jungle_junglecliff_1_0.res` | 0.9 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_asianvalley_thincliff_3_0.res` | 0.9 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_jungle_junglecliff_3_0.res` | 0.9 | archivo suelto en una carpeta con cosas usadas |
| `arte/meshy/jugadora_intermedia_concepto_frente_v1.png` | 0.9 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_asianvalley_osmanthus6_0.res` | 0.9 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_asianvalley_bigbush2_0.res` | 0.9 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_savanna_acacia2_0.res` | 0.9 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_jungle_kapokier4_0.res` | 0.9 | archivo suelto en una carpeta con cosas usadas |
| `arte/meshy/jugadora_intermedia_base_descalza_v1.png` | 0.9 | archivo suelto en una carpeta con cosas usadas |
| `arte/meshy/jugadora_intermedia_pelirroja_concepto_v2.png` | 0.9 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_jungle_kapokier3_0.res` | 0.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_jungle_junglecliff_4_0.res` | 0.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_asianvalley_bamboo9_0.res` | 0.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_meadows_birch6_0.res` | 0.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_savanna_bouldersavanna_5_0.res` | 0.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/meshy/daga_goblin_concepto_lateral_v1.png` | 0.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/provencal/obj/SM_House_Barn.obj` | 0.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_mountains_cliff8_0.res` | 0.8 | archivo suelto en una carpeta con cosas usadas |
| `arte/rocas_lelu/T_rocks_C_emissives_2.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_savanna_bouldersavanna_4_0.res` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/mallas_res/shd_pine_snow_03_0.res` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/provencal/obj/SM_Bush_04.obj` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/rocas_lelu/T_rocks_A_col_0.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_savanna_bouldersavanna_3_0.res` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/mallas_res/shd_pine_snow_04_0.res` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/rec__StylescapeHD__MI_Desert_Plant.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Bulrush_N.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Desert_Plant_N.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Desert_Plant_R_SS_AO_OM.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Palm_Bark_N.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_BigBushTrunk_a.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_CoconutTrunk_a.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_AcaciaTrunk_a.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_BaobabTrunk_a.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/aj__EastGateOfStratholme__MI_BarrelsandCoins.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/aj__EastGateOfStratholme__MI_Chests.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/aj__EastGateOfStratholme__MI_FirTreeTrunk.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/aj__EastGateOfStratholme__MI_HeroTreeTrunk.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/aj__EastGateOfStratholme__MI_Mountain.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/aj__EastGateOfStratholme__MI_Rocks.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/aj__EastGateOfStratholme__MI_StreetLight.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/aj__EastGateOfStratholme__MI_Tower.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/aj__EastGateOfStratholme__MI_WoodPlanks.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/EastGateOfStratholme__T_BarrelsandCoin_B.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/EastGateOfStratholme__T_BarrelsandCoin_E.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/EastGateOfStratholme__T_BarrelsandCoin_ORM.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/EastGateOfStratholme__T_BigTorch_AOMHR.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/EastGateOfStratholme__T_BigTorch_C.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/EastGateOfStratholme__T_Chests_B.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/EastGateOfStratholme__T_Chests_ORM.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/EastGateOfStratholme__T_Fir_tree_branches_C.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/EastGateOfStratholme__T_Fir_tree_trunk_AOMHR.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/EastGateOfStratholme__T_Fir_tree_trunk_C.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/EastGateOfStratholme__T_Grass_mesh_C.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/EastGateOfStratholme__T_Grass_mesh_Op.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/EastGateOfStratholme__T_HeroTree_leave_Stratholme_C.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/EastGateOfStratholme__T_HeroTree_leave_Stratholme_O.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/EastGateOfStratholme__T_Mountain_AOMHR.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/EastGateOfStratholme__T_Mountain_C.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/EastGateOfStratholme__T_Mushroom_AOMHR.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/EastGateOfStratholme__T_Mushroom_C.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/EastGateOfStratholme__T_Mushroom_E.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/EastGateOfStratholme__T_Rocks_C.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/EastGateOfStratholme__T_Street_light_AOMHR.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/EastGateOfStratholme__T_Street_light_C.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/EastGateOfStratholme__T_Street_light_E.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/EastGateOfStratholme__T_Stylized_moss_C.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/EastGateOfStratholme__T_SW_B.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/EastGateOfStratholme__T_SW_E.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/EastGateOfStratholme__T_SW_ORM.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/EastGateOfStratholme__T_Torch_B.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/EastGateOfStratholme__T_Torch_OMHR.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/EastGateOfStratholme__T_Tower_AOMHR.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/EastGateOfStratholme__T_Tower_C.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/EastGateOfStratholme__T_TreeBark_B.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/EastGateOfStratholme__T_WoodPlanks_B.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/texturas/EastGateOfStratholme__T_WoodPlanks_ORM.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/meshy/puente/pilar_runico_material_0_albedo.jpg` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/meshy/puente/pilar_runico_material_0_orm.jpg` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/aj__StylescapeHD__MI_Bark.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/aj__StylescapeHD__MI_Cobblestone_Path.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/aj__StylescapeHD__MI_Dead_Tree.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/aj__StylescapeHD__MI_Driftwood_Branches.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/aj__StylescapeHD__MI_Driftwood_Log.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/aj__StylescapeHD__MI_FallenLog.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/aj__StylescapeHD__MI_FallenLog_Pine.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/aj__StylescapeHD__MI_Granite_Rocks.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/aj__StylescapeHD__MI_InlandTree_Bark.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/aj__StylescapeHD__MI_Maple_Bark.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/aj__StylescapeHD__MI_Pine_Bark.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/aj__StylescapeHD__MI_Rock_Dark.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/aj__StylescapeHD__MI_Stone_Fence.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/aj__StylescapeHD__MI_StumpCut.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/aj__StylescapeHD__MI_StumpOld.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_AirBalloon_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_AirBalloon_R_AO.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Banana_Plant_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Bark_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Bark_R_H_AO.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Branches_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Branches_R_AO.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Branch_Scatter_01_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Branch_Scatter_02_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Bucket_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Bucket_R_M_AO.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Bulrush_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Bush_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Cactus_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Cactus_R_AO.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Canyon_Arch_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Canyon_Arch_R_AO.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Canyon_Butte_01_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Canyon_Butte_01_R_AO.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Canyon_Butte_02_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Canyon_Butte_02_R_AO.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Canyon_Butte_Mound_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Canyon_Butte_Mound_R_AO.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Canyon_Cliffs_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Canyon_Cliffs_R_AO.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Canyon_Mesa_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Canyon_Mesa_Mound_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Canyon_Mesa_Mound_R_AO.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Canyon_Mesa_R_AO.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Canyon_Rock_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Canyon_Rock_R_AO.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Cliffs_Mask.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Cliff_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Cliff_R.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Clover_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Cobblestone_Path_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Cobblestone_Path_R_AO.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Coconut_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Coconut_R_AO.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_DeadBranch_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Dead_Tree_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Dead_Tree_R_AO.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Desert_Bush_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Driftwood_Branches_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Driftwood_Branches_R_AO.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Driftwood_Log_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Driftwood_Log_R_AO.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_FallenLog_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_FallenLog_R_AO.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Fallen_Pine_Log_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Fallen_Pine_Log_R_AO.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Fallen_Pine_Log_Snow_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Fallen_Pine_Log_Snow_R_AO.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Fern_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Flower_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_ForestBush_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_ForestPlant_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_ForestRock_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_ForestRock_Snow_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_ForestRock_Snow_R_AO.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Granite_Rocks_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Granite_Rocks_Rep_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Granite_Rocks_R_AO.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_InlandTree_Bark_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_InlandTree_Bark_R_H_AO.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_InlandTree_Branch_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Island_Background_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Leaf_Scatter_01_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Leaf_Scatter_02_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Leaf_Scatter_03_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Lily_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Lily_R_AO.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Maple_Bark_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Maple_Bark_R_H_AO.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Maple_Branch_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Mossy_Grass_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Moss_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Moss_R_H_AO.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Needle_Pile_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_OakBranch_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Palm_Leaves_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Palm_Plant_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Pine_Bark_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Pine_Bark_R_H_AO.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Pine_Branch_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Pine_Snow_Bark_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Pine_Snow_Bark_R_H_AO.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Pine_Snow_Branch_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Rocks_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Rocks_Mixed_AO.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_RockyCliff_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Snow_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Snow_R_H_AO.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Stone_Fence_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Stone_Fence_R_AO.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Stump_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Stump_Mixed_AO.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Stump_R_AO.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Underbrush_Patch_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_VegetationGradient_Dry_D.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/rocas_lelu/T_rocks_C_col_4.png` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_asianvalley_bigbush1_0.res` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_savanna_acacia3_0.res` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_islands_pandanace3_0.res` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/cabana_guardabosques/godot/casa_hastial.gltf` | 0.7 | archivo suelto en una carpeta con cosas usadas |
| `arte/vfx_lanzables/*` | 0.7 | carpeta entera sin nada usado |
| `arte/pure_nature/mallas_res/pn_asianvalley_osmanthus4_0.res` | 0.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/meshy/pasadizo_cueva/raices_colgantes.gltf` | 0.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/lostcave/mallas_res/lost_trolley_b.res` | 0.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/mallas_res/shd_pine_04_0.res` | 0.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/meshy/goblin_asesino_concepto_v2.webp` | 0.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/mallas_res/shd_oak_04_0.res` | 0.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/lostcave/mallas_res/lost_trolley_d.res` | 0.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/provencal/obj/SM_Bridge.obj` | 0.6 | archivo suelto en una carpeta con cosas usadas |
| `herramientas/generador_mapas/generador_mazmorra.gd` | 0.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/meshy/goblin_asesino_meshy.glb` | 0.6 | archivo suelto en una carpeta con cosas usadas |
| `arte/piloto_v4/*` | 0.5 | carpeta entera sin nada usado |
| `arte/cabana_guardabosques/godot/casa_chimenea.gltf` | 0.5 | archivo suelto en una carpeta con cosas usadas |
| `arte/cabana_guardabosques/godot/patio/manta_respaldo.gltf` | 0.5 | archivo suelto en una carpeta con cosas usadas |
| `arte/rocas_lelu/T_rocks_C_roughness.png` | 0.5 | archivo suelto en una carpeta con cosas usadas |
| `arte/rocas_lelu/T_rocks_C_roughtness_5@channels=G.png` | 0.5 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/informe.json` | 0.5 | archivo suelto en una carpeta con cosas usadas |
| `arte/cabana_guardabosques/godot/casa_muro_ventana.gltf` | 0.5 | archivo suelto en una carpeta con cosas usadas |
| `arte/cabana_guardabosques/godot/patio/pontella_tramo.gltf` | 0.5 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/mallas_res/shd_oak_03_0.res` | 0.5 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/mallas_res/shd_pine_03_0.res` | 0.5 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_savanna_rubbledense_3_0.res` | 0.5 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_asianvalley_osmanthus2_0.res` | 0.5 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_asianvalley_osmanthus1_yellow_0.res` | 0.5 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_asianvalley_osmanthus1_0.res` | 0.5 | archivo suelto en una carpeta con cosas usadas |
| `arte/provencal/detalle/T_Rocks_Cliff_N.png` | 0.5 | archivo suelto en una carpeta con cosas usadas |
| `arte/provencal/obj/SM_Tree_Cypress.obj` | 0.5 | archivo suelto en una carpeta con cosas usadas |
| `arte/meshy/trampas/polipasto_piedra.glb` | 0.5 | archivo suelto en una carpeta con cosas usadas |
| `arte/provencal/obj/SM_Cart.obj` | 0.5 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_asianvalley_osmanthus3_0.res` | 0.5 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_islands_pandanace2_0.res` | 0.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/mallas_res/shd_tropicaltree_02_0.res` | 0.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_meadows_cypres3_0.res` | 0.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/lostcave/mallas_res/lost_standinglantern.res` | 0.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/lostcave/mallas_res/lost_cart.res` | 0.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/lostcave/mallas_res/lost_trolley_e.res` | 0.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_savanna_rubbledense_2_0.res` | 0.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/mallas_res/shd_tropicaltree_01_0.res` | 0.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/provencal/detalle/T_WindMill_N.png` | 0.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/lostcave/mallas_res/lost_largearch.res` | 0.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/provencal/obj/SM_Shrine.obj` | 0.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/mallas_res/shd_cobblestone_floor_03_0.res` | 0.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/lostcave/mallas_res/lost_box_a.res` | 0.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/mallas_res/shd_maple_04_0.res` | 0.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/lostcave/mallas_res/lost_trolley_c.res` | 0.4 | archivo suelto en una carpeta con cosas usadas |
| `herramientas/generador_mapas/generador_mapas_ui.gd` | 0.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/meshy/trampas/trampas_set.glb` | 0.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_mountains_pine2_0.res` | 0.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_savanna_acacia1_0.res` | 0.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/provencal/detalle/T_Rocks_N.png` | 0.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/lostcave/mallas_res/lost_largewall_b.res` | 0.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_fantasyforest_mushroomsstack_6_0.res` | 0.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/lostcave/mallas_res/lost_berries.res` | 0.4 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_BambooTrunk_n.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_Cardinal_a.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_AsianValley__T_Cardinal_n.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_FantasyForest__T_IvyHeart_a.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_FantasyForest__T_ShrubLeaf1_a.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_FantasyForest__T_ShrubLeaf1_n.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_FantasyForest__T_ShrubLeaf2_n.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_FantasyForest__T_Spider_a.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_FantasyForest__T_Spider_n.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Algae_a.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Algae_n.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Aquila_a.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Aquila_n.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Branchs_a.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Branchs_n.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Cerfolet_a.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Cerfolet_n.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Couec_a.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Couec_n.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Escala_a.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Escala_n.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Ferneil_n.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Fesh_a.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Fesh_n.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Flagilis_a.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Flagilis_n.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Frondura_a.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Frondura_n.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Glocus_a.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Glocus_n.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Gonegin_a.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Gonegin_n.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Grass_a.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Grass_n.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Homis_a.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Homis_n.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Lucida_a.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Lucida_n.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Muck_a.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Muck_n.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Palmleaves_dry_a.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Palmleaves_n.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Pekel_a.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Pekel_n.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Pepette_a.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Pepette_n.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Plaveina_a.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Plaveina_n.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Silvabor_a.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Silvabor_n.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Sylphide_a.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Sylphide_n.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Verdivalis_a.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Verdivalis_n.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Whister_a.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Islands__T_Whister_n.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Jungle__T_BananaLeaves_a.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Jungle__T_Branchs_a.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Jungle__T_Branchs_n.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Jungle__T_Grass_n.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Jungle__T_Heliconia_n.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Jungle__T_Musa_a.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Jungle__T_Philo_n.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Jungle__T_Rattle_a.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Jungle__T_ShrubLeaf1_a.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Jungle__T_ShrubLeaf1_n.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Jungle__T_Tropica_a.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Meadows__T_Berries_a.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Meadows__T_Berries_n.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Meadows__T_Carot_a.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Meadows__T_Carot_n.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Meadows__T_CommonBlue_n.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Meadows__T_CommonPink_n.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Meadows__T_CommonYellow_n.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Meadows__T_Daisy_n.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Meadows__T_Gorse_a.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Meadows__T_Gorse_n.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Meadows__T_Grass.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Meadows__T_Grass_a.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Meadows__T_Grass_n.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Meadows__T_Lupin_n.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Meadows__T_Reeds_n.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Meadows__T_Sorrel_a.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Meadows__T_Sorrel_n.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Mountains__T_Berries_a.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Mountains__T_Berries_n.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Mountains__T_Branchs_a.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Mountains__T_Carot_a.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Mountains__T_Carot_n.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Mountains__T_Daisy_n.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Mountains__T_Gorse_a.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Mountains__T_Gorse_n.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Mountains__T_GrassMountain_n.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Mountains__T_Lupin_n.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Mountains__T_Reeds_a.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Mountains__T_Reeds_n.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Mountains__T_Sorrel_a.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Mountains__T_Sorrel_n.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_Lillypads_n.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_Ulmaria_a.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_Ulmaria_n.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_Water01_n.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_Wetgrass_a.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/texturas/PureNature_Savanna__T_Wetgrass_n.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_ML_Aluminum01_N.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Pine_Cone_N.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/aj__StylescapeHD__MI_Palm_Bark.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Bulrush_R_SS.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Desert_Grass_D.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Desert_Plant_D.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Grass_D.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Grass_R.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Palm_Bark_D.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/texturas/StylescapeHD__T_Palm_Bark_R_H_AO.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/cabana_guardabosques/godot/casa_porche.gltf` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/cabana_guardabosques/godot/casa_tejado_tramo.gltf` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_mountains_pine1_0.res` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_mountains_fir6_0.res` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/mallas_res/shd_cobblestone_floor_02_0.res` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/provencal/obj/SM_Fence_01.obj` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/mallas_res/shd_canyon_butte_01_0.res` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/meshy/puente/pilar_runico.glb` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/cabana_guardabosques/godot/patio/banco_castano.gltf` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/provencal/obj/SM_Shrine_Candle.obj` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_fantasyforest_mushroomsstack_9_0.res` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_asianvalley_rubbledense_3_0.res` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_savanna_bouldersavanna_2_0.res` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/mallas_res/fe_tower_01a_0.res` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/informe.json` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_fantasyforest_mushroomsstack_3_0.res` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_savanna_rubbledense_1_0.res` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_mountains_spruce3_0.res` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/provencal/obj/SM_Bush_01.obj` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_meadows_birch5_0.res` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/lostcave/mallas_res/lost_tunnel.res` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_mountains_spruce6_0.res` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/cabana_guardabosques/godot/patio/tinaja_barro.gltf` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_meadows_stone5b_0.res` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/mallas_res/shd_cobblestone_floor_01_0.res` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/lostcave/mallas_res/lost_box_c.res` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/lostcave/mallas_res/lost_stalagmite_b.res` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/mallas_res/shd_maple_03_0.res` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/stylescape_hd/mallas_res/shd_pine_snow_02_0.res` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/lostcave/mallas_res/lost_stonecolumn_b.res` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/provencal/detalle/T_Rocks_Cliff_B.png` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/cabana_guardabosques/godot/casa_muro_puerta.gltf` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_savanna_baobab4_0.res` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/provencal/obj/SM_Rock_Large_01.obj` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_fantasyforest_mushroomsstack_5_0.res` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/lostcave/mallas_res/lost_entrance.res` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_savanna_bouldersavanna_1_0.res` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_jungle_banana4_0.res` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_jungle_banana5_0.res` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/fantasy_env/mallas_res/fe_coin03_0.res` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/cabana_guardabosques/godot/patio/pontella_apoyo.gltf` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_fantasyforest_bigmushroom_2_7_0.res` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_meadows_birch4_0.res` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/pure_nature/mallas_res/pn_savanna_bank_4_0.res` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `arte/lostcave/mallas_res/lost_box_d.res` | 0.3 | archivo suelto en una carpeta con cosas usadas |
| `herramientas/piloto_v8/*` | 0.1 | carpeta entera sin nada usado |
| `herramientas/generador_mapas/lotes/*` | 0.1 | carpeta entera sin nada usado |
| `laboratorios/piloto_v4/*` | 0.1 | carpeta entera sin nada usado |
| `laboratorios/piloto_v3/*` | 0.1 | carpeta entera sin nada usado |
| `herramientas/paquete_fisica/*` | 0.1 | carpeta entera sin nada usado |
| `arte/estandartes/fuente/*` | 0.1 | carpeta entera sin nada usado |
| `herramientas/fisica_pc2/*` | 0.1 | carpeta entera sin nada usado |
| `herramientas/vfx/*` | 0.1 | carpeta entera sin nada usado |
| `laboratorios/puzles_concepto/*` | 0.1 | carpeta entera sin nada usado |
| `herramientas/rig/*` | 0.1 | carpeta entera sin nada usado |
| `herramientas/generador_mapas/recetas/*` | 0.1 | carpeta entera sin nada usado |
| `laboratorios/vfx_revision/*` | 0.1 | carpeta entera sin nada usado |
| `laboratorios/agua_vapor_completo/*` | 0.1 | carpeta entera sin nada usado |
| `herramientas/matriz_reactivos/*` | 0.1 | carpeta entera sin nada usado |
| `herramientas/generador_mapas/propuestas/*` | 0.0 | carpeta entera sin nada usado |
| `laboratorios/piloto_v6/*` | 0.0 | carpeta entera sin nada usado |
| `laboratorios/agua_efecto_referencia/*` | 0.0 | carpeta entera sin nada usado |
| `laboratorios/piloto_ruinas/*` | 0.0 | carpeta entera sin nada usado |
| `herramientas/cabana_kit/*` | 0.0 | carpeta entera sin nada usado |
| `laboratorios/norn_poc/*` | 0.0 | carpeta entera sin nada usado |
| `laboratorios/piloto_v8/*` | 0.0 | carpeta entera sin nada usado |
| `laboratorios/valle/*` | 0.0 | carpeta entera sin nada usado |
| `herramientas/generador_mapas/modulos/*` | 0.0 | carpeta entera sin nada usado |
| `laboratorios/revision_animaciones/*` | 0.0 | carpeta entera sin nada usado |
| `laboratorios/santuario/*` | 0.0 | carpeta entera sin nada usado |
| `laboratorios/fisicas/*` | 0.0 | carpeta entera sin nada usado |
| `laboratorios/elementos_integrados/*` | 0.0 | carpeta entera sin nada usado |
| `laboratorios/alquimista/*` | 0.0 | carpeta entera sin nada usado |
| `laboratorios/piloto_v9/*` | 0.0 | carpeta entera sin nada usado |
| `laboratorios/piloto_v5/*` | 0.0 | carpeta entera sin nada usado |
| `laboratorios/carcel_v4/*` | 0.0 | carpeta entera sin nada usado |
| `laboratorios/carcel_sutil/*` | 0.0 | carpeta entera sin nada usado |
| `arte/fantasy_env/materiales/*` | 0.0 | carpeta entera sin nada usado |
| `herramientas/datos_pruebas/*` | 0.0 | carpeta entera sin nada usado |
| `laboratorios/lab_alturas/*` | 0.0 | carpeta entera sin nada usado |
| `laboratorios/carcel_altar/*` | 0.0 | carpeta entera sin nada usado |
| `herramientas/generador_mapas/bases_ruinas/*` | 0.0 | carpeta entera sin nada usado |
| `laboratorios/carcel_runa/*` | 0.0 | carpeta entera sin nada usado |
| `laboratorios/carcel_luz/*` | 0.0 | carpeta entera sin nada usado |
| `laboratorios/vfx_referencias/*` | 0.0 | carpeta entera sin nada usado |
| `herramientas/generador_mapas/esqueletos/*` | 0.0 | carpeta entera sin nada usado |

### Dudosas (no se aplican por defecto)

| Patrón | MB | Por qué es dudosa |
|---|---:|---|
| `presentacion/canouro_mandibula.res` | 26.7 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/variantes_ingredientes_2026-12-01/*` | 12.4 | carpeta entera sin nada usado; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/golem_piedra_0.jpg` | 6.3 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/golem_piedra_cuerpo_golem_piedra_0.png` | 6.3 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/golem_piedra_rig_golem_piedra_0.png` | 6.3 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/nucleo_golem_golem_piedra_0.png` | 6.3 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/inquisidor_Image_0.jpg` | 6.1 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/goblin_chaman_0.jpg` | 6.0 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/baston_chaman_0.jpg` | 5.8 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/goblin_chaman_2.jpg` | 5.7 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/lostcave/texturas/M_Atlas_3_natural.res` | 5.6 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/meshy/piezas/bosque_tile_2.jpg` | 5.6 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/meshy/piezas/lamina_1_2.jpg` | 5.6 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/meshy/piezas/praderas_2.jpg` | 5.6 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/meshy/piezas/seto_seco_2.jpg` | 5.6 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `mundo/datos_nivel/Meshy_AI_Wolfwood_Ranger_biped_Animation_Idle_8_withSkin_Image_2.jpg` | 5.6 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `mundo/datos_nivel/Meshy_AI_Wolfwood_Ranger_biped_Animation_Stand_Talking_Angry_withSkin_Image_2.jpg` | 5.6 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/baston_chaman_2.jpg` | 5.3 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/golem_piedra_2.jpg` | 5.2 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/jugadora_base_BakedMaterial_albedo.png` | 5.1 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/jugadora_intermedia_encaje_Image_0.jpg` | 5.0 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/ropa_int_teja_Image_0.jpg` | 5.0 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/meshy/fisica/engranajes_color.jpg` | 4.6 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/golem_piedra_cuerpo_golem_piedra_2.png` | 4.6 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/golem_piedra_rig_golem_piedra_2.png` | 4.6 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/nucleo_golem_golem_piedra_2.png` | 4.6 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/barda_piedra_grietas_Image_0.jpg` | 4.5 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/barda_piedra_Image_0.jpg` | 4.5 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/inquisidor_Image_2.jpg` | 4.3 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/golem_piedra_1.jpg` | 4.3 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/stylescape/texturas/ruinas_panel_D.res` | 4.2 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/stylescape/texturas/ruinas_panel_N.res` | 4.2 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/stylescape/texturas/T_StoneRuins_D_beige.res` | 4.2 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/stylescape/texturas/T_WallTrim_Dmg_D_beige.res` | 4.2 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/stylescape/texturas/T_WallTrim_NoMoss_D_beige.res` | 4.2 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/stylescape/texturas/T_WallTrim_NoMoss_D_losa.res` | 4.2 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/meshy/activador_agua/piezas/surco_puente_acueducto_v2_color.jpg` | 4.2 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/meshy/activador_agua/piezas/flotador_cueva_taller_normal.jpg` | 4.0 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/meshy/fisica/engranajes_normal.png` | 3.9 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/inquisidor_Image_1.jpg` | 3.8 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/goblin_chaman_1.jpg` | 3.8 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/meshy/activador_agua/piezas/clepsidra_logica_color.jpg` | 3.8 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/meshy/activador_agua/piezas/pasador_logica_color.jpg` | 3.8 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/equipo/cruz_santa_Image_0.jpg` | 3.7 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/equipo/vela_santa_Image_0.jpg` | 3.7 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/pedro_chosco_Image_0.png` | 3.6 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/meshy/trampas/piezas/bloque_encaje_Image_0.jpg` | 3.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/meshy/trampas/piezas/mango_horquilla_Image_0.jpg` | 3.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/meshy/trampas/piezas/poste_brazo_Image_0.jpg` | 3.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/moura_viajera_Image_0.png` | 3.3 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/meshy/activador_agua/piezas/surco_t_acueducto_color.jpg` | 3.2 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/golem_piedra_cuerpo_golem_piedra_1.png` | 3.2 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/golem_piedra_rig_golem_piedra_1.png` | 3.2 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/nucleo_golem_golem_piedra_1.png` | 3.2 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/baston_chaman_1.jpg` | 3.0 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/meshy/activador_agua/piezas/surco_puente_acueducto_v2_normal.jpg` | 3.0 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/sh_assets/atrezo/sh_planta_c2_PlantB_MergedBake_Bake1_PBR_Diffuse.png` | 2.9 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/sh_assets/atrezo/sh_planta_c5_PlantB_MergedBake_Bake1_PBR_Diffuse.png` | 2.9 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/sh_assets/atrezo/sh_planta_c6_PlantB_MergedBake_Bake1_PBR_Diffuse.png` | 2.9 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/meshy/piezas/bosque_tile_0.jpg` | 2.8 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/meshy/piezas/bosque_tile_1.jpg` | 2.8 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/meshy/piezas/lamina_1_0.jpg` | 2.8 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/meshy/piezas/lamina_1_1.jpg` | 2.8 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/meshy/piezas/praderas_0.jpg` | 2.8 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/meshy/piezas/praderas_1.jpg` | 2.8 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/meshy/piezas/ruinas_agua_0.jpg` | 2.8 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `mundo/datos_nivel/Meshy_AI_Wolfwood_Ranger_biped_Animation_Idle_8_withSkin_Image_0.jpg` | 2.8 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `mundo/datos_nivel/Meshy_AI_Wolfwood_Ranger_biped_Animation_Idle_8_withSkin_Image_1.jpg` | 2.8 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `mundo/datos_nivel/Meshy_AI_Wolfwood_Ranger_biped_Animation_Stand_Talking_Angry_withSkin_Image_0.jpg` | 2.8 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `mundo/datos_nivel/Meshy_AI_Wolfwood_Ranger_biped_Animation_Stand_Talking_Angry_withSkin_Image_1.jpg` | 2.8 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/meshy/activador_agua/piezas/clepsidra_logica_normal.jpg` | 2.8 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/meshy/activador_agua/piezas/pasador_logica_normal.jpg` | 2.8 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/meshy/activador_agua/piezas/surco_t_acueducto_normal.jpg` | 2.8 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/fantasma_elfo_0.png` | 2.7 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/santa_compana_0.png` | 2.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/meshy/trampas/piezas/bloque_prensa_Image_0.jpg` | 2.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/meshy/trampas/piezas/pilar_guia_Image_0.jpg` | 2.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/meshy/trampas/piezas/placa_pinchos_Ancient_Stone_Relics_textura.jpg` | 2.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/meshy/trampas/piezas/poste_muescas_Image_0.jpg` | 2.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/meshy/trampas/piezas/balsa_Image_0.jpg` | 2.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/meshy/trampas/piezas/pincho_Image_0.jpg` | 2.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/meshy/trampas/piezas/placa_pinchos_Image_0.jpg` | 2.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `audio/fs_paginas_bucle.mp3` | 2.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/reliquias_0.png` | 2.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/woodland_wanderer_v1.glb` | 2.3 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/piezas/variantes_setas/*` | 2.1 | carpeta entera sin nada usado; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/meshy/activador_agua/piezas/flotador_cueva_flotador_pomez.jpg` | 2.0 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `presentacion/vfx/atlas/*` | 2.0 | carpeta entera sin nada usado; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/jugadora_intermedia_encaje_Image_1.jpg` | 1.9 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/ropa_int_teja_Image_1.jpg` | 1.9 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `assets/vfx/lelu_noise/T_smoke41_flipbook.png` | 1.9 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/ropa_tunica_lobo_Image_0.jpg` | 1.8 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/jugadora_intermedia_encaje_Image_2.jpg` | 1.8 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/ropa_int_teja_Image_2.jpg` | 1.8 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/benvito_Image_0.jpg` | 1.7 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/emberstride.glb` | 1.6 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/goblin_chaman_rig_Image_0.jpg` | 1.6 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/meshy/fisica/engranajes_metallic-engranajes_roughness.png` | 1.6 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/meshy/piezas/pocion_alq_1_0.png` | 1.6 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/meshy/piezas/pocion_alq_2_0.png` | 1.5 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/golem_piedra_rig_golem_piedra_0.jpg` | 1.5 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/lince_gato.glb` | 1.5 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/santa_compana_rig_Image_0.jpg` | 1.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/equipo/daga_1.jpg` | 1.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/equipo/grimorio_2_2.jpg` | 1.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/equipo/grimorio_3_2.jpg` | 1.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/lostcave/texturas/T_Arch_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/lostcave/texturas/T_Atlas_2_BC.png` | 1.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/lostcave/texturas/T_Atlas_2_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/lostcave/texturas/T_Atlas_3_BC.png` | 1.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/lostcave/texturas/T_Atlas_3_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/lostcave/texturas/T_Bark_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/lostcave/texturas/T_FlatPlatform_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/lostcave/texturas/T_GlowingCrack_a_BC.png` | 1.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/lostcave/texturas/T_GlowingCrack_a_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/lostcave/texturas/T_GlowingDots_BC.png` | 1.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/lostcave/texturas/T_GlowingDots_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/lostcave/texturas/T_LargeArch_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/lostcave/texturas/T_LargeWall_Macro_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/lostcave/texturas/T_LW_b_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/lostcave/texturas/T_PortalBlocks_BC.png` | 1.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/lostcave/texturas/T_PortalBlocks_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/lostcave/texturas/T_ShrineArch_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/lostcave/texturas/T_Stalagmite_b_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/lostcave/texturas/T_Symbol_a_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/lostcave/texturas/T_Symbol_c_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/lostcave/texturas/T_Symbol_d_BC.png` | 1.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/lostcave/texturas/T_Symbol_d_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/lostcave/texturas/T_Table_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/lostcave/texturas/T_TotemStone_b_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/lostcave/texturas/T_Tunnel_A_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/meshy/piezas/hojas_monton_1.jpg` | 1.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/meshy/piezas/roca_hueca_1.jpg` | 1.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/meshy/piezas/ruinas_agua_1.jpg` | 1.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/meshy/piezas/tocon_seco_1.jpg` | 1.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/meshy/piezas/tronco_1.jpg` | 1.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/meshy/piezas/valla_lianas_1.jpg` | 1.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/alchemist_elf_Image_2.jpg` | 1.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/bookseller_chibi_Image_2.jpg` | 1.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/canouro_1.jpg` | 1.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/emberstride_2.jpg` | 1.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/gato_guardabosques_Image_2.jpg` | 1.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/grandmaster_Image_2.jpg` | 1.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/jugadora_base_BakedMaterial_normal.jpg` | 1.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/lince_gato_2.jpg` | 1.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/loberno_1.jpg` | 1.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/ranger_human_Image_2.jpg` | 1.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/woodland_wanderer_normal.jpg` | 1.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/woodland_wanderer_v1_normal.jpg` | 1.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/stylescape/texturas/T_Wood_N.png` | 1.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/ropa_piernas_ropa_albedo.jpg` | 1.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/meshy/piezas/troncos_apilados_1.jpg` | 1.4 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/ropa_int_capa_larga_CapaLarga_albedo.jpg` | 1.3 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/ropa_int_capa_larga_ropa_albedo.jpg` | 1.3 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/fantasma_elfo_rig_Image_0.jpg` | 1.2 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/ropa_int_tunica_campana_ropa_albedo.jpg` | 1.2 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/iconos/fuente/*` | 1.2 | carpeta entera sin nada usado; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/golem_piedra_rig_golem_piedra_1.jpg` | 1.2 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/sh_assets/atrezo/sh_hierba_2_PlantB_MergedBake_Bake1_PBR_PackedTex_sml.png` | 1.2 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/goblin_chaman_rig_Image_1.jpg` | 1.2 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/ropa_int_chaleco_rojo_ropa_albedo.jpg` | 1.1 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/sh_assets/atrezo/sh_enredadera_PlantA_MergedBake_Bake1_PBR_Diffuse_small.png` | 1.1 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/sh_assets/atrezo/sh_matojo_PlantA_MergedBake_Bake1_PBR_Diffuse_small.png` | 1.1 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/ropa_int_teja_Teja_bordada.png` | 1.1 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/meshy/activador_agua/piezas/columna_bosque_tablas_bosque.jpg` | 1.0 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/meshy/activador_agua/piezas/surco_codo_bosque_tablas_bosque.jpg` | 1.0 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/meshy/activador_agua/piezas/surco_recto_bosque_tablas_bosque.jpg` | 1.0 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/santa_compana.glb` | 1.0 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/modelos/fantasma_elfo.glb` | 1.0 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |
| `arte/sh_assets/atrezo/sh_veleta_sh_veleta_normal.png` | 1.0 | archivo suelto en una carpeta con cosas usadas; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |

(233 patrones dudosos de menos de 1 MB no se listan aquí; están en `docs/recorte_demo/exclusiones.txt`.)

## Cargas por nombre que no se pueden resolver (revisar a mano)

Carpetas anchas (de un solo nivel o la raíz): no se puede saber qué piezas piden. Ningún archivo se da por firme-excluible por culpa de ellas más allá de lo que sus nombres evidencian.

- `res://audio/…` en `res://nucleo/sfx.gd`, `res://nucleo/sfx_3d.gd`
- `res://nucleo/…_rune.tres` en `res://objetos/guardian_barrera_3d.gd`, `res://objetos/trampa_pared_3d.gd`, `res://laboratorios/lab_recetas_3d.gd`
- `res://arte/….tscn` en `res://escenas/gondemunde.gd`
- `res://presentacion/…` en `res://presentacion/calentador_shaders.gd`
- `res://jugador/…` en `res://presentacion/calentador_shaders.gd`
- `res://enemigos/…` en `res://presentacion/calentador_shaders.gd`
- `res://magia/…` en `res://presentacion/calentador_shaders.gd`
- `res://mundo/…` en `res://presentacion/calentador_shaders.gd`

## Carpetas cargadas por nombre

| Carpeta | Nombre | Quién la carga |
|---|---|---|
| `res://art/ui/glyphs/` | `….png` | `pista_glifo.gd`, `lamina_glifo.gd`, `glifo_comun_vfx.gd` |
| `res://arte/equipo/` | `…` | `equipo_3d.gd`, `grimorio_articulado_3d.gd` |
| `res://arte/fantasy_env/piezas/` | `….tscn` | `prueba_test2.gd`, `brasero_pack.gd` |
| `res://arte/iconos/` | `…` | `objetos.gd` |
| `res://arte/imagenes_arboles/` | `…` | `arte_bosque.gd` |
| `res://arte/lostcave/piezas/` | `…` | `puzle.gd`, `hornear_nivel.gd`, `muestrario_piezas_3d.gd` |
| `res://arte/lostcave/piezas/` | `….tscn` | `interior_torre.gd` |
| `res://arte/lostcave/texturas/` | `…` | `cueva_suelo_lab.gd` |
| `res://arte/meshy/activador_agua/piezas/` | `…` | `acueducto_meshy.gd` |
| `res://arte/meshy/activadores/piezas/` | `….glb` | `pulsador_3d.gd` |
| `res://arte/meshy/blender_interacciones/` | `…_fragmentos.glb` | `rompible_3d.gd` |
| `res://arte/meshy/blender_interacciones/` | `…` | `estados_blender_3d.gd` |
| `res://arte/meshy/fisica/` | `…` | `torno_marchas_3d.gd` |
| `res://arte/meshy/fuego/` | `…` | `pieza_fuego_3d.gd` |
| `res://arte/meshy/piezas/` | `valla_….res` | `monte_sumicio_maqueta.gd`, `empalizada_sumicio.gd` |
| `res://arte/meshy/piezas/` | `….glb` | `vestido_santuario.gd`, `prueba_test2.gd`, `gondemunde.gd` |
| `res://arte/meshy/piezas/` | `…` | `pieza_3d.gd`, `tierra.gd`, `lecho_rio_3d.gd` |
| `res://arte/meshy/piezas/` | `piedra_est_magma_….glb` | `arte_entorno_3d.gd`, `impacto_magma_toy.gd` |
| `res://arte/meshy/puzle/` | `…` | `pieza_puzle_3d.gd` |
| `res://arte/meshy/trampas/piezas/` | `….glb` | `trampa_mecanica_ruinas.gd` |
| `res://arte/meshy/trampas/piezas/` | `…` | `assets_conjuntos.gd` |
| `res://arte/modelos/` | `….glb` | `pt_canouro_jefe.gd`, `pieza_3d.gd`, `pj_3d.gd` |
| `res://arte/modelos/` | `…` | `prueba_test2.gd`, `ropa_3d.gd`, `equipo_3d.gd` |
| `res://arte/modelos/` | `barda_….glb` | `verraco_3d.gd` |
| `res://arte/modelos/` | `barda_…_grietas.glb` | `verraco_3d.gd` |
| `res://arte/piezas/` | `….tscn` | `puzle.gd`, `prueba_test2.gd`, `compuerta_3d.gd` |
| `res://arte/piezas/` | `…` | `puzle.gd`, `hornear_nivel.gd`, `muestrario_piezas_3d.gd` |
| `res://arte/piezas/` | `piedra_est_musgo_….tscn` | `puente_raices_3d.gd` |
| `res://arte/piloto_v3/` | `…` | `pared_altura_3d.gd` |
| `res://arte/pure_nature/juego/` | `…` | `tabla_decorado_bioma.gd`, `piloto_cueva_v3.gd`, `piloto_cueva_v2.gd` |
| `res://arte/pure_nature/piezas/` | `….tscn` | `prueba_test2.gd` |
| `res://arte/pure_nature/piezas/` | `…` | `hornear_nivel.gd`, `piloto_cueva_v4.gd`, `piloto_cueva_v3.gd` |
| `res://arte/rockform/` | `….glb` | `tierra_toy.gd` |
| `res://arte/sh_assets/atrezo/` | `….glb` | `prueba_test2.gd`, `pueblo_modular.gd` |
| `res://arte/sh_assets/atrezo/` | `sh_….glb` | `monte_sumicio_corrales.gd`, `monte_sumicio_oficios.gd`, `pueblo_modular.gd` |
| `res://arte/sh_assets/atrezo/` | `…` | `monte_sumicio_atrezo.gd` |
| `res://arte/stylescape/piezas/` | `…` | `puzle.gd`, `hornear_nivel.gd`, `muestrario_piezas_3d.gd` |
| `res://arte/stylescape/piezas/` | `….tscn` | `conjuntos_pueblo.gd` |
| `res://arte/stylescape/texturas/` | `…` | `prueba_test2.gd` |
| `res://arte/stylescape_hd/piezas/` | `….tscn` | `prueba_test2.gd`, `recolectable_3d.gd` |
| `res://arte/suelo_meshy/` | `…` | `prueba_test2.gd`, `lecho_rio_3d.gd` |
| `res://arte/suelo_meshy/rocas_rio/` | `…` | `ajuste_naturales_3d.gd` |
| `res://assets/vfx/lelu_noise/` | `…` | `fuego_toy.gd`, `rayo_trazos.gd`, `limo_visual_3d.gd` |
| `res://docs/diseno_grimorios/toon/` | `…` | `laminas_grimorio.gd` |
| `res://herramientas/generador_mapas/catalogo/` | `….txt` | `revision_puzles.gd` |
| `res://laboratorios/haz_gas/shaders/` | `…` | `haz_gas_solver.gd` |
| `res://laboratorios/piloto_v7/` | `…` | `estilo_comun.gd` |
| `res://mundo/datos_nivel/` | `…` | `prueba_test2.gd`, `hornear_nivel.gd` |
| `res://mundo/datos_nivel/mapas/` | `….txt` | `zonas_3d.gd`, `estado_zona_3d.gd`, `piloto_cueva_gen.gd` |
| `res://nucleo/datos/` | `…` | `bd.gd` |
| `res://presentacion/elementos/` | `….gdshaderinc` | `acabado_bosque_3d.gd` |
| `res://presentacion/fab_ue/` | `…` | `materiales_ue.gd` |
| `res://presentacion/ui/laminas/` | `…` | `bolsa_ui.gd`, `mano_pluma_2d.gd` |
| `res://presentacion/vfx/` | `…` | `prueba_test2.gd`, `vfx_puzle_3d.gd` |
| `res://presentacion/vfx/toy/` | `…` | `fuego_toy.gd`, `rayo_trazos.gd`, `humo_toy.gd` |
| `res://referencias/norn_elementales/originales/Assets/ThirdParty/Epic Toon FX/Textures/` | `…` | `materiales.gd` |

## Hechizos lanzados al montar cada nivel

- Cueva_Terrafina: salieron 21; no salieron: tierra ["raido"], tierra ["rebote"], tierra ["buscar"]
- Bosque01Prototipo01: salieron 21; no salieron: tierra ["raido"], tierra ["rebote"], tierra ["buscar"]
- BosqueProto02: salieron 21; no salieron: tierra ["raido"], tierra ["rebote"], tierra ["buscar"]
- MonteSumicio: salieron 21; no salieron: tierra ["raido"], tierra ["rebote"], tierra ["buscar"]
- BosqueCabana: salieron 21; no salieron: tierra ["raido"], tierra ["rebote"], tierra ["buscar"]
- PtCanouroJefe: salieron 21; no salieron: tierra ["raido"], tierra ["rebote"], tierra ["buscar"]
- Ruinas_01: salieron 21; no salieron: tierra ["raido"], tierra ["rebote"], tierra ["buscar"]
- TransitoPantano: salieron 21; no salieron: tierra ["raido"], tierra ["rebote"], tierra ["buscar"]

## Rutas escritas en los scripts que no existen (código muerto o carpetas fuera de git)

10 rutas; las 15 primeras: `res://art/ui/grimorio_nivel1.png`, `res://arte/meshy/piezas/nudo_zarcillos_dormido.glb`, `res://arte/meshy/piezas/nudo_zarcillos_vivo.glb`, `res://arte/meshy/piezas/piedra_surco.glb`, `res://arte/meshy/piezas/zarcillos_anclaje.glb`, `res://arte/meshy/piezas/zarcillos_arranque.glb`, `res://arte/meshy/piezas/zarcillos_tramo.glb`, `res://arte/piezas/arbol_muerto.tscn`, `res://arte/stylescape_hd/texturas/StylescapeHD__`, `res://arte/suelo_meshy/hielo_arriba.png`

## Qué no cubre esto

- Es una cuenta sobre archivos de `res://`; no sabe de variantes aleatorias que la ruta pida en otras partidas. Por eso lo que depende de una carga por nombre sin evidencia se marca dudoso.
- Los niveles se montan y se lanzan los hechizos, pero no se juegan: una pieza que solo aparece al resolver un puzle o al vencer a un jefe puede no estar entre las cargadas. La fuente 1 y la 3 la cubren si está en una escena o en un script alcanzable.
- Los packs que no van en git (Lost Cave, Pure Nature, Stylescape…) se pesan tal como están en esta máquina.
- **La build ligera no se ha exportado ni probado.** Hay que exportarla (`tools\preparar_demo.cmd --ligera`), pasar la prueba de humo y jugar la ruta antes de fiarse del recorte.
