# Playtest de los puzles del catálogo (24/11/2026)

Niveles de prueba hechos con el generador (`herramientas/generar_playtest_puzles.gd`), uno por grupo de puzles. Cada puzle va en su sala, en ORDEN
desde el inicio, con un rótulo al entrar («3 · Vagoneta por la curva»); los que no tienen premio propio llevan un cofre común que aparece
al resolverlos. Sin enemigos ni nada más que los puzles. Se abren con el generador («Abrir mapa generado») o directamente (comandos abajo).

**Para no buscar las salas:** a la derecha de la pantalla sale la lista de salas del nivel (▶ = en la que estás). **Alt + número** (o el número del
teclado numérico) te lleva a la entrada de esa sala (`escenas/atajos_playtest.gd`). Alt + número también cambia de página del libro: no estorba.

**Cómo se valida:** Pablo los juega y dice, por puzle, *aceptado* o *ajustes* (y qué). Claude lo apunta en su `.txt` (`; validacion`, `; nota_playtest`)
y en la hoja maestra (pestaña Puzzles, filas `cat_<id>`). En el generador, el estado sale delante de cada puzle (○ pendiente · ✎ ajustes · ✔ aceptado ·
✖ rechazado) y la casilla **«Solo puzles aceptados»** (pestaña Mapa) hace que en los mapas oficiales solo se repartan los aceptados.

## PtFuego · Fuego

Kit «demo». Abrir:
```
E:\magic-symbols\tools\Godot_v4.7.2-stable_win64.exe --path E:\magic-symbols res://escenas/PruebaPtFuego.tscn
```

| Orden | Sala | Puzle | Necesita | Estado |
|---|---|---|---|---|
| 1 | 2 | **Dos braseros que abren** (`braseros_puerta`) | fuego + flecha | aceptado |
| 2 | 3 | **Tres braseros y un cofre** (`braseros_premio`) | fuego + flecha | aceptado |
| 3 | 4 | **Relé de braseros** (`rele_braseros`) | fuego + flecha | aceptado |
| 4 | 7 | **Contrafuego: setos y barril** (`contrafuego`) | fuego + flecha | aceptado |
| 5 | 6 | **Voladura: barril contra el muro** (`barril_muro`) | fuego + flecha | aceptado |
| 6 | 5 | **Cristal dormido y receptor de fuego** (`cristal_receptor`) | fuego + flecha | aceptado |

## PtVagonetas · Vagonetas

Kit «demo». Abrir:
```
E:\magic-symbols\tools\Godot_v4.7.2-stable_win64.exe --path E:\magic-symbols res://escenas/PruebaPtVagonetas.tscn
```

| Orden | Sala | Puzle | Necesita | Estado |
|---|---|---|---|---|
| 1 | 1 | **Vagoneta a la placa (a mano)** (`vagoneta_pista`) | empujar | aceptado |
| 2 | 5 | **Vagoneta por la curva (a mano)** (`vagoneta_curva`) | empujar | pendiente |
| 3 | 3 | **Vagoneta lanzada contra el muro (mecanismo)** (`vagoneta_boton`) | fuego + flecha, o agua + flecha, o tierra + flecha | aceptado |
| 4 | 4 | **Vagoneta y aguja: elige el ramal (mecanismo)** (`vagoneta_aguja`) | fuego + flecha, o agua + flecha, o tierra + flecha | aceptado |

## PtAguaTierra · Agua y tierra

Kit «demo». Abrir:
```
E:\magic-symbols\tools\Godot_v4.7.2-stable_win64.exe --path E:\magic-symbols res://escenas/PruebaPtAguaTierra.tscn
```

| Orden | Sala | Puzle | Necesita | Estado |
|---|---|---|---|---|
| 1 | 1 | **Riega la placa** (`riega_pulsador`) | agua + flecha | pendiente |
| 2 | 2 | **Río de lava** (`rio_lava`) | agua + flecha, o hielo + flecha | pendiente |
| 3 | 3 | **Puente plegado: agua o fuego** (`puente_cuerda`) | agua + flecha, o fuego + flecha | pendiente |
| 4 | 4 | **Escondite tras el muro agrietado** (`escondite_muro`) | tierra + flecha | pendiente |
| 5 | 7 | **Bloque de hielo en la pista** (`hielo_pista`) | tierra + linea | pendiente |
| 6 | 5 | **Balanza: dos rocas y un bloque de tierra** (`balanza_rocas`) | tierra | ajustes |
| 7 | 9 | **Presa: el barril rompe el muro del agua** (`presa_barril`) | fuego + flecha | ajustes |

## PtEmpujePulso · Empuje y pulso

Kit «demo». Abrir:
```
E:\magic-symbols\tools\Godot_v4.7.2-stable_win64.exe --path E:\magic-symbols res://escenas/PruebaPtEmpujePulso.tscn
```

| Orden | Sala | Puzle | Necesita | Estado |
|---|---|---|---|---|
| 1 | 1 | **Bloque de piedra en la pista** (`piedra_pista`) | empujar | pendiente |
| 2 | 5 | **Peso de la piedra (cofre)** (`piedra_premio`) | empujar | pendiente |
| 3 | 4 | **Pared hueca y nicho (ᚱ)** (`pared_hueca_nicho`) | fuego + raido, o agua + raido, o tierra + raido | pendiente |
| 4 | 6 | **Tres estatuas: fuego, agua, tierra (ᚱ)** (`estatuas_sellos`) | fuego + agua + tierra + raido + flecha | pendiente |
| 5 | 3 | **Prisma: rojo y azul** (`prisma_rojo_azul`) | fuego + agua + flecha | pendiente |

## PtFuego2 · Fuego 2 (chorros, setas, mural)

Kit «demo». Abrir:
```
E:\magic-symbols\tools\Godot_v4.7.2-stable_win64.exe --path E:\magic-symbols res://escenas/PruebaPtFuego2.tscn
```

| Orden | Sala | Puzle | Necesita | Estado |
|---|---|---|---|---|
| 1 | 4 | **Brasero bajo la gotera** (`gotera_brasero`) | fuego + flecha | pendiente |
| 2 | 2 | **Braseros en orden y mural de barro** (`braseros_orden`) | fuego + agua + flecha | pendiente |
| 3 | 3 | **El brasero tras el chorro** (`dragon_brasero`) | fuego + flecha | pendiente |
| 4 | 7 | **El pasillo de las setas de veneno** (`setas_veneno`) | fuego + flecha, o agua + flecha | pendiente |
| 5 | 6 | **Choque térmico: la roca al rojo** (`choque_termico`) | fuego + agua + flecha | pendiente |
| 6 | 5 | **La geoda que tumba la columna** (`geoda_columna`) | fuego + flecha, o agua + flecha, o tierra + flecha | pendiente |
| 7 | 8 | **La veta de los dos caminos** (`veta_dos_caminos`) | fuego + flecha | pendiente |

## PtAgua2 · Agua 2 (riegos, lava, balsa, puentes)

Kit «demo». Abrir:
```
E:\magic-symbols\tools\Godot_v4.7.2-stable_win64.exe --path E:\magic-symbols res://escenas/PruebaPtAgua2.tscn
```

| Orden | Sala | Puzle | Necesita | Estado |
|---|---|---|---|---|
| 1 | 1 | **Dos riegos a la vez** (`dos_riegos`) | agua + linea | pendiente |
| 2 | 3 | **La roca sobre la lava enfriada** (`lava_roca_peso`) | agua + flecha | pendiente |
| 3 | 6 | **El puente de zarcillos** (`puente_raices`) | agua + flecha | pendiente |
| 4 | 7 | **El dragón que enciende la mecha** (`dragon_seto_cofre`) | agua + flecha | pendiente |
| 5 | 8 | **El puente y el aliviadero** (`puente_aliviadero`) | fuego + flecha | pendiente |
| 6 | 5 | **El cofre que viene a ti** (`cofre_balsa`) | agua + flecha, o fuego + flecha | pendiente |

## PtTierra2 · Tierra 2 (escudo, isla, presa, molinos)

Kit «demo». Abrir:
```
E:\magic-symbols\tools\Godot_v4.7.2-stable_win64.exe --path E:\magic-symbols res://escenas/PruebaPtTierra2.tscn
```

| Orden | Sala | Puzle | Necesita | Estado |
|---|---|---|---|---|
| 1 | 2 | **El molino y la pasarela** (`molino_paso_bajo`) | tierra + linea | pendiente |
| 2 | 3 | **Escudo de tierra contra las flechas** (`escudo_flechas`) | tierra + linea, o agua + linea | pendiente |
| 3 | 4 | **La placa de la isla** (`placa_isla`) | tierra | pendiente |
| 4 | 5 | **Retener el agua: tapón de tierra** (`retener_cuenca`) | tierra + linea + agua + flecha | pendiente |
| 5 | 7 | **El molino tras la compuerta de hielo** (`molino_hielo`) | fuego + flecha | pendiente |

## PtJefeCueva · Jefe de la cueva

Kit «demo». Abrir:
```
E:\magic-symbols\tools\Godot_v4.7.2-stable_win64.exe --path E:\magic-symbols res://escenas/PruebaPtJefeCueva.tscn
```

Sala del jefe: **Sala del jefe: gólem (cueva)** (la sala grande más lejana del inicio), y un campamento goblin. Semilla 1.

## PtJefeBosque · Jefe del bosque

Kit «demo». Abrir:
```
E:\magic-symbols\tools\Godot_v4.7.2-stable_win64.exe --path E:\magic-symbols res://escenas/PruebaPtJefeBosque.tscn
```

Sala del jefe: **Sala del jefe: elemental del bosque** (la sala grande más lejana del inicio), y un campamento goblin. Semilla 1.

## PtHielo · Hielo (fuera de la demo)

Kit «pruebas». Abrir:
```
E:\magic-symbols\tools\Godot_v4.7.2-stable_win64.exe --path E:\magic-symbols res://escenas/PruebaPtHielo.tscn
```

| Orden | Sala | Puzle | Necesita | Estado |
|---|---|---|---|---|
| 1 | 1 | **Charca que hay que helar** (`charca_helada`) | hielo + flecha | pendiente |

## PtNuevos1 · Nuevos 1 · bosques (rebote y empujar)

Kit «pruebas» (el kit «demo» no tiene rebote). Semilla 4, `lado_max` 16 (el plano del rebote mide 15 de ancho). Generado el 28/11 con `-- solo=PtNuevos1` (solo ese nivel; este documento no se reescribe). Abrir:
```
E:\magic-symbols\tools\Godot_v4.7.2-stable_win64.exe --path E:\magic-symbols res://escenas/PruebaPtNuevos1.tscn
```

El orden de las salas lo da la cercanía al inicio (no el de la lista del grupo): cada plano va a la primera sala libre donde cabe.

| Orden | Sala | Puzle | Necesita | Estado |
|---|---|---|---|---|
| 1 | — | **La pista de las dos piedras** (`pista_dos_piedras`) | empujar | aceptado |
| 2 | — | **Peso y brasa** (`peso_y_brasero`) | fuego + flecha | pendiente |
| 3 | — | **La roca tras el seto** (`roca_tras_seto`) | fuego + flecha | pendiente |
| 4 | — | **Dos rocas, dos placas** (`rocas_dos_placas`) | empujar | pendiente |
| 5 | — | **El brasero tras la pared** (`rebote_brasero_pared`) | fuego + flecha + rebote | pendiente |
| 6 | — | **La roca contra el chorro** (`roca_tapa_chorro`) | empujar | pendiente |

## PtNuevos2 · Nuevos 2 · buscar

Kit «pruebas» (el kit «demo» no tiene buscar). Semilla 1. Generado el 28/11 con `-- solo=PtNuevos2` (solo ese nivel; este documento no se reescribe). Abrir:
```
E:\magic-symbols\tools\Godot_v4.7.2-stable_win64.exe --path E:\magic-symbols res://escenas/PruebaPtNuevos2.tscn
```

| Orden | Sala | Puzle | Necesita | Estado |
|---|---|---|---|---|
| 1 | 1 | **El farol que no para** (`buscar_farol_movil`) | fuego + flecha + buscar | aceptado |

## PtCombate1 · Combate 1 · seis salas de combate

Kit «proto_bosques» (fuego, agua, flecha, línea, rebote y buscar; sin barrera ni altura: todas se ganan con fuego + flecha). Semilla 30, `lado_max` 11. Generado el 30/11 con `-- solo=PtCombate1` (solo ese nivel; este documento no se reescribe). Sala de combate = plantilla `; tipo combate` del catálogo: sus enemigos y su vigía vienen en la plantilla, y el premio (cofre común) aparece, o se abre, al limpiarla. Abrir:
```
E:\magic-symbols\tools\Godot_v4.7.2-stable_win64.exe --path E:\magic-symbols res://escenas/PruebaPtCombate1.tscn
```

El orden de las salas lo da la cercanía al inicio (no el de la lista del grupo): cada plano va a la primera sala libre donde cabe. Alt + número lleva a cada una.

| Orden | Sala | Sala de combate | Enemigos | Necesita | Estado |
|---|---|---|---|---|---|
| 1 | — | **Arena reactiva: barriles y setos** (`arena_reactiva`) | 3 guerreros, 2 barriles, 3 setos secos | fuego + flecha | pendiente |
| 2 | — | **Emboscada: la sala que se cierra** (`emboscada_goblins`) | 3 guerreros, cerrojo | fuego + flecha | pendiente |
| 3 | — | **Limos entre columnas** (`limos_entre_columnas`) | 3 limos (con hijos, 5 o 6 cuerpos) | fuego + flecha | pendiente |
| 4 | — | **Arqueros a cubierto** (`arqueros_a_cubierto`) | 3 arqueros de puesto tras setos | fuego + flecha | pendiente |
| 5 | — | **La guardia del cofre** (`guardia_del_cofre`) | 1 chamán, 2 guerreros; cofre a la vista y sellado | fuego + flecha | pendiente |
| 6 | — | **Ruinas: el dragón del muro también les quema** (`ruinas_trampa_viva`) | 3 guerreros y un chorro de dragón | fuego + flecha | pendiente |

## Inventario completo

| Puzle | Tipo | Necesita | Nivel de playtest | Estado |
|---|---|---|---|---|
| Arena reactiva: barriles y setos (`arena_reactiva`) | combate | fuego + flecha | PtCombate1 · 1 | pendiente |
| Arqueros a cubierto (`arqueros_a_cubierto`) | combate | fuego + flecha | PtCombate1 · 4 | pendiente |
| Balanza: dos rocas y un bloque de tierra (`balanza_rocas`) | premio | tierra | PtAguaTierra · 6 | ajustes |
| Voladura: barril contra el muro (`barril_muro`) | premio | fuego + flecha | PtFuego · 5 | aceptado |
| Braseros en orden y mural de barro (`braseros_orden`) | premio | fuego + agua + flecha | PtFuego2 · 2 | pendiente |
| Tres braseros y un cofre (`braseros_premio`) | premio | fuego + flecha | PtFuego · 2 | aceptado |
| Dos braseros que abren (`braseros_puerta`) | salida | fuego + flecha | PtFuego · 1 | aceptado |
| El farol que no para (`buscar_farol_movil`) | premio | fuego + flecha + buscar | PtNuevos2 · 1 | aceptado |
| Charca que hay que helar (`charca_helada`) | paso | hielo + flecha | PtHielo · 1 | pendiente |
| Choque térmico: la roca al rojo (`choque_termico`) | premio | fuego + agua + flecha | PtFuego2 · 5 | pendiente |
| El cofre que viene a ti (`cofre_balsa`) | premio | agua + flecha, o fuego + flecha | PtAgua2 · 6 | pendiente |
| La columna que se tumba de puente (`columna_puente_lava`) | premio | fuego + flecha, o agua + flecha, o tierra + flecha | — | pendiente |
| Contrafuego: setos y barril (`contrafuego`) | premio | fuego + flecha | PtFuego · 4 | aceptado |
| Cristal dormido y receptor de fuego (`cristal_receptor`) | salida | fuego + flecha | PtFuego · 6 | aceptado |
| El arroyo y la presa de tierra (`desvia_arroyo`) | premio | tierra + linea | — | pendiente |
| El pozo con la placa bajo el agua (`dique_pozo_placa`) | premio | tierra + flecha | — | pendiente |
| El cofre que pide dos placas a la vez (`dos_placas_cofre`) | premio | empujar | — | pendiente |
| Dos riegos a la vez (`dos_riegos`) | premio | agua + linea | PtAgua2 · 1 | pendiente |
| El dragón que se apaga con agua y la reja del botón (`dragon_agua_reja`) | premio | agua + flecha | — | pendiente |
| El brasero tras el chorro (`dragon_brasero`) | premio | fuego + flecha | PtFuego2 · 3 | pendiente |
| El chorro que espera tras el muro (`dragon_muro_brasero`) | premio | tierra + flecha | — | pendiente |
| El dragón que enciende la mecha (`dragon_seto_cofre`) | premio | agua + flecha | PtAgua2 · 4 | pendiente |
| Emboscada: la sala que se cierra (`emboscada_goblins`) | combate | fuego + flecha | PtCombate1 · 2 | pendiente |
| Escondite tras el muro agrietado (`escondite_muro`) | premio | tierra + flecha | PtAguaTierra · 4 | pendiente |
| Escudo de tierra contra las flechas (`escudo_flechas`) | premio | tierra + linea, o agua + linea | PtTierra2 · 2 | pendiente |
| Tres estatuas: fuego, agua, tierra (ᚱ) (`estatuas_sellos`) | premio | fuego + agua + tierra + raido + flecha | PtEmpujePulso · 4 | pendiente |
| La fuga y la reja con plazo (`fuga_reja_reloj`) | premio | agua + flecha | — | pendiente |
| La geoda que tumba la columna (`geoda_columna`) | premio | fuego + flecha, o agua + flecha, o tierra + flecha | PtFuego2 · 6 | pendiente |
| Brasero bajo la gotera (`gotera_brasero`) | premio | fuego + flecha | PtFuego2 · 1 | pendiente |
| La guardia del cofre (`guardia_del_cofre`) | combate | fuego + flecha | PtCombate1 · 5 | pendiente |
| Bloque de hielo en la pista (`hielo_pista`) | salida | tierra + linea | PtAguaTierra · 5 | pendiente |
| La roca sobre la lava enfriada (`lava_roca_peso`) | premio | agua + flecha | PtAgua2 · 2 | pendiente |
| Limos entre columnas (`limos_entre_columnas`) | combate | fuego + flecha | PtCombate1 · 3 | pendiente |
| Los mascarones y las dos placas (`mascarones_relevo`) | premio | empujar | — | pendiente |
| El molino tras la compuerta de hielo (`molino_hielo`) | premio | fuego + flecha | PtTierra2 · 5 | pendiente |
| El molino y la pasarela (`molino_paso_bajo`) | salida | tierra + linea | PtTierra2 · 1 | pendiente |
| Muestrario de la cueva · el kit propio (`muestrario_cueva_kit`) | premio | empujar | — | pendiente |
| Muestrario de Lost Cave · estructuras (`muestrario_lc_estructura`) | premio | empujar | — | pendiente |
| Muestrario de Lost Cave · la mina (`muestrario_lc_mina`) | premio | empujar | — | pendiente |
| Muestrario de Lost Cave · vegetación, atrezo y cristales (`muestrario_lc_vida`) | premio | empujar | — | pendiente |
| Muestrario de las ruinas · muros, arcos y puertas (`muestrario_ruinas_muros`) | premio | empujar | — | pendiente |
| Muestrario de las ruinas · suelos, escaleras, pilares y escombros (`muestrario_ruinas_resto`) | premio | empujar | — | pendiente |
| El muro que tapa el cauce y la balsa (`muro_cauce_balsa`) | premio | tierra + flecha | — | pendiente |
| Pared hueca y nicho (ᚱ) (`pared_hueca_nicho`) | premio | fuego + raido, o agua + raido, o tierra + raido | PtEmpujePulso · 3 | pendiente |
| Peso y brasa (`peso_y_brasero`) | premio | fuego + flecha | PtNuevos1 · 2 | pendiente |
| Bloque de piedra en la pista (`piedra_pista`) | salida | empujar | PtEmpujePulso · 1 | pendiente |
| Peso de la piedra (cofre) (`piedra_premio`) | premio | empujar | PtEmpujePulso · 2 | pendiente |
| La pista de las dos piedras (`pista_dos_piedras`) | premio | empujar | PtNuevos1 · 1 | aceptado |
| La placa de la isla (`placa_isla`) | premio | tierra | PtTierra2 · 3 | pendiente |
| La placa de peso y el botón de magia (`placa_y_boton`) | premio | fuego + flecha, o agua + flecha, o tierra + flecha | — | pendiente |
| Presa: el barril rompe el muro del agua (`presa_barril`) | premio | fuego + flecha | PtAguaTierra · 7 | ajustes |
| Prisma: rojo y azul (`prisma_rojo_azul`) | premio | fuego + agua + flecha | PtEmpujePulso · 5 | pendiente |
| El puente y el aliviadero (`puente_aliviadero`) | paso | fuego + flecha | PtAgua2 · 5 | pendiente |
| Puente plegado: agua o fuego (`puente_cuerda`) | paso | agua + flecha, o fuego + flecha | PtAguaTierra · 3 | pendiente |
| El puente de zarcillos (`puente_raices`) | paso | agua + flecha | PtAgua2 · 3 | pendiente |
| El brasero tras la pared (`rebote_brasero_pared`) | premio | fuego + flecha + rebote | PtNuevos1 · 5 | pendiente |
| Relé de braseros (`rele_braseros`) | salida | fuego + flecha | PtFuego · 3 | aceptado |
| Retener el agua: tapón de tierra (`retener_cuenca`) | premio | tierra + linea + agua + flecha | PtTierra2 · 4 | pendiente |
| Riega la placa (`riega_pulsador`) | salida | agua + flecha | PtAguaTierra · 1 | pendiente |
| Río de lava (`rio_lava`) | paso | agua + flecha, o hielo + flecha | PtAguaTierra · 2 | pendiente |
| La roca contra el chorro (`roca_tapa_chorro`) | premio | empujar | PtNuevos1 · 6 | pendiente |
| La roca tras el seto (`roca_tras_seto`) | premio | fuego + flecha | PtNuevos1 · 3 | pendiente |
| Dos rocas, dos placas (`rocas_dos_placas`) | premio | empujar | PtNuevos1 · 4 | pendiente |
| Ruinas: el dragón del muro también les quema (`ruinas_trampa_viva`) | combate | fuego + flecha | PtCombate1 · 6 | pendiente |
| El pasillo de las setas de veneno (`setas_veneno`) | premio | fuego + flecha, o agua + flecha | PtFuego2 · 4 | pendiente |
| El tótem que enciende el brasero (`totem_a_favor`) | premio | empujar | — | pendiente |
| Vagoneta y aguja: elige el ramal (mecanismo) (`vagoneta_aguja`) | salida | fuego + flecha, o agua + flecha, o tierra + flecha | PtVagonetas · 4 | aceptado |
| Vagoneta lanzada contra el muro (mecanismo) (`vagoneta_boton`) | premio | fuego + flecha, o agua + flecha, o tierra + flecha | PtVagonetas · 3 | aceptado |
| Vagoneta por la curva (a mano) (`vagoneta_curva`) | premio | empujar | PtVagonetas · 2 | pendiente |
| Vagoneta a la placa (a mano) (`vagoneta_pista`) | salida | empujar | PtVagonetas · 1 | aceptado |
| La veta de los dos caminos (`veta_dos_caminos`) | salida | fuego + flecha | PtFuego2 · 7 | pendiente |
| Sala del jefe: gólem (cueva) (`jefe_golem`) | sala de enemigos | — | PtJefeCueva | pendiente |
| Sala del jefe: elemental del bosque (`jefe_elemental`) | sala de enemigos | — | PtJefeBosque | pendiente |
| Campamento goblin (sala de enemigos) (`campamento`) | sala de enemigos | — | PtJefeCueva, PtJefeBosque | pendiente |
