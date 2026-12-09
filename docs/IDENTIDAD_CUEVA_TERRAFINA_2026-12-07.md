# Identidad de la Cueva de Terra Fina: el pasadizo enterrado (propuesta, 7/12/2026)

Pablo (chat, 7/12): «Vamos a darle identidad a la cueva terrafina… que parezca una cueva con un pasadizo enterrado. Revisa el PPTX de terrafina para ver qué podríamos generar para darle un ambiente distinto».

Es una propuesta: no hay nada hecho en el juego. Va sobre el nivel `Cueva_Terrafina` rehecho el 7/12 (pasillo con ramales, 8 puzles). El arte aceptado del piloto V5 sigue siendo la base: suelo claro, roca fría, fuego cálido y agua turquesa.

Láminas del PPTX que lo sostienen: `Documents\magic-symbols\revision_identidad_cueva_2026-12-07\` (el número final es la diapositiva).

## Lo que dice el PPTX

- **Diap. 45:** Mid sale de noche «por los túneles que usan los Mouros Viajeros». La lámina muestra un arco de sillería oscura cubierto de hiedra que da al valle de noche.
- **Diap. 25:** la moura viajera «conoce los túneles y sus caminos». Su túnel es un tubo de roca con anillos de piedra, musgo y agua que cae por la pared.
- **Diap. 15:** los mouros viven bajo tierra, «entre túneles, raíces y cámaras de piedra». Bóvedas de ladrillo, nichos con velas y un rostro dormido de piedra del que cae una cascada.
- **Diap. 14:** las raíces de Giamonios son sus venas. Por ellas corre una savia rojiza luminosa que aflora y gotea en un cuenco.
- **Diap. 16:** talleres de orfebres excavados en la roca: bancos de piedra, cuencos, faroles y joyas de oro.
- **Diap. 17 y 22:** las runas sirven para orientar y para «sanar una grieta en la piedra».
- **Diap. 19:** la puerta de una vivienda-cueva es un túnel en la roca cerrado con un enladrillado.
- **Diap. 34:** de los gatopedros, «cuando el sueño se agita, sus huellas aparecen».

## La idea: tres capas que se leen de un vistazo

La cueva cuenta una historia: los mouros excavaron aquí un pasadizo y lo abandonaron, y la cueva y las raíces de Giamonios se lo han ido tragando.

1. **El pasadizo (obra moura): el camino principal.** Losas, tramos de bóveda de sillería, arcos medio enterrados, escalones que se pierden bajo la tierra y runas talladas. Las salas rectangulares que hace el generador dejan de ser un problema: son las cámaras que excavaron los mouros.
2. **La cueva (roca natural): los ramales.** Roca irregular, sin obra, con musgo, cristales y agua. Si es obra, es el camino; si es roca viva, es un ramal. La jugadora se orienta sin carteles.
3. **Giamonios (raíces y savia): lo que une todo.** Raíces gruesas que rompen bóvedas y losas, con vetas de savia roja que brillan un poco más cerca de los premios. Al final, el rostro dormido.

## Qué añadir, sala por sala

| Sala | Qué la distingue | Con qué |
|---|---|---|
| Boca | Arco de sillería con hiedra, como en la diap. 45. Desde dentro, la boca se ve como un hueco de luz | `ss_wall_arch_01` / `lost_largearch` + hiedra `ss_hangingivy_*` |
| 1 · Vía de la vagoneta | Mina moura: raíles, apeos, faroles colgados. Los mouros eran «un pueblo rico en metales» | Lost Cave: `lost_*rail*`, `lost_supportbeam`, `lost_lantern` (ya probado en la mina del piloto V5) |
| Galería de los gatopedros | **Huellas oníricas**: pisadas de gato que brillan y se apagan y llevan hasta ellos | Nuevo: calca/decal con brillo suave (lila pálido o dorado, no turquesa) |
| 2 · Relé de braseros | Bóveda de ladrillo con nichos de velas apagadas en las paredes | Arcos `ss_wall_archdetail_*` + velas de Lost Cave |
| 3 · Dos braseros | Taller de orfebres abandonado: bancos de piedra, cuencos, estante de herramientas, alguna moneda | `lost_table`, `lost_toolshelf`, cuencos, `fe_coin*` |
| 4 · Cristal dormido | La roca viva le gana a la obra: una bóveda partida por cristales | `lost_crystal_blue_*` en una grieta de `ss_wall_*` |
| Cofre de la línea | **Hito del nivel: rostro dormido de Giamonios** tallado en la pared, con una cascada fina que sale de la boca y cae a una poza, y raíces con savia alrededor del cofre | Nuevo: el rostro (Meshy o Blender). Cascada `SM_Waterfall_*` de Lost Cave |
| Sala de la salida | Las raíces que rebrotan cierran la salida (puzle ya diseñado). Al otro lado entra luz de día verdosa del bosque | `muro_fuego_raices` + luz de la boca |
| 7 · Ramal de la savia | Raíz-vena grande con savia goteando a un cuenco, como en la diap. 14: el premio es un fragmento de savia | Nuevo: raíz con vetas emisivas `#A3242E` y oro apagado `#D9A55B` |
| 6 · Muro hueco | Detrás del muro, un escritorio de escriba tapiado: tablillas rúnicas, libros, velas. Allí está la hoja del grimorio | Muro enladrillado (diap. 19) + `lost_calca_symbol_*`, libros y velas de Lost Cave |
| 5 y 8 · otros ramales | Cueva natural pura: musgo, setas, charcas | Lo del piloto V5 |

## Qué hay ya y qué habría que generar

**Ya está en los packs** (solo hay que colocarlo):
- Arcos y bóvedas: `ss_wall_arch_01`, `ss_wall_archdetail_01..04`, `lost_arch`, `lost_largearch`, `lost_shrinearch`, `lost_minearch`, `lost_tunnel`, `lost_tunnel_a`.
- Columnas y pilares rotos: `ss_pillar_01_dmg`, `lost_stonecolumn_a/b`, `columna_agrietada`.
- Mina: raíles, vagonetas, apeos y faroles de Lost Cave.
- Runas pintadas: `lost_calca_symbol_a..d`.
- Cristales rojos `lost_crystal_red_*`: podrían ser savia cristalizada (comprobar que no se confundan con fuego).
- Cascada de Lost Cave (`SM_Waterfall_Top/Main/Bottom_*`). Aún no tiene pieza `lost_`: habría que convertirla.
- Hiedra, raíces y escombro: `ss_hangingivy_*`, `lost_root_*`, `ss_rubble_*`.

**Habría que generarlo:**
1. **Rostro dormido de Giamonios** para la pared, de 3 a 4 casillas, piedra con musgo y ojos cerrados. Es lo que más identidad da y solo hace falta uno.
2. **Tramo de pasadizo semienterrado**: bóveda de sillería de una casilla con el suelo de tierra que la cubre hasta media altura, en tres variantes (entera, rota, tragada por una raíz). Es la pieza que dice «pasadizo enterrado».
3. **Raíz-vena con savia**: raíz gruesa con vetas emisivas que laten despacio. Se puede hacer con un shader sobre `lost_root_*` o `pn_fantasyforest_bigroots_*`, sin modelo nuevo.
4. **Huellas oníricas** de gatopedro (decal animado).
5. **Tapiado de vivienda-cueva**: arco de roca cerrado con ladrillo (diap. 19). Sirve para el muro hueco y como adorno de puertas tapiadas en el camino.
6. **Tablillas rúnicas** sueltas (atrezo pequeño).

**Ambiente, sin modelos:**
- Motas doradas lentas en las cámaras mouras, como las hadas de la diap. 15. En los ramales, las motas turquesa del piloto.
- Eco en el pasadizo: ya hay una tarjeta en «Ideas y aparcado» (sonido de eco en cueva y ruinas).
- Goteo de agua por las bóvedas rotas.

## Lo que choca con decisiones anteriores

- **Color de la savia.** La regla que propuse en el piloto V1 decía «lo cálido es solo fuego», pero nunca la confirmaste. La savia es roja y luminosa por guion. Propuesta: rojo granate apagado con vetas de oro (los colores de la savia del 24/11), con un latido lento y sin chispas ni llamas, para que no se lea como fuego.
- **Cámara fija.** El rostro y la cascada tienen que leerse desde la cámara de siempre: el rostro va en una pared norte, mirando a cámara.
- **Assets sin deformar.** Los arcos «enterrados» se hunden en el suelo, no se aplastan.

## Orden que recomiendo

1. Una sala de muestra: el cofre de la línea con el rostro, la cascada y las raíces con savia, más un tramo de pasadizo enterrado. Se ve si la idea funciona antes de vestir todo el nivel.
2. Si te gusta: generar el tramo de pasadizo y las raíces con savia, y meter en el generador la regla «camino = obra, ramal = roca».
3. Después, los detalles de cada sala (taller, nichos, huellas, tapiado).


## Sala de muestra (montada el 7/12/2026)

La sala del cofre de la línea del nivel real `Cueva_Terrafina` (casillas 61-68 × 14-17), vestida encima del mapa sin cambiarlo.

- **Abrir:** `tools\probar_muestra_identidad_cueva.cmd` (escena `laboratorios/identidad_cueva/MuestraIdentidadCueva.tscn`). Empieza dentro de la sala.
- **Teclas:** Ctrl+F2 pone y quita la muestra para comparar; Ctrl+F3 vuelve a la sala; Ctrl+F1 piloto/base.
- **Capturas:** `docs/capturas/identidad_cueva_2026-12-07/` (cada vista con `_muestra` y `_sin`). Las saca `herramientas/captura_muestra_identidad_cueva.gd -- medir`.

**Lo único generado:** el rostro dormido de Giamonios (Meshy «Mossbeard Mountain»). Meshy ya solo da FBX. `arte/identidad_cueva/convertir_rostro.py` (Blender) lo pasa a `rostro_giamonios.glb`: 7 u de ancho y 32 435 triángulos.

**Todo lo demás es de los packs:**

| Pieza | Para qué |
|---|---|
| `lost_minearch` | arco de sillería en las puertas norte y oeste |
| `ss_hangingivy_02` | hiedra colgando del arco norte |
| `lost_shrinearch` + montículos de tierra | arco enterrado hasta la mitad, en la pared norte |
| `lost_smallroot_a/c` | raíces colgantes con savia |
| `lost_standinglantern` | farol con luz cálida |
| `lost_stair_d` de pie | muro de piedra seca a la derecha del rostro |
| `lost_flatstone_a/b` | enlosado roto por toda la sala |
| `lost_totemstone_b` | piedra tallada en espiral junto a la pila |
| `lost_stonearray_c` | piedras sueltas |

**Agua:** el chorro baja de la barba a una pila redonda. Usa el agua aprobada (`AcueductoMeshy.material_agua`).

**Savia:** `laboratorios/identidad_cueva/savia_venas.gdshader`. Son vetas granate con motas de oro y un latido lento, sobre la barba del rostro y en las raíces. Es la opción A de la pregunta del color de la savia, que sigue abierta.

**Motas doradas:** 60, flotando por la sala.

**Coste:** 4,54 ms de GPU con la muestra y 3,80 ms sin ella, en la vista de la sala.

**Límites:**
- Sin jugar a mano.
- La luz es la del piloto V1, así que la sala queda más fría y oscura que el concepto.
- Las colisiones son cajas y cilindros sencillos.
- Las teclas Ctrl+1..7 de la regla de luz apuntan a otro mapa.


## Piedra cálida (7/12/2026)

Pablo: «que la cueva de terrafina tenga el color de piedra de la cara, un gris más cálido».

**El color.** La piedra del rostro mide #918574: es la mediana de los píxeles de piedra de su textura, sin contar el musgo. Antes, la cueva era gris azulada (suelo, #484c50) y gris verdosa (muros del kit, #5b5d5b).

**Cómo funciona.** El módulo `presentacion/tinte_piedra_3d.gd` mide el color medio de cada textura de piedra y le da una ganancia por canal. La ganancia lleva su tono al de la cara sin cambiar la luminancia, así que la cueva no se aclara. Se aplica a:
- muros, esquinas, estalagmitas y rocas del shader común (uniform `color`);
- las piezas de Lost Cave sin convertir (el material se duplica, porque el `.tres` es compartido);
- el suelo (`tinte_piedra`, nuevo en el shader del suelo, y los tintes de cada capa de roca).

Qué cuenta como piedra lo decide el nombre de la textura. Los cristales, lo que emite luz y las piezas de puzle no se tocan.

**Dónde está encendido.** `piedra_calida = 1.0` en `escenas/PruebaCueva_Terrafina.tscn` (el nivel) y en la sala de muestra. Con 0 o sin la propiedad, todo queda como siempre; el resto de niveles no cambia.

**Resultado medido en pantalla.**

| | Tono | Saturación |
|---|---|---|
| Suelo, antes | 45° | 0,10 |
| Suelo, después | 35° | 0,32 |
| Cara dentro del juego | 31° | 0,29 |

**Capturas:** `docs/capturas/piedra_calida_2026-12-07/` (`_antes` / `_despues`, con `herramientas/captura_piedra_calida.gd`) y la muestra en `docs/capturas/identidad_cueva_2026-12-07/`.

**Límite.** Los muros que solo reciben la luz ambiente de la cueva siguen viéndose azul marino. Ese tono lo pone la luz azulada, no la piedra. Para que también se lean cálidos habría que templar la luz ambiente de Terra Fina.


## Sala de muestra: colocación como el concepto (7/12/2026)

Pablo: «Revisa la colocación, fíjate en la muestra» (con su concepto).

**Cómo queda la sala:**
- Rostro centrado en la pared del fondo (x 149,5), con la pila justo debajo y un rebose corto hacia delante.
- A la derecha, el arco enterrado con su tapón de tierra, raíces con savia y una luz templada baja.
- El cofre legendario de la línea, delante del arco enterrado.
- A la izquierda, el arco de sillería con hiedra, un farol colgado en la jamba (`lost_lantern`) y el lienzo de sillares hasta el rostro.
- El cofre pequeño, junto al lienzo.
- El enlosado, en corro alrededor de la pila; hacia las paredes, tierra.
- Quitados: el farol de pie y la piedra tallada en espiral, que no están en el concepto.

**Cofres.** Son los del mapa (`CofrePuzle`, que se abre por la distancia a su posición). Solo se mueven en la muestra; Ctrl+F2 los devuelve a su casilla. El mapa no se toca.

**Coste.** Sin diferencia que se pueda medir: 5,54 ms de GPU con la muestra frente a 5,49 sin ella.

**Límites:**
- Las losas de Lost Cave son alargadas e irregulares. Juntas se solapan en manchas, así que quedan con juntas de tierra y el suelo no llega a ser el enlosado continuo del concepto.
- No he abierto los cofres en su nuevo sitio.
