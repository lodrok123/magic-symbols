# Kit de la cabaña del guardabosques (12/12/2026)

Pablo generó en Meshy 4 hojas con 3 piezas cada una (`Meshy_AI_*_20261211_texture.glb`, en sus Descargas): los 9 módulos de la casa,
la leñera, la cancela y el castaño. Este es el camino de esas hojas al juego. Todo es escala uniforme y giros: nada se deforma.

| Paso | Comando (desde la raíz del repo) | Qué deja |
|---|---|---|
| 1. Separar | `blender -b --factory-startup -P herramientas/cabana_kit/separar_hojas_meshy.py -- <salida> <carpeta de los .glb>` | `<salida>/piezas.blend`: 12 piezas con el origen en el centro de la base |
| 2. Castaño | `blender -b --factory-startup -P herramientas/cabana_kit/castano_sin_erizos.py -- <salida>/piezas.blend <salida>` | quita los discos amarillos de la copa (las hojas se quedan) |
| 2b. Copa | `blender -b --factory-startup -P herramientas/cabana_kit/castano_copa.py -- <salida>/piezas.blend <carpeta de vistas>` | las hojas pasan al material `castano_hojas` y la capa de hojas se repite cuatro veces (girada, a escala uniforme): copa en cúpula |
| 3. Montar y exportar | `blender -b --factory-startup -P herramientas/cabana_kit/montar_cabana.py -- <salida> 33 arte/cabana_guardabosques/godot` | vistas, `cabana_montada.blend`, un `.gltf` por pieza a escala de juego y `disposicion.json` |
| 4. Piezas de juego | `python herramientas/cabana_kit/piezas_godot.py` | `arte/piezas/cabana_guardabosques.tscn` (la casa, hecha de instancias de los módulos), `lenera_pizarra`, `cancela_madera`, `castano_trasmocho` |
| 5. Importar | `tools\Godot_v4.7.2-stable_win64.exe --headless --path . --import` | |
| 6. El lugar | `python herramientas/cabana_kit/mapa_cabana.py` | `mundo/datos_nivel/mapas/CabanaGuardabosques.txt` (escena `escenas/PruebaCabanaGuardabosques.tscn`) |
| 7. Capturas | `tools\Godot_v4.7.2-stable_win64.exe --path . --script res://herramientas/cabana_kit/captura_cabana.gd` | `docs/conceptos/cabana_guardabosques/juego/*.png` (necesita ventana) |

La casa mide 8,54 u de frente y 3,94 u de fondo; muro de 2,09 u; cumbre a 3,66 u; tejado a 33° (el 33 del paso 3). Para otra casa con el mismo
kit, cambia la disposición en `montar_cabana.py` (los `pon(...)`). Las luces del porche y de la ventana están en `piezas_godot.py`.

Trampas:
- Los `.blend` van en `arte/cabana_guardabosques/blend/`, que lleva `.gdignore`: fuera de ahí Godot intenta importarlos y falla.
- Los objetos que importa Blender desde glTF giran por cuaternión: hay que poner `rotation_mode = 'XYZ'` antes de girarlos.
- Las imágenes de todas las hojas se llaman `Image_0…`: se renombran por hoja (`cg_<hoja>_n`) o se pisan al exportar.
- El tramo de tejado y la cumbrera vienen girados en planta y más estrechos por arriba: se enderezan y se solapan.
- Entre muros queda rendija (cantos redondeados): la tapa la caja oscura `relleno` de dentro de la casa.

## El lugar con el aspecto piloto y la cámara A (12/12/2026, segunda pasada)

La escena `escenas/PruebaCabanaGuardabosques.tscn` usa el guion `laboratorios/piloto_gen/lugar_cabana.gd`, que hereda del aspecto piloto de los
bosques generados (cámara A, luz, suelo, hierba, masa de bosque) y pone lo propio del lugar: patio de losas de pizarra, sendas dibujadas a mano
(`CL_SENDAS`), lajas, charcos, bolos, helechos, robles, el granito musgoso del cierre, el tejado hacia el azul pizarra y el verde de la copa.
Todas sus listas son casillas del mapa. El mapa ha de ser CUADRADO (28 × 28: `mapa_cabana.py` añade filas de masa arriba y abajo).

Trampas de esta pasada:
- Las piezas del mapa las monta el nodo Puzles después del `_ready` de la maqueta: el guion espera a que exista `cab_casa` antes de vestirlas.
- El juego ya da a cada malla del decorado su material (Ocluso3D): para teñir basta `Ocluso3D.poner_color`; no hay BaseMaterial3D que duplicar.
- Las losas del piloto pasan por un filtro de separación (`_losas_colocadas`): para ponerlas juntas hay que vaciarlo antes de cada una.
- El camino del aspecto piloto es el EJE de la banda de casillas `g`: con bandas que cambian de fila sale a trozos. Aquí `_dist_senda` usa trazos propios.
- Un nombre de constante que ya exista en cualquier guion del piloto (CASA, PUENTE, BOLOS…) da error de parseo: las de aquí llevan prefijo `CL_`.
- La «lámina negra» de la orilla: las masas de dosel del piloto (`MasasDeDoselV7`) son discos que solo dan sombra y el sol del agua no los ve. Sobre un río estrecho la sombra tapa las orillas y el agua sigue al sol. Arreglado para todos los bosques con aspecto piloto en `_claro` de `laboratorios/piloto_gen/piloto_arte_gen.gd`: el agua y 5,5 u a cada lado son claro (de paso, los árboles de la masa pegados al agua bajan a mata). Para volver a mirarlo en cualquier escena: `herramientas/cabana_kit/diag_orilla.gd -- <escena> <x> <y> <nombre>`.
- La línea recta de la arena junto al vado: una casilla `R` es piedra para la orilla (perfil «construido»: el agua acaba a escuadra contra ella). En este lugar el vado cuenta como arena (`_tipo_suelo` de `lugar_cabana.gd`) y la piedra la ponen las lajas; así la orilla natural rodea también el vado. En los bosques generados el vado sigue siendo losa con borde recto (regla general del 29/11). Vista cenital para mirarlo: `herramientas/cabana_kit/diag_linea.gd -- <escena> <x> <y> <alto>`.

## Patio y pontella de Meshy

El cruce de este mapa ahora usa dos casillas `b` con agua debajo. El tratamiento de arena de la antigua variante con `R` solo se aplica si se vuelve a colocar un vado.

Para reconstruir las seis piezas, ejecutar desde la raíz con Python y NumPy `python herramientas/cabana_kit/separar_patio.py`. El script lee los dos GLB originales de Downloads y escribe glTF en `arte/cabana_guardabosques/godot/patio`. Los cortes corresponden a las láminas Mossy Stone Slabs y Rustic Autumn Still Life del 12/12/2026. Cada grupo comparte tres mapas de textura. Los pivotes están centrados en la base, incluida la manta. El banco y la tinaja tienen escenas en `arte/piezas`. El resto se monta en `lugar_cabana.gd`.
- La raya tenue de puntos a lo largo del canto de la orilla: la playa del piloto arrancaba justo en el canto y su malla no comparte vértices con la del suelo, así que quedaba una rendija de un píxel. Arreglado para todos los pilotos de bosque (v6 en adelante) en `laboratorios/piloto_v6/orilla_suave.gd`: la playa monta 7 cm sobre la casilla (`SOLAPE_CANTO`; 0 = como antes). La orilla del juego (`presentacion/orilla_natural_3d.gd`) no se ha tocado.

## Más densidad con piezas generadas (12/12)

Pablo: «mira si puedes añadir de los assets generados más cosas para mejorar la densidad de elementos». Todo son piezas de Meshy que ya estaban en `arte/piezas` y no se usaban en este lugar:

- Con cuerpo, como piezas del mapa (`mapa_cabana.py`): pila de piedra (`cuenco_piedra`), carro con fardos, tocón hueco, tocón con roca, arbusto de bayas, arbusto de flores, un sauce en la orilla y dos abedules amarillos.
- Sin cuerpo, desde el guion (`MAS_VIDA` en `lugar_cabana.gd`, 144 piezas): leña apilada, dos colmenas, jarrones, troncos musgosos, hojarasca y erizos bajo el castaño, ramas, setas, flores y matas al pie del cierre y de las sendas, cantos, y nenúfares y juncos en el arroyo. Van con sus materiales, a escala uniforme; lo menudo se pone en corros de tres (`EN_CORRO`).
- Para añadir o quitar: una línea en `MAS_VIDA` (pieza, casilla, medida, qué mide, fijo). Lo que no es «fijo» se descarta solo si cae en senda o agua.
- Sin usar todavía: `berrocal_lejano` (es un fondo lejano; desde la cámara A lo tapa el dosel).

## Árboles de la masa: hoja grande (12/12)

Pablo: «mira si podemos tener árboles distintos, algo que encajen con un estilo estilizado» → comparativa de tres juegos → «Sí, hoja grande».

- Los árboles de la masa de este lugar son los generados con Meshy (`arbol_redondo`, `arbol_redondo_2`, `arbol_viejo`), de hoja grande como el castaño, en vez de las copas de bola del piloto V7. Lo hace `_v4_pieza` de `lugar_cabana.gd` (`arboles_lugar = 1`).
- Van agrupados en lotes por el piloto, con el material común del juego (`Ocluso3D.convertir`), la paleta del lugar (`PALETA_ARBOLES`, algo más honda que la del castaño) y viento 0,22. Algo más bajos que una bola (× 0,72) porque abultan más.
- `arboles_lugar = 0` vuelve a las bolas y `2` pone los de Pure Nature. También con la variable de entorno `CABANA_ARBOLES`, para comparar.
- Coste medido con `herramientas/cabana_kit/medir_cabana.gd` (render del viewport, 4 sitios): bolas 41–57 ms de GPU, hoja grande 42–52 ms; +3 millones de triángulos sobre 52 y +500 llamadas. No cambia el coste. Las 144 piezas menudas tampoco (≈1 millón de triángulos).
- El lugar entero ya dibuja unos 52 millones de triángulos por fotograma con el aspecto piloto; eso es anterior a los árboles.
- Muestrario de todos los candidatos: `herramientas/cabana_kit/muestrario_arboles.gd` → `docs/conceptos/cabana_guardabosques/arboles/`. Stylescape, Fantasy Environment y Lost Cave, descartados por realistas o ralos.
